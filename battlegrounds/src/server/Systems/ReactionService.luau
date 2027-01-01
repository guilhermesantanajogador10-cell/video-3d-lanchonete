--!strict
-- Consequências físicas do combate: custódia, empurrão, lançamento e ragdoll.
--
-- Custódia: enquanto a vítima está atordoada ou caída, o SERVIDOR simula o corpo
-- dela. Se o empurrão fosse aplicado pelo cliente da vítima, bastaria ignorá-lo
-- para ser imune a combos. O controle volta ao dono assim que ele pode agir.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Types = require(ReplicatedStorage.Shared.Types)
local Aim = require(ReplicatedStorage.Shared.Combat.Aim)
local Mover = require(ReplicatedStorage.Shared.Movement.Mover)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local MovementGuard = require(script.Parent.MovementGuard)

type Record = FighterRegistry.Record

local ReactionService = {}

local STAND_HEIGHT = 3 -- centro do HumanoidRootPart acima do chão, em pé
local PUSH_TIME = 0.16
local PUSH_STAGES = 3 -- cada mudança de velocidade é replicada; três bastam

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function groundHeight(record: Record): number?
	groundParams.FilterDescendantsInstances = { record.model }
	groundParams.CollisionGroup = "Fighters" -- ignora outros lutadores
	local hit = Workspace:Raycast(record.root.Position + Vector3.yAxis, Vector3.new(0, -8, 0), groundParams)
	return if hit then hit.Position.Y else nil
end

-- Quem voa e está nas mãos do servidor (vítima atordoada ou boneco) paira: é o
-- que permite continuar um combo no ar. Caído ou lançado, a gravidade age.
local function updateHover(record: Record)
	local isMine = record.inCustody or not record.player
	local mover = record.mover
	if isMine and record.flying and not record.isRagdolled and not record.launched then
		if not mover.hovering then
			record.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		end
		local facing = Aim.direction(record.root.CFrame, false)
		Mover.hover(mover, record.drift, CFrame.lookAlong(Vector3.zero, facing))
		return
	end
	if mover.hovering then
		Mover.hover(mover, nil)
	end
	-- Physics não sai sozinho: um stun no chão depois de um stun no ar deixaria o
	-- corpo mole.
	if isMine and not record.isRagdolled and record.humanoid:GetState() == Enum.HumanoidStateType.Physics then
		record.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

function ReactionService.setFlying(record: Record, active: boolean)
	record.flying = active
	record.launched = false
	record.drift = Vector3.zero
	record.model:SetAttribute("Flying", active)
	MovementGuard.setFlying(record, Workspace:GetServerTimeNow())
	updateHover(record)
end

-- Voo dos bonecos de treino; o dos jogadores roda no cliente deles.
function ReactionService.setDrift(record: Record, velocity: Vector3)
	if record.drift ~= velocity then
		record.drift = velocity
		updateHover(record)
	end
end

local function takeCustody(record: Record)
	if record.inCustody then
		return
	end
	record.inCustody = true
	if record.root:CanSetNetworkOwnership() then
		record.root:SetNetworkOwner(nil)
	end
	-- Atingido logo após se teletransportar: a posição que o servidor recebeu ainda
	-- é a antiga, e o corpo voltaria para onde saiu.
	local anchor = record.anchor
	if anchor then
		record.root.CFrame = anchor
		record.anchor = nil
	end
end

local function releaseCustody(record: Record)
	if not record.inCustody then
		return
	end
	record.inCustody = false
	Mover.stop(record.mover)
	local player = record.player
	if player and player.Parent and record.root:CanSetNetworkOwnership() then
		record.root:SetNetworkOwner(player)
	end
	MovementGuard.rebase(record)
end

local function setRagdoll(record: Record, enabled: boolean)
	if record.isRagdolled == enabled then
		return
	end
	record.isRagdolled = enabled
	local rig = record.ragdoll
	for index, motor in rig.motors do
		motor.Enabled = not enabled
		rig.sockets[index].Enabled = enabled
		rig.colliders[index].CanCollide = enabled
	end
	if enabled then
		-- Soltos do tronco, os membros viram corpos separados e perderiam o dono:
		-- um cliente próximo poderia arrastar a vítima por um braço.
		for _, limb in rig.limbs do
			if limb:CanSetNetworkOwnership() then
				limb:SetNetworkOwner(nil)
			end
		end
	end
	record.humanoid.PlatformStand = enabled
end

local function standUp(record: Record)
	setRagdoll(record, false)
	local root = record.root
	local facing = flat(root.CFrame.LookVector)
	if facing.Magnitude < 0.1 then
		facing = flat(root.CFrame.UpVector) -- caiu de bruços ou de costas
	end
	local ground = groundHeight(record)
	local position = root.Position
	if ground then
		position = Vector3.new(position.X, ground + STAND_HEIGHT, position.Z)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.lookAlong(position, if facing.Magnitude > 0.1 then facing.Unit else Vector3.zAxis)
	record.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

function ReactionService.onState(record: Record, state: Types.FighterState)
	local humanoid = record.humanoid
	local locked = state == "Stunned" or state == "Ragdolled" or state == "Recovering" or state == "Dead"
	-- Quem controla o próprio corpo ajusta a velocidade pela previsão; escrever
	-- daqui chegaria atrasado e desfaria o que o cliente já decidiu. O limite de
	-- cada estado continua valendo: o MovementGuard cobra.
	if locked or record.inCustody or not record.player then
		humanoid.WalkSpeed = Config.WalkSpeed * Config.StateSpeed[state]
		humanoid.JumpPower = if state == "Free" then Config.JumpPower else Config.LockedJumpPower
		humanoid.AutoRotate = not locked -- atordoado não escolhe para onde olha
	end
	MovementGuard.setState(record, state, Workspace:GetServerTimeNow())
	record.model:SetAttribute("State", state)

	if state == "Stunned" or state == "Dead" then
		takeCustody(record)
		if state == "Dead" then
			setRagdoll(record, true)
		end
	elseif state == "Ragdolled" then
		takeCustody(record)
		setRagdoll(record, true)
	elseif state == "Recovering" then
		standUp(record)
	else
		setRagdoll(record, false)
		releaseCustody(record)
	end

	if state ~= "Stunned" then
		record.launched = false
	end
	if state ~= "Free" then
		record.drift = Vector3.zero
	end
	updateHover(record)
end

type QueuedHit = { attacker: Record, victim: Record, reaction: Types.Reaction, push: number, lift: number }
local queue: { QueuedHit } = {}

-- O núcleo avisa do acerto antes de trocar o estado da vítima. A física espera o
-- fim do tick, quando a custódia já foi tomada e o ragdoll já está ligado.
function ReactionService.queueHit(attacker: Record, victim: Record, reaction: Types.Reaction, push: number, lift: number)
	table.insert(queue, { attacker = attacker, victim = victim, reaction = reaction, push = push, lift = lift })
end

local function applyHit(attacker: Record, victim: Record, reaction: Types.Reaction, push: number, lift: number)
	-- Quem acabou de se teletransportar bate de onde chegou, não de onde saiu.
	local from = FighterRegistry.frame(attacker)
	local offset = victim.root.Position - from.Position
	local away = flat(offset)
	local direction = if away.Magnitude > 0.1 then away.Unit else flat(from.LookVector).Unit
	local root = victim.root

	if reaction == "Flinch" then
		if victim.isRagdolled then
			return
		end
		-- Vira a vítima para o atacante: o próximo golpe da sequência encaixa.
		root.CFrame = CFrame.lookAlong(root.Position, -direction)
		victim.launched = false -- o golpe segura quem estava caindo
		updateHover(victim)
		-- Em voo o empurrão segue a linha entre os dois, também para cima e para baixo.
		if victim.flying and offset.Magnitude > 0.1 then
			direction = offset.Unit
		end
		Mover.play(victim.mover, { direction = direction, speed = push, exitSpeed = 0, duration = PUSH_TIME, stages = PUSH_STAGES })
		return
	end

	Mover.stop(victim.mover)
	if reaction == "Launch" then
		root.CFrame = CFrame.lookAlong(root.Position, -direction)
		victim.launched = victim.flying
		updateHover(victim)
		victim.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	root.AssemblyLinearVelocity = direction * push + Vector3.new(0, lift, 0)
	if reaction == "Knockdown" then
		-- Tomba para trás na direção do empurrão.
		root.AssemblyAngularVelocity = Vector3.yAxis:Cross(direction) * 9
	end
end

function ReactionService.flush()
	for _, hit in queue do
		-- Alguém pode ter saído do jogo no mesmo quadro.
		if hit.victim.root:IsDescendantOf(Workspace) and hit.attacker.root:IsDescendantOf(Workspace) then
			applyHit(hit.attacker, hit.victim, hit.reaction, hit.push, hit.lift)
		end
	end
	table.clear(queue)
end

local function somethingInFront(record: Record): boolean
	local frame = record.root.CFrame
	for _, other in FighterRegistry.all() do
		if other ~= record then
			local offset = other.root.Position - frame.Position
			if offset.Magnitude < Config.LungeStopDistance and offset:Dot(frame.LookVector) > 0 then
				return true
			end
		end
	end
	return false
end

-- Investida dos bonecos de treino; a dos jogadores roda no cliente deles.
function ReactionService.lunge(record: Record, motion: Types.MotionSpec)
	if motion.speed > 0 or motion.lift ~= 0 then
		Mover.play(record.mover, {
			direction = Aim.direction(record.root.CFrame, record.flying),
			speed = motion.speed,
			exitSpeed = motion.speed,
			duration = motion.duration,
			lift = if motion.lift ~= 0 then motion.lift else nil,
			shouldStop = if motion.stopAtTarget
				then function()
					return somethingInFront(record)
				end
				else nil,
		})
	end
end

return ReactionService
