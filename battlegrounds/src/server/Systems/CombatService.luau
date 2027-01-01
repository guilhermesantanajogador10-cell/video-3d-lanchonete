--!strict
-- Liga o núcleo de combate ao mundo do Roblox. Autoridade única sobre vida,
-- estado, recarga, barra e acertos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Combat)
local Types = require(Shared.Types)
local CombatCore = require(Shared.Combat.CombatCore)
local Hitbox = require(Shared.Combat.Hitbox)
local PositionHistory = require(Shared.Combat.PositionHistory)
local Kits = require(Shared.Characters.Kits)
local IntentCodec = require(Shared.Network.IntentCodec)
local Net = require(Shared.Network.Net)
local Ground = require(Shared.Movement.Ground)
local RateLimiter = require(Shared.Network.RateLimiter)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local BlinkService = require(script.Parent.BlinkService)
local MovementGuard = require(script.Parent.MovementGuard)
local ReactionService = require(script.Parent.ReactionService)
local ServerConfig = require(ServerStorage.ServerConfig)

type Record = FighterRegistry.Record

local CombatService = {}

local BROADCAST_RADIUS = 350
local BROADPHASE_MARGIN = 24 -- corpo da vítima mais o que ela anda durante o rewind
local VOID_HEIGHT = -60

local REACTIONS: { Types.Reaction } = { "Flinch", "Launch", "Knockdown", "Slam" }

local core: CombatCore.Core
local combatRemote: RemoteEvent
local syncRemote: RemoteEvent
local limiter = RateLimiter.new(ServerConfig.Intent.ratePerSecond, ServerConfig.Intent.burst)
local deathHandlers: { [number]: () -> () } = {}
-- Correções acumuladas no tick: uma mensagem por jogador, não uma por golpe.
local needsSync: { [number]: boolean } = {}

-------------------------------------------------------------------------------
-- Rede
-------------------------------------------------------------------------------

local function broadcast(origin: Vector3, ...: any)
	for _, record in FighterRegistry.all() do
		local player = record.player
		if player and (record.root.Position - origin).Magnitude <= BROADCAST_RADIUS then
			combatRemote:FireClient(player, ...)
		end
	end
end

local function sync(record: Record)
	local fighter = core.fighters[record.id]
	if record.player and fighter then
		syncRemote:FireClient(record.player, CombatCore.snapshot(fighter))
	end
end

-------------------------------------------------------------------------------
-- Mundo visto pelo núcleo
-------------------------------------------------------------------------------

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.CollisionGroup = "Fighters" -- lutadores não bloqueiam a visão

local function hasClearPath(from: Vector3, to: Vector3, attacker: Record, victim: Record): boolean
	wallParams.FilterDescendantsInstances = { attacker.model, victim.model }
	return Workspace:Raycast(from, to - from, wallParams) == nil
end

-- O atacante enxerga os outros com atraso; o servidor confere o acerto contra
-- a posição que ele via, com teto para não punir quem joga com ping baixo.
local function rewindFor(record: Record): number
	local player = record.player
	if not player then
		return 0
	end
	local ping = player:GetNetworkPing()
	if ping ~= ping then
		return 0
	end
	return math.clamp(ping / 2 + Config.InterpolationDelay, 0, Config.MaxRewind)
end

local function findTargets(attackerId: number, hit: Types.HitSpec): { Types.Target }
	local targets: { Types.Target } = {}
	local attacker = FighterRegistry.get(attackerId)
	if not attacker then
		return targets
	end
	local origin = FighterRegistry.frame(attacker)
	local reach = hit.offset.Magnitude + hit.size.Magnitude / 2 + BROADPHASE_MARGIN
	local box = Hitbox.boxCFrame(origin, hit.offset, attacker.flying)
	local seenAt = Workspace:GetServerTimeNow() - rewindFor(attacker)
	for id, victim in FighterRegistry.all() do
		local current = FighterRegistry.frame(victim)
		if id ~= attackerId and (current.Position - origin.Position).Magnitude <= reach then
			-- Sob custódia a posição é do servidor: não há atraso a compensar.
			local frame = if victim.inCustody then nil else PositionHistory.at(victim.history, seenAt)
			local seen = frame or current
			if
				Hitbox.capsuleOverlaps(box, hit.size, seen.Position)
				and hasClearPath(origin.Position, seen.Position, attacker, victim)
			then
				table.insert(targets, {
					id = id,
					facingAttacker = Hitbox.isFacing(current, origin.Position, Config.BlockFacingDot),
				})
			end
		end
	end
	return targets
end

-------------------------------------------------------------------------------
-- Eventos do núcleo
-------------------------------------------------------------------------------

local function onEvent(event: Types.CombatEvent)
	if event.kind == "Hit" then
		local attacker, victim = FighterRegistry.get(event.attacker), FighterRegistry.get(event.victim)
		if not attacker or not victim then
			return
		end
		broadcast(
			victim.root.Position,
			Net.Code.Hit,
			attacker.model,
			victim.model,
			Kits.attackNumber(event.attack),
			event.hitIndex,
			event.result == "Blocked",
			table.find(REACTIONS, event.reaction)
		)
		if event.result == "Hit" then
			local fighter = core.fighters[event.victim]
			victim.humanoid.Health = fighter.health
			-- O estado da vítima muda logo após este evento; a física vem depois.
			ReactionService.queueHit(attacker, victim, event.reaction, event.push, event.lift)
			needsSync[victim.id] = true
		end
		return
	end

	local record = FighterRegistry.get(event.id)
	if not record then
		return
	end
	if event.kind == "State" then
		ReactionService.onState(record, event.state)
	elseif event.kind == "Action" then
		broadcast(record.root.Position, Net.Code.Action, record.model, Kits.attackNumber(event.attack), event.startedAt)
	elseif event.kind == "ActionEnd" then
		if event.interrupted then
			broadcast(record.root.Position, Net.Code.Interrupt, record.model)
		end
	elseif event.kind == "Dash" then
		MovementGuard.grantDash(record, event.direction)
		broadcast(
			record.root.Position,
			Net.Code.Dash,
			record.model,
			IntentCodec.directionNumber(event.direction),
			event.startedAt
		)
	elseif event.kind == "Motion" then
		MovementGuard.grantMotion(record, event.motion)
		if not record.player then
			ReactionService.lunge(record, event.motion)
		end
	elseif event.kind == "Blink" then
		local target = if event.target then FighterRegistry.get(event.target) else nil
		local from = FighterRegistry.frame(record).Position
		local arrival = BlinkService.perform(record, event.range, target, event.target == nil)
		broadcast(arrival.Position, Net.Code.Blink, record.model, from, arrival)
	elseif event.kind == "Countered" then
		local attacker = FighterRegistry.get(event.attacker)
		if attacker then
			broadcast(record.root.Position, Net.Code.Counter, record.model, attacker.model)
		end
	elseif event.kind == "Meter" then
		-- Para baixo: 99,97 mostrado como 100 faria o cliente ativar uma Ultimate que
		-- o servidor recusa.
		record.model:SetAttribute("Meter", math.floor(event.value * 10) / 10)
	elseif event.kind == "Ultimate" then
		record.model:SetAttribute("UltimateEnds", event.ends)
		broadcast(record.root.Position, Net.Code.Ultimate, record.model, event.ends)
	elseif event.kind == "Flight" then
		-- Os clientes acompanham pelo atributo "Flying": quem chega depois também vê.
		ReactionService.setFlying(record, event.active)
	elseif event.kind == "Death" then
		record.humanoid.Health = 0
		needsSync[record.id] = true
		local handler = deathHandlers[record.id]
		if handler then
			task.defer(handler)
		end
	end
end

-------------------------------------------------------------------------------
-- API
-------------------------------------------------------------------------------

function CombatService.register(model: Model, kitId: string, player: Player?, onDeath: () -> ()): Record
	local record = FighterRegistry.create(model, player)
	local kit = Kits.get(kitId)
	local now = Workspace:GetServerTimeNow()
	local fighter = CombatCore.add(core, record.id, kit, now)
	record.graceUntil = now + ServerConfig.Movement.SpawnGrace
	deathHandlers[record.id] = onDeath
	record.humanoid.MaxHealth = kit.maxHealth
	record.humanoid.Health = kit.maxHealth
	record.humanoid.WalkSpeed = Config.WalkSpeed
	record.humanoid.JumpPower = Config.JumpPower
	record.model:SetAttribute("Meter", 0)
	record.model:SetAttribute("UltimateEnds", 0)
	record.model:SetAttribute("Flying", false)
	ReactionService.onState(record, fighter.state)
	CollectionService:AddTag(model, "Fighter")

	-- Mortes fora do combate (botão de reset, queda) também passam pelo núcleo.
	record.humanoid.Died:Once(function()
		CombatCore.kill(core, record.id, Workspace:GetServerTimeNow())
	end)
	sync(record)
	return record
end

function CombatService.unregister(record: Record)
	if FighterRegistry.get(record.id) ~= record then
		return
	end
	deathHandlers[record.id] = nil
	needsSync[record.id] = nil
	CombatCore.remove(core, record.id)
	FighterRegistry.remove(record)
end

function CombatService.request(record: Record, intent: Types.Intent, backdate: number?): CombatCore.RequestResult
	if intent.kind == "Basic" then
		intent.airborne = Ground.isAirborne(record.root)
	end
	return CombatCore.request(core, record.id, intent, Workspace:GetServerTimeNow(), backdate)
end

function CombatService.fighter(record: Record): CombatCore.Fighter?
	return core.fighters[record.id]
end

function CombatService.fillMeter(record: Record)
	CombatCore.setMeter(core, record.id, Config.Meter.Max)
	sync(record)
end

local function onIntent(player: Player, kind: unknown, argument: unknown)
	if not RateLimiter.allow(limiter, player, os.clock()) then
		return
	end
	local intent = IntentCodec.decode(kind, argument)
	local record = FighterRegistry.fromPlayer(player)
	if not intent or not record then
		return
	end
	local ping = player:GetNetworkPing()
	local backdate = if ping == ping then math.clamp(ping / 2, 0, Config.MaxBackdate) else 0
	if CombatService.request(record, intent, backdate) == "Rejected" then
		sync(record) -- a previsão do cliente divergiu: corrige
	end
end

local function step(dt: number)
	local now = Workspace:GetServerTimeNow()
	MovementGuard.step(dt, now)
	for _, record in FighterRegistry.all() do
		PositionHistory.push(record.history, now, FighterRegistry.frame(record))
		-- Caiu no vazio, ou apagou o próprio corpo para não ser atingido.
		if record.root.Position.Y < VOID_HEIGHT or not record.root:IsDescendantOf(Workspace) then
			CombatCore.kill(core, record.id, now)
		elseif record.flying and not record.anchor then
			CombatCore.reportAirborne(core, record.id, Ground.isAirborne(record.root), now)
		end
	end
	CombatCore.tick(core, now)
	ReactionService.flush()
	for id in needsSync do
		local record = FighterRegistry.get(id)
		if record then
			sync(record)
		end
	end
	table.clear(needsSync)
end

function CombatService.init()
	combatRemote = Net.get("Combat")
	syncRemote = Net.get("Sync")
	core = CombatCore.new({ findTargets = findTargets }, onEvent)
	Net.get("Intent").OnServerEvent:Connect(onIntent)
	Players.PlayerRemoving:Connect(function(player)
		RateLimiter.forget(limiter, player)
		-- CharacterRemoving normalmente já limpou; com sinais adiados ele pode não
		-- chegar a rodar, e o registro ficaria na luta para sempre.
		for _, record in FighterRegistry.all() do
			if record.player == player then
				CombatService.unregister(record)
			end
		end
	end)
end

function CombatService.start()
	RunService.Heartbeat:Connect(step)
end

return CombatService
