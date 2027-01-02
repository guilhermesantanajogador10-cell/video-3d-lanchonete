--!strict
-- Efeitos sincronizados: rastro do membro que golpeia, faísca de impacto, poeira,
-- clarão na vítima, tremor e som. Os visuais montados com geometria ficam em
-- AbilityEffects, os de tela em ScreenEffects e as vozes em SoundPlayer; daqui saem
-- o momento, a escolha e o corte por distância.
-- Tudo sai de um conjunto fixo de instâncias reaproveitadas. As texturas são as
-- embutidas no cliente do Roblox (rbxasset://).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local Identity = require(Shared.Characters.Identity)
local Ground = require(Shared.Movement.Ground)
local AbilityEffects = require(script.Parent.AbilityEffects)
local CameraController = require(script.Parent.CameraController)
local ScreenEffects = require(script.Parent.ScreenEffects)
local LocalFighter = require(script.Parent.Parent.LocalFighter)
local SoundPlayer = require(script.Parent.Parent.SoundPlayer)

local EffectsController = {}

local POOL_SIZE = 10
local MAX_DISTANCE = 220
local TRAIL_TIME = 0.17

-- Membros que deixam rastro em cada golpe.
local STRIKING_LIMBS: { [string]: { string } } = {
	M1_1 = { "Right Arm" },
	M1_2 = { "Left Arm" },
	M1_3 = { "Right Leg" },
	M1_4 = { "Right Leg" },
	M1Air_1 = { "Right Arm" },
	M1Air_2 = { "Left Leg" },
	M1Air_3 = { "Right Leg" },
	Uppercut = { "Right Arm" },
	Downslam = { "Right Arm", "Left Arm" },
	ImpactRush = { "Right Arm", "Left Arm", "Right Leg" },
	RisingStrike = { "Right Leg" },
	PhantomStep = { "Right Arm" },
	DragonImpact = { "Right Arm" },
	DivineCounterStrike = { "Left Arm" },
	LimitlessRush = { "Right Arm", "Left Arm", "Right Leg", "Left Leg" },
	RoyalAssault = { "Right Arm", "Left Arm", "Right Leg" },
	CrushingDrop = { "Right Leg" },
	SavageGrip = { "Right Arm" },
	WildRush = { "Right Arm" },
	GroundBreaker = { "Right Arm", "Left Arm" },
	PrimalRampage = { "Right Arm", "Left Arm" },
	GiantCrusher = { "Right Arm", "Left Arm" },
}

-- Tremor de quem usa a habilidade, no momento do marcador.
local CUE_SHAKE: { [string]: number } = {
	Rise = 0.25,
	Beam = 0.35,
	BeamBurst = 0.5,
	GreatBeam = 0.55,
	GreatBeamBurst = 0.8,
	Dragon = 0.45,
	Volley = 0.2,
	Shell = 0.4,
	Pillar = 0.6,
	Nova = 0.7,
	Sphere = 0.4,
	SphereBurst = 0.8,
	Squeeze = 0.2,
	Crash = 0.5,
	GreatCrash = 0.8,
	Blast = 0.4,
	BlastBurst = 0.5,
	Roar = 0.7,
	Eruption = 0.5,
}
-- Zoom de quem usa a habilidade: abre com a explosão de energia.
local CUE_PUNCH: { [string]: number } = {
	Burst = 5,
	Beam = 6,
	GreatBeam = 10,
	GreatBeamBurst = 8,
	Dragon = 9,
	Shell = 6,
	Pillar = 7,
	Nova = 9,
	Sphere = 6,
	SphereBurst = 8,
	GreatCrash = 7,
	Blast = 6,
	Roar = 9,
	Eruption = 7,
}

local FLIGHT_CALM = 20 -- até esta velocidade o voo não tem efeito de tela
local FLIGHT_RUSH = 42 -- daqui para cima, o efeito é total
local LINE_INTERVAL = 0.1

type Burst = {
	part: Part,
	spark: ParticleEmitter,
	flash: ParticleEmitter,
	dust: ParticleEmitter,
}

local player = Players.LocalPlayer
local pool: { Burst } = {}
local nextBurst = 1
local highlight: Highlight
local highlightToken = 0
local cueTokens: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local lastToken = 0 -- nunca se repete, nem para quem sai e volta

-- 1 = baixa, 2 = média, 3 = alta. Ajuste em LocalPlayer:SetAttribute("EffectsQuality").
local function quality(): number
	return math.clamp((player:GetAttribute("EffectsQuality") :: number?) or 3, 1, 3)
end

local function count(high: number): number
	return math.max(1, math.floor(high * quality() / 3))
end

local function fade(from: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, 1) })
end

local function makeBurst(): Burst
	local part = Instance.new("Part")
	part.Name = "Burst"
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false

	local spark = Instance.new("ParticleEmitter")
	spark.Name = "Spark"
	spark.Enabled = false
	spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spark.Orientation = Enum.ParticleOrientation.VelocityParallel
	spark.Lifetime = NumberRange.new(0.12, 0.24)
	spark.Speed = NumberRange.new(26, 48)
	spark.SpreadAngle = Vector2.new(55, 55)
	spark.Drag = 7
	spark.LightEmission = 1
	spark.Squash = NumberSequence.new(1.6)
	spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.1) })
	spark.Transparency = fade(0)
	spark.Parent = part

	local flash = Instance.new("ParticleEmitter")
	flash.Name = "Flash"
	flash.Enabled = false
	flash.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	flash.Lifetime = NumberRange.new(0.07, 0.09)
	flash.Speed = NumberRange.new(0)
	flash.Rotation = NumberRange.new(0, 360)
	flash.LightEmission = 1
	flash.ZOffset = 1
	flash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 5.5) })
	flash.Transparency = fade(0.1)
	flash.Parent = part

	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Enabled = false
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Lifetime = NumberRange.new(0.35, 0.65)
	dust.Speed = NumberRange.new(8, 17)
	dust.SpreadAngle = Vector2.new(85, 85)
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Drag = 4
	dust.Rotation = NumberRange.new(0, 360)
	dust.Color = ColorSequence.new(Color3.fromRGB(196, 182, 160))
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.4) })
	dust.Transparency = fade(0.55)
	dust.Parent = part

	part.Parent = Workspace.CurrentCamera -- fora do modelo do jogo, só neste cliente
	return { part = part, spark = spark, flash = flash, dust = dust }
end

local function takeBurst(position: Vector3): Burst
	local burst = pool[nextBurst]
	nextBurst = nextBurst % POOL_SIZE + 1
	burst.part.Position = position
	return burst
end

local function rootOf(model: Model): BasePart?
	return model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function isNear(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude < MAX_DISTANCE
end

local function energyColor(model: Model): Color3
	local identity = Identity[(model:GetAttribute("Kit") or "") :: string]
	return if identity then identity.palette.energy else Color3.new(1, 1, 1)
end

-------------------------------------------------------------------------------
-- Rastros
-------------------------------------------------------------------------------

local function trailFor(limb: Instance, color: Color3): Trail?
	local existing = limb:FindFirstChild("SwingTrail")
	if existing then
		return existing :: Trail
	end
	local a0, a1 = limb:FindFirstChild("Trail0"), limb:FindFirstChild("Trail1")
	if not a0 or not a1 then
		return nil
	end
	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = a0 :: Attachment
	trail.Attachment1 = a1 :: Attachment
	trail.Lifetime = 0.14
	trail.MinLength = 0.05
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	trail.Transparency = fade(0.25)
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	trail.Enabled = false
	trail.Parent = limb
	return trail
end

-- Quando cada rastro apaga. Golpes em sequência adiam o fim do mesmo rastro.
local trailEnds: { [Trail]: number } = setmetatable({}, { __mode = "k" }) :: any

local function swing(model: Model, attack: Types.AttackSpec, cue: string)
	local root = rootOf(model)
	if not root or not isNear(root.Position) then
		return
	end
	SoundPlayer.play(cue, root.Position)
	for _, name in STRIKING_LIMBS[attack.clip] or {} do
		local limb = model:FindFirstChild(name)
		local trail = limb and trailFor(limb, energyColor(model))
		if trail then
			local ends = os.clock() + TRAIL_TIME
			trailEnds[trail] = ends
			trail.Enabled = true
			task.delay(TRAIL_TIME, function()
				if trailEnds[trail] == ends then
					trail.Enabled = false
				end
			end)
		end
	end
end

-------------------------------------------------------------------------------
-- Habilidades
-------------------------------------------------------------------------------

-- nil quando o lutador está longe demais para valer o custo.
local function contextFor(model: Model, attack: Types.AttackSpec?, startedAt: number?): AbilityEffects.Context?
	local root = rootOf(model)
	if not root or not isNear(root.Position) then
		return nil
	end
	local token = cueTokens[model]
	return {
		model = model,
		root = root,
		attack = attack,
		startedAt = startedAt,
		color = energyColor(model),
		quality = quality(),
		alive = function()
			return cueTokens[model] == token and root.Parent ~= nil
		end,
	}
end

local function shakeFor(model: Model, amount: number?)
	if amount and player.Character == model then
		CameraController.shake(amount)
	end
end

local function punchFor(model: Model, degrees: number?)
	if degrees and player.Character == model then
		ScreenEffects.punch(degrees)
	end
end

local function playAbilityCue(model: Model, attack: Types.AttackSpec, cue: string, startedAt: number)
	local context = contextFor(model, attack, startedAt)
	if context then
		SoundPlayer.play(cue, context.root.Position, model)
		shakeFor(model, CUE_SHAKE[cue])
		punchFor(model, CUE_PUNCH[cue])
		AbilityEffects.play(cue, context)
	end
end

function EffectsController.blink(model: Model, from: Vector3, to: Vector3)
	local context = contextFor(model)
	if context then
		AbilityEffects.blink(context, from, to)
	end
end

function EffectsController.counter(model: Model, attacker: Model?)
	local context = contextFor(model)
	local other = attacker and rootOf(attacker)
	if context and other then
		SoundPlayer.play("Counter", context.root.Position)
		shakeFor(model, 0.4)
		if player.Character == model then
			ScreenEffects.impactFrame(context.color)
		end
		AbilityEffects.counter(context, other)
	end
end

function EffectsController.awaken(model: Model)
	local context = contextFor(model)
	if context then
		SoundPlayer.play("Awaken", context.root.Position)
		shakeFor(model, 0.6)
		AbilityEffects.awaken(context)
		if player.Character == model then
			ScreenEffects.cinematic(context.color)
		end
	end
end

-------------------------------------------------------------------------------
-- Voo
-------------------------------------------------------------------------------

local flightFeel: RBXScriptConnection? = nil
local wind: Sound? = nil

-- O que só o próprio jogador percebe ao voar rápido: campo de visão, vento e linhas.
local function setFlightFeel(root: BasePart?)
	if flightFeel then
		flightFeel:Disconnect()
		flightFeel = nil
		ScreenEffects.setSpeed(0)
	end
	if wind then
		wind:Destroy()
		wind = nil
	end
	if not root then
		return
	end
	local breeze = SoundPlayer.loop("Wind", root)
	wind = breeze
	local untilLines = 0
	flightFeel = RunService.PreRender:Connect(function(dt)
		local velocity = root.AssemblyLinearVelocity
		local rush = math.clamp((velocity.Magnitude - FLIGHT_CALM) / (FLIGHT_RUSH - FLIGHT_CALM), 0, 1)
		ScreenEffects.setSpeed(rush)
		if breeze then
			breeze.Volume = SoundPlayer.volumeOf("Wind") * rush
			breeze.PlaybackSpeed = 0.8 + 0.4 * rush
		end
		untilLines -= dt
		if rush > 0.6 and untilLines <= 0 then
			untilLines = LINE_INTERVAL
			local context = contextFor(root.Parent :: Model)
			if context then
				AbilityEffects.speedLines(context, velocity)
			end
		end
	end)
end

-- Rastro longo nos dois braços. Parado não aparece, porque o rastro vem do movimento.
local function setFlightTrails(model: Model, active: boolean)
	for _, name in { "Right Arm", "Left Arm" } do
		local limb = model:FindFirstChild(name)
		local old = limb and limb:FindFirstChild("FlightTrail")
		if old then
			old:Destroy()
		end
		local a0, a1 = limb and limb:FindFirstChild("Trail0"), limb and limb:FindFirstChild("Trail1")
		if active and a0 and a1 then
			local trail = Instance.new("Trail")
			trail.Name = "FlightTrail"
			trail.Attachment0 = a0 :: Attachment
			trail.Attachment1 = a1 :: Attachment
			trail.Lifetime = 0.32
			trail.MinLength = 0.4
			trail.LightEmission = 0.7
			trail.FaceCamera = true
			trail.Color = ColorSequence.new(energyColor(model))
			trail.Transparency = fade(0.5)
			trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
			trail.Parent = limb
		end
	end
end

-- Decolagem e pouso. Desligar o voo no alto não faz barulho: o corpo só cai.
function EffectsController.flight(model: Model, active: boolean)
	setFlightTrails(model, active)
	if player.Character == model then
		setFlightFeel(if active then rootOf(model) else nil)
	end
	local context = contextFor(model)
	if not context then
		return
	end
	local feet = context.root.Position - Vector3.new(0, 2.7, 0)
	local nearGround = not Ground.isAirborne(context.root)
	if active or nearGround then
		SoundPlayer.play(if active then "TakeOff" else "Land", feet)
		if nearGround then
			takeBurst(feet).dust:Emit(count(12))
		end
	end
	if active then
		AbilityEffects.takeOff(context)
	end
end

-- Aura e voo seguem atributos, não eventos: quem chega no meio da Ultimate, ou
-- volta a ver o lutador pelo streaming, também enxerga.
local watchers: { [Model]: { RBXScriptConnection } } = {}

local function disconnect(model: Model)
	for _, connection in watchers[model] or {} do
		connection:Disconnect()
	end
	watchers[model] = nil
	AbilityEffects.forget(model)
end

-- Saiu do jogo ou do alcance do streaming: o golpe e o som dele acabam junto.
local function unwatch(model: Model)
	disconnect(model)
	EffectsController.cancelCues(model)
	cueTokens[model] = nil
end

local function watch(model: Model)
	disconnect(model)
	local function refresh()
		local root = rootOf(model)
		if root then
			AbilityEffects.setAura({
				model = model,
				root = root,
				attack = nil,
				startedAt = nil,
				color = energyColor(model),
				quality = quality(),
				alive = function()
					return true
				end,
			}, model:GetAttribute("State") ~= "Dead" and ((model:GetAttribute("UltimateEnds") or 0) :: number) > 0)
		end
	end
	watchers[model] = {
		model:GetAttributeChangedSignal("UltimateEnds"):Connect(refresh),
		model:GetAttributeChangedSignal("State"):Connect(function()
			if model:GetAttribute("State") == "Dead" then -- a aura não fica no corpo caído
				refresh()
			end
		end),
		model:GetAttributeChangedSignal("Flying"):Connect(function()
			if player.Character ~= model then -- o próprio já foi mostrado pela previsão
				EffectsController.flight(model, model:GetAttribute("Flying") == true)
			end
		end),
	}
	refresh()
	-- Também apaga: quem pousou fora do alcance do streaming pode voltar com o rastro antigo.
	setFlightTrails(model, model:GetAttribute("Flying") == true)
end

-- Agenda os marcadores do golpe na linha do tempo do servidor.
function EffectsController.scheduleCues(model: Model, attack: Types.AttackSpec, startedAt: number)
	EffectsController.cancelCues(model)
	if player.Character == model then
		ScreenEffects.endCinematic()
	end
	local token = cueTokens[model]
	for _, cue in attack.cues do
		local wait = math.max(0, startedAt + cue.at - Workspace:GetServerTimeNow())
		task.delay(wait, function()
			if cueTokens[model] ~= token then
				return
			elseif AbilityEffects.has(cue.cue) then
				playAbilityCue(model, attack, cue.cue, startedAt)
			else
				swing(model, attack, cue.cue)
			end
		end)
	end
end

function EffectsController.cancelCues(model: Model)
	lastToken += 1
	cueTokens[model] = lastToken
	SoundPlayer.stop(model)
	for _, limb in { "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local part = model:FindFirstChild(limb)
		local trail = part and part:FindFirstChild("SwingTrail")
		if trail then
			(trail :: Trail).Enabled = false
		end
	end
end

-------------------------------------------------------------------------------
-- Impactos
-------------------------------------------------------------------------------

local function flashVictim(victim: Model, blocked: boolean)
	if quality() < 2 then
		return
	end
	highlightToken += 1
	local token = highlightToken
	highlight.FillColor = if blocked then Color3.fromRGB(140, 190, 255) else Color3.new(1, 1, 1)
	highlight.Adornee = victim
	highlight.Enabled = true
	task.delay(0.06, function()
		if highlightToken == token then
			highlight.Enabled = false
			highlight.Adornee = nil
		end
	end)
end

function EffectsController.impact(
	attacker: Model,
	victim: Model,
	_attack: Types.AttackSpec,
	reaction: Types.Reaction,
	blocked: boolean
)
	local from, to = rootOf(attacker), rootOf(victim)
	if not from or not to or not isNear(to.Position) then
		return
	end
	local heavy = reaction ~= "Flinch"
	local toward = from.Position - to.Position
	-- Na superfície da vítima, não no centro dela.
	local point = to.Position + Vector3.new(0, 0.6, 0)
	if toward.Magnitude > 0.1 then
		point += toward.Unit * 1.1
	end
	local color = if blocked then Color3.fromRGB(150, 200, 255) else energyColor(attacker)

	local burst = takeBurst(point)
	burst.spark.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	burst.flash.Color = ColorSequence.new(color)
	burst.spark:Emit(count(if blocked then 6 elseif heavy then 22 else 11))
	SoundPlayer.play(if blocked then "Block" elseif heavy then "HeavyHit" else "Hit", point)
	if ScreenEffects.allowsFlash() then
		burst.flash:Emit(1)
		flashVictim(victim, blocked)
	end

	local context = if blocked then nil else contextFor(attacker)
	if context then
		AbilityEffects.impact(context, point, toward, heavy)
		if reaction == "Slam" then
			local ground = takeBurst(to.Position - Vector3.new(0, 2.6, 0))
			ground.dust:Emit(count(18))
			AbilityEffects.breakGround(context, to.Position)
		end
	end

	-- Tela e câmera só reagem para quem participa da troca.
	local mine = player.Character
	if mine == attacker or mine == victim then
		if mine == victim and not blocked then
			ScreenEffects.endCinematic() -- quem apanha precisa ver a luta
		end
		CameraController.shake(if blocked then 0.18 elseif heavy then 0.6 else 0.28)
		if heavy and not blocked then
			ScreenEffects.impactFrame(color)
			ScreenEffects.punch(-5)
		end
	end
end

function EffectsController.dash(model: Model)
	local context = contextFor(model)
	if context then
		local root = context.root
		if not Ground.isAirborne(root) then
			takeBurst(root.Position - Vector3.new(0, 2.7, 0)).dust:Emit(count(7))
		end
		SoundPlayer.play("Dash", root.Position)
		if player.Character == model then
			ScreenEffects.endCinematic()
			ScreenEffects.punch(6)
		end
		-- Espera um instante: a velocidade do dash só aparece no quadro seguinte.
		task.delay(0.04, function()
			if root.Parent then
				AbilityEffects.dash(context, root.AssemblyLinearVelocity)
			end
		end)
	end
end

-------------------------------------------------------------------------------
-- Depuração de hitbox (tecla H no Studio)
-------------------------------------------------------------------------------

-- A caixa e, no golpe em volta, também o cilindro: ele acerta onde os dois se cruzam.
function EffectsController.showHit(frame: CFrame, hit: Types.HitSpec, seconds: number)
	local function show(shape: Enum.PartType, size: Vector3, where: CFrame)
		local part = Instance.new("Part")
		part.Shape = shape
		part.Size = size
		part.CFrame = where
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.ForceField
		part.Color = Color3.fromRGB(255, 70, 70)
		part.Parent = Workspace.CurrentCamera
		Debris:AddItem(part, seconds)
	end
	show(Enum.PartType.Block, hit.size, frame)
	if hit.round then
		local size = Vector3.new(hit.size.Y, hit.size.X, hit.size.X)
		show(Enum.PartType.Cylinder, size, CFrame.new(frame.Position) * CFrame.Angles(0, 0, math.pi / 2))
	end
end

function EffectsController.start()
	SoundPlayer.start()
	ScreenEffects.start()
	LocalFighter.onDespawn(function()
		setFlightFeel(nil)
		ScreenEffects.endCinematic()
	end)
	for _ = 1, POOL_SIZE do
		table.insert(pool, makeBurst())
	end
	highlight = Instance.new("Highlight")
	highlight.Name = "HitFlash"
	highlight.FillTransparency = 0.25
	highlight.OutlineTransparency = 1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = Workspace.CurrentCamera -- o PlayerGui é esvaziado a cada nascimento

	AbilityEffects.start()
	CollectionService:GetInstanceAddedSignal("Fighter"):Connect(function(model)
		watch(model :: Model)
	end)
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(model)
		unwatch(model :: Model)
	end)
	for _, model in CollectionService:GetTagged("Fighter") do
		watch(model :: Model)
	end
end

return EffectsController
