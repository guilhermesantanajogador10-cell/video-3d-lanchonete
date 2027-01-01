--!strict
-- Anima todos os lutadores visíveis escrevendo Motor6D.Transform.
-- Transform não é replicado: cada cliente anima o que vê, a partir do estado e
-- dos eventos que recebe. O tempo dos golpes é o relógio do servidor, então
-- animação, impacto e efeitos partem do mesmo instante.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local Joints = require(Shared.Rig.Joints)
local PoseMath = require(Shared.Animation.PoseMath)
local Clips = require(Shared.Animation.Clips)
local LocalFighter = require(script.Parent.Parent.LocalFighter)

type Playing = { clip: PoseMath.Clip, startedAt: number, fadeIn: number, fadeOut: number }

type Animator = {
	model: Model,
	root: BasePart,
	motors: { Motor6D },
	connections: { RBXScriptConnection },
	state: Types.FighterState,
	flying: boolean,
	pose: PoseMath.Pose, -- pose final
	base: PoseMath.Pose, -- locomoção suavizada
	scratch: PoseMath.Pose,
	playing: Playing?,
	phase: number,
	airTime: number,
	frozenUntil: number, -- pausa de impacto (hitstop)
	flip: boolean, -- alterna o lado da reação a golpes
	skipped: number, -- tempo acumulado em quadros pulados por distância
	ultimateIdle: PoseMath.Clip,
}

local AnimationController = {}

local FAR = 120
local TOO_FAR = 300
local FAR_INTERVAL = 1 / 20

local clips = Clips.clips
local REACTIONS: { [PoseMath.Clip]: boolean } = {
	[clips.HitLeft] = true,
	[clips.HitRight] = true,
	[clips.AirHitLeft] = true,
	[clips.AirHitRight] = true,
	[clips.Launched] = true,
}
local animators: { [Model]: Animator } = {}
local groundParams = RaycastParams.new()
groundParams.CollisionGroup = "Fighters"

local bases: { CFrame } = {}
local inverses: { CFrame } = {}
for index, spec in Joints.list do
	bases[index] = spec.c0.Rotation
	inverses[index] = spec.c0.Rotation:Inverse()
end

-- Transformação e postura da Ultimate do personagem; sem uma própria, vale a comum.
local function ownClip(model: Model, name: string): string
	local own = `{model:GetAttribute("Kit")}{name}`
	return if clips[own] then own else name
end

-------------------------------------------------------------------------------
-- Cadastro
-------------------------------------------------------------------------------

local function attach(model: Model)
	local motors: { Motor6D } = {}
	for index, spec in Joints.list do
		local part0 = model:WaitForChild(spec.part0, 10)
		local motor = part0 and part0:WaitForChild(spec.name, 10)
		if not motor then
			return
		end
		motors[index] = motor :: Motor6D
	end
	if animators[model] or not model:IsDescendantOf(Workspace) then
		return
	end
	local function isRemote(): boolean -- o local usa a previsão
		local body = LocalFighter.get()
		return not body or body.model ~= model
	end
	local animator: Animator = {
		model = model,
		root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
		motors = motors,
		connections = {
			model:GetAttributeChangedSignal("State"):Connect(function()
				if isRemote() then
					AnimationController.setState(model, model:GetAttribute("State") :: any)
				end
			end),
			model:GetAttributeChangedSignal("Flying"):Connect(function()
				if isRemote() then
					AnimationController.setFlying(model, model:GetAttribute("Flying") == true)
				end
			end),
		},
		state = ((model:GetAttribute("State") or "Free") :: any) :: Types.FighterState,
		flying = model:GetAttribute("Flying") == true,
		pose = PoseMath.newPose(),
		base = PoseMath.newPose(),
		scratch = PoseMath.newPose(),
		playing = nil,
		phase = 0,
		airTime = 0,
		frozenUntil = 0,
		flip = false,
		skipped = 0,
		ultimateIdle = clips[ownClip(model, "UltimateIdle")],
	}
	PoseMath.sample(clips.GUARD, 0, animator.base)
	animators[model] = animator
	-- O servidor veste o corpo ao nascer, e isso pode chegar um instante depois dele.
	table.insert(animator.connections, model:GetAttributeChangedSignal("Kit"):Connect(function()
		animator.ultimateIdle = clips[ownClip(model, "UltimateIdle")]
	end))
end

local function detach(model: Model)
	local animator = animators[model]
	if animator then
		for _, connection in animator.connections do
			connection:Disconnect()
		end
		animators[model] = nil
	end
end

-------------------------------------------------------------------------------
-- Comandos
-------------------------------------------------------------------------------

local function play(model: Model, name: string, startedAt: number?, fadeIn: number?, fadeOut: number?)
	local animator = animators[model]
	local clip = clips[name]
	if animator and clip then
		animator.playing = {
			clip = clip,
			startedAt = startedAt or Workspace:GetServerTimeNow(),
			fadeIn = fadeIn or 0.04,
			fadeOut = fadeOut or 0.10,
		}
		animator.frozenUntil = 0
	end
end

function AnimationController.playAttack(model: Model, attack: Types.AttackSpec, startedAt: number)
	play(model, attack.clip, startedAt)
end

function AnimationController.playDash(model: Model, direction: Types.DashDirection)
	play(model, `Dash{direction}`)
end

-- Transformação: só visual. Qualquer ação do lutador toma o lugar dela.
function AnimationController.playAwaken(model: Model)
	play(model, ownClip(model, "Awaken"), nil, 0.06, 0.15)
end

function AnimationController.interrupt(model: Model)
	local animator = animators[model]
	if animator then
		animator.playing = nil
	end
end

local function freeze(model: Model, seconds: number)
	local animator = animators[model]
	if animator then
		animator.frozenUntil = Workspace:GetServerTimeNow() + seconds
	end
end

function AnimationController.playHit(attacker: Model, victim: Model, reaction: Types.Reaction, blocked: boolean, _hitIndex: number)
	local heavy = reaction ~= "Flinch"
	local animator = animators[victim]
	if blocked then
		play(victim, "BlockImpact", nil, 0, 0.08)
	elseif reaction == "Flinch" and animator then
		animator.flip = not animator.flip
		local side = if animator.flip then "HitLeft" else "HitRight"
		play(victim, if animator.flying then `Air{side}` else side, nil, 0, 0.12)
	elseif reaction == "Launch" then
		play(victim, "Launched", nil, 0, 0.15)
	end
	-- A pausa curta nos dois corpos é o que dá peso ao impacto.
	local pause = if blocked then 0.03 elseif heavy then 0.085 else 0.045
	freeze(attacker, pause)
	freeze(victim, pause)
end

function AnimationController.setState(model: Model, state: Types.FighterState)
	local animator = animators[model]
	if not animator or animator.state == state then
		return
	end
	animator.state = state
	if state == "Recovering" then
		play(model, "GetUp", nil, 0, 0.08)
	elseif state == "Free" or state == "Blocking" then
		-- Fim do stun: solta a reação em vez de esperar o clipe acabar.
		local playing = animator.playing
		if playing and REACTIONS[playing.clip] then
			animator.playing = nil
		end
	end
end

local function isGrounded(animator: Animator): boolean
	return Workspace:Raycast(animator.root.Position, Vector3.new(0, -3.8, 0), groundParams) ~= nil
end

function AnimationController.setFlying(model: Model, flying: boolean)
	local animator = animators[model]
	if not animator or animator.flying == flying then
		return
	end
	animator.flying = flying
	-- Um golpe em curso vale mais que a transição.
	if animator.playing or animator.state ~= "Free" then
		return
	elseif flying then
		play(model, "TakeOff", nil, 0.05, 0.12)
	elseif isGrounded(animator) then
		play(model, "Land", nil, 0.03, 0.10)
	end
end

-------------------------------------------------------------------------------
-- Quadro
-------------------------------------------------------------------------------

local function sampleBase(animator: Animator, dt: number, now: number)
	local scratch = animator.scratch
	local state = animator.state
	if state == "Blocking" then
		PoseMath.sample(if animator.flying then clips.AirBlock else clips.Block, 0, scratch)
		return
	elseif state == "Stunned" then
		-- Fim do clipe: cambaleante.
		PoseMath.sample(if animator.flying then clips.AirHitLeft else clips.HitLeft, 1, scratch)
		return
	end

	local velocity = animator.root.AssemblyLinearVelocity
	if animator.flying then
		animator.airTime = 0
		Clips.fly(animator.root.CFrame:VectorToObjectSpace(velocity), now, scratch)
		return
	end
	local speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	if isGrounded(animator) then
		animator.airTime = 0
	else
		animator.airTime += dt
	end
	if animator.airTime > 0.06 then
		if velocity.Y > 2 then
			PoseMath.sample(clips.Jump, animator.airTime, scratch)
		else
			PoseMath.sample(clips.Fall, now, scratch)
		end
	elseif speed > 1 then
		local run = math.clamp((speed - 8) / 10, 0, 1)
		-- Passada mais longa ao correr: menos passos por estudo percorrido.
		animator.phase = (animator.phase + speed * dt / (1.35 + 0.75 * run)) % (2 * math.pi)
		Clips.stride(animator.phase, run, scratch)
	else
		local isUltimate = ((animator.model:GetAttribute("UltimateEnds") or 0) :: number) > 0
		PoseMath.sample(if isUltimate then animator.ultimateIdle else clips.Idle, now, scratch)
	end
end

local function apply(animator: Animator)
	local pose = animator.pose
	local motors = animator.motors
	local root = PoseMath.root(pose)
	local inverseRotation = root.Rotation:Inverse()
	motors[1].Transform = inverses[1] * root * bases[1]
	for joint = 2, 6 do
		motors[joint].Transform = inverses[joint] * PoseMath.limb(pose, inverseRotation, joint) * bases[joint]
	end
end

local function update(animator: Animator, dt: number, now: number)
	if now < animator.frozenUntil then
		-- Só segura a pose: o clipe segue no relógio do servidor. Adiá-lo a cada
		-- acerto atrasaria os golpes seguintes de uma habilidade com vários.
		return
	end

	sampleBase(animator, dt, now)
	PoseMath.blend(animator.base, animator.scratch, 1 - math.exp(-16 * dt))
	PoseMath.copy(animator.base, animator.pose)

	local playing = animator.playing
	if playing then
		local elapsed = now - playing.startedAt
		local length = playing.clip.length
		if elapsed >= length then
			-- A locomoção assume a partir da última pose, sem salto.
			PoseMath.sample(playing.clip, length, animator.scratch)
			PoseMath.blend(animator.base, animator.scratch, 0.5)
			PoseMath.copy(animator.base, animator.pose)
			animator.playing = nil
		else
			local weight = 1
			if playing.fadeIn > 0 then
				weight = math.min(weight, elapsed / playing.fadeIn)
			end
			if playing.fadeOut > 0 then
				weight = math.min(weight, (length - elapsed) / playing.fadeOut)
			end
			PoseMath.sample(playing.clip, elapsed, animator.scratch)
			PoseMath.blend(animator.pose, animator.scratch, math.clamp(weight, 0, 1))
		end
	end
	apply(animator)
end

local function onFrame(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = Workspace:GetServerTimeNow()
	for _, animator in animators do
		local distance = (animator.root.Position - eye).Magnitude
		-- Caído, o ragdoll manda no corpo; longe demais, ninguém percebe.
		if animator.motors[3].Enabled and distance < TOO_FAR then
			animator.skipped += dt
			if distance < FAR or animator.skipped >= FAR_INTERVAL then
				update(animator, animator.skipped, now)
				animator.skipped = 0
			end
		end
	end
end

function AnimationController.start()
	CollectionService:GetInstanceAddedSignal("Fighter"):Connect(function(model)
		attach(model :: Model)
	end)
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(model)
		detach(model :: Model)
	end)
	for _, model in CollectionService:GetTagged("Fighter") do
		task.spawn(attach, model :: Model)
	end
	RunService.PreSimulation:Connect(onFrame)
end

return AnimationController
