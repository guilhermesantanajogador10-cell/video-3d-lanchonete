--!strict
-- Previsão local do combate e tradução dos eventos do servidor.
--
-- O mesmo núcleo do servidor roda aqui só com o lutador local e sem alvos: ele
-- decide na hora se o toque vira ação, para animação e movimento não esperarem
-- a rede. Acertos, vida e stun nunca são previstos; vêm do servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local CombatCore = require(Shared.Combat.CombatCore)
local Kits = require(Shared.Characters.Kits)
local IntentCodec = require(Shared.Network.IntentCodec)
local Net = require(Shared.Network.Net)
local Ground = require(Shared.Movement.Ground)
local LocalFighter = require(script.Parent.Parent.LocalFighter)
local LockOnController = require(script.Parent.LockOnController)
local MovementController = require(script.Parent.MovementController)
local AnimationController = require(script.Parent.AnimationController)
local EffectsController = require(script.Parent.EffectsController)

local CombatController = {}

local LOCAL_ID = 1
local REACTIONS: { Types.Reaction } = { "Flinch", "Launch", "Knockdown", "Slam" }

local player = Players.LocalPlayer
local core: CombatCore.Core
local intentRemote: RemoteEvent
local basicHeld = false
-- Golpes e dashes já mostrados que o servidor ainda não confirmou, do mais antigo ao novo.
local unconfirmed: { string } = {}
local isForcing = false
local AWAKEN_ECHO = 2 -- a Ultimate dura muito mais que isso
local lastAwaken = -math.huge
local FLIGHT_SETTLE = 0.25 -- somado ao ping: tempo para o servidor confirmar o voo
local flightSettlesAt = 0

local function setFlightShown(active: boolean)
	MovementController.setFlying(active)
	LockOnController.setFlying(active, MovementController.setDescending)
end

local function onLocalEvent(event: Types.CombatEvent)
	local body = LocalFighter.get()
	if not body then
		return
	end
	if event.kind == "State" then
		local fighter = core.fighters[LOCAL_ID]
		local action = fighter and fighter.action
		MovementController.applyState(event.state, action ~= nil and action.attack.canTurn)
		AnimationController.setState(body.model, event.state)
	elseif event.kind == "Action" then
		if not isForcing then
			table.insert(unconfirmed, event.attack.id)
		end
		MovementController.aimAtTarget()
		AnimationController.playAttack(body.model, event.attack, event.startedAt)
		EffectsController.scheduleCues(body.model, event.attack, event.startedAt)
	elseif event.kind == "ActionEnd" then
		if event.interrupted then
			MovementController.stop()
			EffectsController.cancelCues(body.model)
		end
	elseif event.kind == "Dash" then
		if not isForcing then
			table.insert(unconfirmed, event.direction)
		end
		MovementController.dash(event.direction)
		AnimationController.playDash(body.model, event.direction)
		EffectsController.dash(body.model)
	elseif event.kind == "Motion" then
		MovementController.lunge(event.motion)
	elseif event.kind == "Ultimate" then
		-- Uma correção que cruzou com o pedido pode desligar e religar a Ultimate:
		-- a transformação toca uma vez só.
		local now = Workspace:GetServerTimeNow()
		if event.active and now - lastAwaken > AWAKEN_ECHO then
			lastAwaken = now
			AnimationController.playAwaken(body.model)
			EffectsController.awaken(body.model)
		end
	elseif event.kind == "Flight" then
		flightSettlesAt = Workspace:GetServerTimeNow() + player:GetNetworkPing() + FLIGHT_SETTLE
		setFlightShown(event.active)
		AnimationController.setFlying(body.model, event.active)
		EffectsController.flight(body.model, event.active)
	end
	-- "Blink" não é previsto: só o servidor sabe onde o teletransporte termina.
end

local function send(intent: Types.Intent)
	if not core.fighters[LOCAL_ID] then
		return
	end
	local now = Workspace:GetServerTimeNow()
	if CombatCore.request(core, LOCAL_ID, intent, now) ~= "Rejected" then
		intentRemote:FireServer(IntentCodec.encode(intent))
	end
end

local function requestBasic()
	local body = LocalFighter.get()
	if body then
		send({
			kind = "Basic",
			jumpHeld = MovementController.isJumpHeld(),
			airborne = Ground.isAirborne(body.root),
		})
	end
end

function CombatController.setBasicHeld(held: boolean)
	basicHeld = held
	if held then
		requestBasic()
	end
end

function CombatController.setBlockHeld(held: boolean)
	send({ kind = "Block", held = held })
end

function CombatController.dash()
	send({ kind = "Dash", direction = MovementController.dashDirection() })
end

function CombatController.ability(slot: number)
	send({ kind = "Ability", slot = slot })
end

function CombatController.ultimate()
	send({ kind = "Ultimate" })
end

function CombatController.toggleFlight()
	local fighter = core.fighters[LOCAL_ID]
	if fighter then
		send({ kind = "Flight", on = not fighter.flying })
	end
end

function CombatController.fighter(): CombatCore.Fighter?
	return core.fighters[LOCAL_ID]
end

local function wasPredicted(name: string): boolean
	local index = table.find(unconfirmed, name)
	if not index then
		table.clear(unconfirmed)
		return false
	end
	for _ = 1, index do
		table.remove(unconfirmed, 1)
	end
	return true
end

-- O servidor começou uma ação do próprio jogador. Quase sempre é a prevista. Se
-- não for (ele viu "no ar" onde o cliente viu "no chão", ou o acerto que libera
-- o cancelamento chegou tarde aqui), vale a do servidor.
local function confirmOwn(code: number, number: number, startedAt: number)
	local now = Workspace:GetServerTimeNow()
	local attack = if code == Net.Code.Action then Kits.attackFromNumber(number) else nil
	local direction = if code == Net.Code.Dash then IntentCodec.directionFromNumber(number) else nil
	isForcing = true
	if attack and not wasPredicted(attack.id) then
		CombatCore.forceAction(core, LOCAL_ID, attack, startedAt, now)
	elseif direction and not wasPredicted(direction) then
		CombatCore.forceDash(core, LOCAL_ID, direction, startedAt, now)
	end
	isForcing = false
end

local function onCombat(code: number, model: Model?, ...: any)
	-- Com StreamingEnabled o modelo pode não existir neste cliente.
	if not model then
		return
	end
	local isLocal = model == player.Character
	if code == Net.Code.Hit then
		local victim, attackNumber, hitIndex, blocked, reactionNumber = ...
		local attack = Kits.attackFromNumber(attackNumber)
		if not victim or not attack then
			return
		end
		if isLocal then
			CombatCore.confirmHit(core, LOCAL_ID, attack.id)
		end
		AnimationController.playHit(model, victim, REACTIONS[reactionNumber], blocked, hitIndex)
		EffectsController.impact(model, victim, attack, REACTIONS[reactionNumber], blocked)
		return
	end
	if code == Net.Code.Blink then
		local from, arrival = ...
		if isLocal then
			MovementController.arrive(arrival)
		end
		EffectsController.blink(model, from, arrival.Position)
		return
	elseif code == Net.Code.Counter then
		local attacker = ...
		EffectsController.counter(model, attacker)
		return
	elseif code == Net.Code.Ultimate then
		local ends = ...
		if isLocal then
			CombatCore.setUltimate(core, LOCAL_ID, ends)
		elseif ends > 0 then
			AnimationController.playAwaken(model)
			EffectsController.awaken(model)
		end
		return
	end
	if isLocal then
		confirmOwn(code, ...)
		return -- o resto já foi previsto
	end
	if code == Net.Code.Action then
		local attackNumber, startedAt = ...
		local attack = Kits.attackFromNumber(attackNumber)
		if attack then
			AnimationController.playAttack(model, attack, startedAt)
			EffectsController.scheduleCues(model, attack, startedAt)
		end
	elseif code == Net.Code.Interrupt then
		AnimationController.interrupt(model)
		EffectsController.cancelCues(model)
	elseif code == Net.Code.Dash then
		local directionNumber = ...
		local direction = IntentCodec.directionFromNumber(directionNumber)
		if direction then
			AnimationController.playDash(model, direction)
			EffectsController.dash(model)
		end
	end
end

local function onSync(snapshot: Types.Snapshot)
	local now = Workspace:GetServerTimeNow()
	table.clear(unconfirmed)
	if core.fighters[LOCAL_ID] then
		CombatCore.applySnapshot(core, LOCAL_ID, snapshot, now)
	end
end

-- Pouso visto aqui no mesmo quadro. O servidor vê o dele um pouco depois; se os
-- dois ainda discordarem passado o tempo de confirmação, vale o do servidor.
local function updateFlight(fighter: CombatCore.Fighter, body: LocalFighter.Body, now: number)
	if fighter.flying then
		CombatCore.reportAirborne(core, LOCAL_ID, Ground.isAirborne(body.root), now)
	end
	local confirmed = body.model:GetAttribute("Flying") == true
	if confirmed ~= fighter.flying and now >= flightSettlesAt then
		CombatCore.setFlying(core, LOCAL_ID, confirmed, now)
	end
end

function CombatController.start()
	intentRemote = Net.get("Intent")
	core = CombatCore.new({
		findTargets = function()
			return {}
		end,
	}, onLocalEvent)

	LocalFighter.onSpawn(function(body)
		local function join()
			if core.fighters[LOCAL_ID] then
				CombatCore.remove(core, LOCAL_ID)
			end
			local kitId = (body.model:GetAttribute("Kit") :: string?) or Kits.DEFAULT
			CombatCore.add(core, LOCAL_ID, Kits.get(kitId), Workspace:GetServerTimeNow())
		end
		join()
		-- O servidor veste o corpo ao nascer, e isso pode chegar um instante depois dele.
		body.model:GetAttributeChangedSignal("Kit"):Connect(function()
			if LocalFighter.get() == body then
				join()
			end
		end)
		table.clear(unconfirmed)
		MovementController.applyState("Free", true)
		-- Quem acerta não recebe Sync; sem isto a previsão não saberia que a barra
		-- encheu e recusaria a Ultimate.
		body.model:GetAttributeChangedSignal("Meter"):Connect(function()
			if LocalFighter.get() == body then
				CombatCore.setMeter(core, LOCAL_ID, (body.model:GetAttribute("Meter") :: number?) or 0)
			end
		end)
	end)

	-- Renascer sem passar pela morte também encerra o voo e tira o Lock-on da tela.
	LocalFighter.onDespawn(function()
		setFlightShown(false)
	end)

	Net.get("Combat").OnClientEvent:Connect(onCombat)
	Net.get("Sync").OnClientEvent:Connect(onSync)

	RunService.PreSimulation:Connect(function()
		local now = Workspace:GetServerTimeNow()
		CombatCore.tick(core, now)
		-- Segurar o botão emenda a sequência; a fila evita reenviar por quadro.
		local fighter, body = core.fighters[LOCAL_ID], LocalFighter.get()
		if fighter and body then
			updateFlight(fighter, body, now)
		end
		if basicHeld and fighter and not fighter.buffered then
			requestBasic()
		end
	end)
end

return CombatController
