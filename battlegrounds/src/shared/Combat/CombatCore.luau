--!strict
-- Núcleo do combate: regras puras, sem nenhuma API do Roblox.
--
-- O servidor roda uma instância com todos os lutadores e é a única autoridade.
-- Cada cliente roda outra só com o próprio lutador, para responder ao toque na
-- hora; qualquer divergência é corrigida por applySnapshot.
--
-- Quem usa o núcleo entrega entradas (request) e o relógio (tick) e recebe de
-- volta eventos (emit). Nada aqui agenda threads: interromper uma ação é só
-- apagá-la, então um golpe cancelado nunca acerta "do além".

local Config = require(script.Parent.Parent.Config.Combat)
local Types = require(script.Parent.Parent.Types)
local ComboGuard = require(script.Parent.ComboGuard)

type FighterState = Types.FighterState
type AttackSpec = Types.AttackSpec
type HitSpec = Types.HitSpec
type Intent = Types.Intent

export type ActiveAction = {
	attack: AttackSpec,
	startedAt: number,
	connected: boolean, -- algum golpe acertou (libera cancelamentos "Hit")
	struck: { { [number]: boolean } }, -- por golpe, quem já foi atingido
	motionIndex: number, -- próxima investida a disparar
	blinked: boolean, -- já se teletransportou
	target: number?, -- alvo certo do teletransporte (contra-ataque)
}

export type Fighter = {
	id: number,
	kit: Types.Kit,
	health: number,
	state: FighterState,
	stateStart: number,
	stateEnds: number,
	action: ActiveAction?,
	chainStep: number,
	chainExpires: number,
	basicReadyAt: number,
	cooldowns: { [string]: number },
	blockHeld: boolean,
	invulnerableUntil: number,
	counteredAt: number, -- instante do último contra-ataque
	combo: ComboGuard.ComboState,
	meter: number,
	ultimateEnds: number, -- 0 = inativo
	flying: boolean, -- vale junto com qualquer estado
	liftedOff: boolean, -- já saiu do chão desde que ativou o voo
	flightStart: number,
	touchedAt: number?, -- em voo: desde quando encosta no chão
	buffered: Intent?,
	bufferedAt: number,
}

export type RequestResult = "Started" | "Buffered" | "Rejected"

type PendingHit = {
	attacker: Fighter,
	victim: Fighter,
	action: ActiveAction,
	hitIndex: number,
	facing: boolean,
}

export type Core = {
	world: Types.World,
	emit: (Types.CombatEvent) -> (),
	fighters: { [number]: Fighter },
	order: { number }, -- ordem estável: mesma entrada, mesmo resultado
	previousTick: number,
	pending: { PendingHit },
}

local CombatCore = {}

local FOREVER = math.huge
local MAX_STEP = 1 / 30
local MAX_SUBSTEPS = 30

function CombatCore.new(world: Types.World, emit: (Types.CombatEvent) -> ()): Core
	return {
		world = world,
		emit = emit,
		fighters = {},
		order = {},
		previousTick = -math.huge,
		pending = {},
	}
end

function CombatCore.add(core: Core, id: number, kit: Types.Kit, now: number): Fighter
	assert(core.fighters[id] == nil, `lutador {id} já existe`)
	local fighter: Fighter = {
		id = id,
		kit = kit,
		health = kit.maxHealth,
		state = "Free",
		stateStart = now,
		stateEnds = FOREVER,
		action = nil,
		chainStep = 0,
		chainExpires = 0,
		basicReadyAt = 0,
		cooldowns = {},
		blockHeld = false,
		invulnerableUntil = 0,
		counteredAt = -math.huge,
		combo = ComboGuard.new(),
		meter = 0,
		ultimateEnds = 0,
		flying = false,
		liftedOff = false,
		flightStart = 0,
		touchedAt = nil,
		buffered = nil,
		bufferedAt = 0,
	}
	core.fighters[id] = fighter
	table.insert(core.order, id)
	return fighter
end

function CombatCore.remove(core: Core, id: number)
	core.fighters[id] = nil
	local index = table.find(core.order, id)
	if index then
		table.remove(core.order, index)
	end
end

-------------------------------------------------------------------------------
-- Estados
-------------------------------------------------------------------------------

local function setState(core: Core, f: Fighter, state: FighterState, start: number, ends: number)
	f.state = state
	f.stateStart = start
	f.stateEnds = ends
	core.emit({ kind = "State", id = f.id, state = state, ends = ends })
end

local function endAction(core: Core, f: Fighter, interrupted: boolean)
	local action = f.action
	if action then
		f.action = nil
		core.emit({ kind = "ActionEnd", id = f.id, attack = action.attack, interrupted = interrupted })
	end
end

-- Volta ao controle do jogador; quem está segurando bloqueio já entra em guarda.
local function settle(core: Core, f: Fighter, now: number)
	if f.blockHeld then
		setState(core, f, "Blocking", now, FOREVER)
	else
		setState(core, f, "Free", now, FOREVER)
	end
end

local function setMeter(core: Core, f: Fighter, value: number)
	local clamped = math.clamp(value, 0, Config.Meter.Max)
	if clamped ~= f.meter then
		f.meter = clamped
		core.emit({ kind = "Meter", id = f.id, value = clamped })
	end
end

local function setFlying(core: Core, f: Fighter, active: boolean, now: number)
	if f.flying == active then
		return
	end
	f.flying = active
	f.liftedOff = false
	f.flightStart = now
	f.touchedAt = nil
	core.emit({ kind = "Flight", id = f.id, active = active })
end

local function setCooldown(core: Core, f: Fighter, key: string, readyAt: number)
	f.cooldowns[key] = readyAt
	core.emit({ kind = "Cooldown", id = f.id, key = key, readyAt = readyAt })
end

function CombatCore.isUltimateActive(f: Fighter): boolean
	return f.ultimateEnds > 0
end

function CombatCore.isInvulnerable(f: Fighter, now: number): boolean
	return now < f.invulnerableUntil
end

-------------------------------------------------------------------------------
-- Início de ações
-------------------------------------------------------------------------------

-- Instante em que a categoria passou a ser permitida, ou nil se ainda não é.
local function allowedSince(f: Fighter, into: Types.CancelInto, now: number): number?
	if f.state == "Free" then
		return f.stateStart
	end
	if f.state == "Attacking" then
		local action = f.action
		local rule = action and action.attack.cancels[into]
		if action and rule and (rule.requires == "Any" or action.connected) then
			local opensAt = action.startedAt + rule.at
			if now >= opensAt then
				return opensAt
			end
		end
	end
	return nil
end

local function beginAction(core: Core, f: Fighter, attack: AttackSpec, startedAt: number)
	endAction(core, f, true)
	-- Atacar abre mão da proteção de quem acabou de levantar.
	f.invulnerableUntil = math.min(f.invulnerableUntil, startedAt)
	local struck: { { [number]: boolean } } = {}
	for index in attack.hits do
		struck[index] = {}
	end
	f.action = {
		attack = attack,
		startedAt = startedAt,
		connected = false,
		struck = struck,
		motionIndex = 1,
		blinked = false,
		target = nil,
	}
	setState(core, f, "Attacking", startedAt, startedAt + attack.duration)
	core.emit({ kind = "Action", id = f.id, attack = attack, startedAt = startedAt })
end

-- Avança a sequência de M1; o quarto passo a encerra e cobra a pausa.
local function advanceChain(f: Fighter, attack: AttackSpec, step: number, startedAt: number)
	if step == #f.kit.basics.chain then
		f.chainStep = 0
		f.basicReadyAt = startedAt + attack.duration + Config.ChainCooldown
	else
		f.chainStep = step
		f.chainExpires = startedAt + attack.duration + Config.ChainWindow
	end
end

local function tryBasic(core: Core, f: Fighter, jumpHeld: boolean, airborne: boolean, now: number, backdate: number): boolean
	local since = allowedSince(f, "Basic", now)
	if not since or now < f.basicReadyAt then
		return false
	end
	local startedAt = math.max(now - backdate, since, f.basicReadyAt)

	local step = if f.chainStep > 0 and startedAt <= f.chainExpires then f.chainStep + 1 else 1
	local basics = f.kit.basics
	local attack = basics.chain[step]
	if step == #basics.chain then
		if airborne or f.flying then
			attack = basics.downslam
		elseif jumpHeld then
			attack = basics.uppercut
		end
	elseif f.flying then
		attack = basics.air[step]
	end

	beginAction(core, f, attack, startedAt)
	advanceChain(f, attack, step, startedAt)
	return true
end

local function tryAbility(core: Core, f: Fighter, slot: number, now: number, backdate: number): boolean
	local set = if CombatCore.isUltimateActive(f) then f.kit.ultimate else f.kit.abilities
	local attack = set[slot]
	local since = allowedSince(f, "Ability", now)
	if not attack or not since then
		return false
	end
	local readyAt = f.cooldowns[attack.id] or 0
	if now < readyAt then
		return false
	end
	local startedAt = math.max(now - backdate, since, readyAt)
	beginAction(core, f, attack, startedAt)
	setCooldown(core, f, attack.id, startedAt + attack.cooldown)
	return true
end

local function beginDash(core: Core, f: Fighter, direction: Types.DashDirection, startedAt: number)
	local spec = Config.Dash[direction]
	endAction(core, f, true)
	setState(core, f, "Dashing", startedAt, startedAt + spec.duration)
	setCooldown(core, f, spec.cooldownKey, startedAt + spec.cooldown)
	core.emit({ kind = "Dash", id = f.id, direction = direction, startedAt = startedAt })
end

local function tryDash(core: Core, f: Fighter, direction: Types.DashDirection, now: number, backdate: number): boolean
	local spec = Config.Dash[direction]
	local since = allowedSince(f, "Dash", now)
	local readyAt = f.cooldowns[spec.cooldownKey] or 0
	if not since or now < readyAt then
		return false
	end
	beginDash(core, f, direction, math.max(now - backdate, since, readyAt))
	return true
end

local function tryUltimate(core: Core, f: Fighter, now: number): boolean
	if f.state ~= "Free" or CombatCore.isUltimateActive(f) or f.meter < Config.Meter.Max then
		return false
	end
	-- Sem as quatro habilidades de Ultimate não há o que ativar.
	for slot = 1, 4 do
		if not f.kit.ultimate[slot] then
			return false
		end
	end
	f.ultimateEnds = now + Config.Meter.UltimateDuration
	core.emit({ kind = "Ultimate", id = f.id, active = true, ends = f.ultimateEnds })
	return true
end

-- Pedir o que já vale é aceito: quem pousa e decola em seguida pede o voo antes de
-- o servidor ter visto o pouso, e não pode perder a decolagem por isso.
local function tryFlight(core: Core, f: Fighter, on: boolean, now: number): boolean
	if on then
		if f.flying then
			-- Sem ter saído do chão o prazo não recomeça: repetir o pedido não segura
			-- ninguém voando parado no chão.
			if f.liftedOff then
				f.liftedOff = false
				f.flightStart = now
				f.touchedAt = nil
			end
			return true
		elseif f.state ~= "Free" then
			return false
		end
	elseif f.flying and (f.state == "Stunned" or f.state == "Ragdolled" or f.state == "Recovering") then
		return false -- desligar o voo não serve de fuga de combo
	end
	setFlying(core, f, on, now)
	return true
end

local function try(core: Core, f: Fighter, intent: Intent, now: number, backdate: number): boolean
	if intent.kind == "Basic" then
		return tryBasic(core, f, intent.jumpHeld, intent.airborne, now, backdate)
	elseif intent.kind == "Ability" then
		return tryAbility(core, f, intent.slot, now, backdate)
	elseif intent.kind == "Dash" then
		return tryDash(core, f, intent.direction, now, backdate)
	elseif intent.kind == "Ultimate" then
		return tryUltimate(core, f, now)
	elseif intent.kind == "Flight" then
		return tryFlight(core, f, intent.on, now)
	end
	return false
end

-- A entrada só entra na fila se faltar pouco para ela ser possível.
local function isWorthBuffering(f: Fighter, intent: Intent, now: number): boolean
	local horizon = now + Config.InputBuffer
	if intent.kind == "Ultimate" or intent.kind == "Block" or f.state == "Dead" then
		return false
	end

	-- Cooldown maior que a fila: não adianta esperar.
	if intent.kind == "Basic" then
		if f.basicReadyAt > horizon then
			return false
		end
	elseif intent.kind == "Dash" then
		if (f.cooldowns[Config.Dash[intent.direction].cooldownKey] or 0) > horizon then
			return false
		end
	elseif intent.kind == "Ability" then
		local set = if CombatCore.isUltimateActive(f) then f.kit.ultimate else f.kit.abilities
		local attack = set[intent.slot]
		if not attack or (f.cooldowns[attack.id] or 0) > horizon then
			return false
		end
	end

	if f.state == "Free" then
		return true
	end
	local action = f.action
	if action then
		local rule = action.attack.cancels[intent.kind :: Types.CancelInto]
		if rule and action.startedAt + rule.at <= horizon then
			return true
		end
	end
	return f.stateEnds <= horizon and f.state ~= "Ragdolled"
end

function CombatCore.request(core: Core, id: number, intent: Intent, now: number, backdate: number?): RequestResult
	local f = core.fighters[id]
	if not f or f.state == "Dead" then
		return "Rejected"
	end

	if intent.kind == "Block" then
		f.blockHeld = intent.held
		if intent.held and f.state == "Free" then
			setState(core, f, "Blocking", now, FOREVER)
		elseif not intent.held and f.state == "Blocking" then
			setState(core, f, "Free", now, FOREVER)
		end
		return "Started"
	end

	if try(core, f, intent, now, backdate or 0) then
		f.buffered = nil
		return "Started"
	end
	if isWorthBuffering(f, intent, now) then
		f.buffered = intent
		f.bufferedAt = now
		return "Buffered"
	end
	return "Rejected"
end

-------------------------------------------------------------------------------
-- Acertos
-------------------------------------------------------------------------------

local function knockdown(core: Core, victim: Fighter, now: number)
	local ends = now + Config.KnockdownTime
	setFlying(core, victim, false, now)
	setState(core, victim, "Ragdolled", now, ends)
	ComboGuard.lock(victim.combo, ends + Config.RecoverTime)
end

local function gainMeter(core: Core, f: Fighter, amount: number)
	if not CombatCore.isUltimateActive(f) then
		setMeter(core, f, f.meter + amount)
	end
end

local function kill(core: Core, victim: Fighter, killer: number?, now: number)
	if victim.state == "Dead" then
		return
	end
	victim.health = 0
	victim.buffered = nil
	endAction(core, victim, true)
	setFlying(core, victim, false, now)
	setState(core, victim, "Dead", now, FOREVER)
	core.emit({ kind = "Death", id = victim.id, killer = killer })
end

local function resolveHit(core: Core, pending: PendingHit, now: number)
	local attacker, victim, action = pending.attacker, pending.victim, pending.action
	local attack = action.attack
	local hit = attack.hits[pending.hitIndex]
	local struck = action.struck[pending.hitIndex]

	if struck[victim.id] or victim.state == "Dead" or CombatCore.isInvulnerable(victim, now) then
		return
	end
	if victim.state == "Recovering" or (victim.state == "Ragdolled" and not hit.hitsRagdolled) then
		return
	end
	struck[victim.id] = true
	if victim.counteredAt == now then
		return -- já desviou de outro golpe neste mesmo instante
	end
	local stance = victim.action
	local counter = stance and stance.attack.counter
	if stance and counter then
		local since = now - stance.startedAt
		if since >= counter.at and since < counter.at + counter.active then
			victim.counteredAt = now
			core.emit({ kind = "Countered", id = victim.id, attacker = attacker.id })
			beginAction(core, victim, counter.answer, now);
			(victim.action :: ActiveAction).target = attacker.id
			return
		end
	end
	action.connected = true

	local guarding = victim.state == "Blocking" and now >= victim.stateStart + Config.BlockStartup
	if guarding and pending.facing and hit.blockable then
		gainMeter(core, attacker, Config.Meter.PerBlockedHit)
		core.emit({
			kind = "Hit",
			attacker = attacker.id,
			victim = victim.id,
			attack = attack,
			hitIndex = pending.hitIndex,
			result = "Blocked",
			reaction = hit.reaction,
			damage = 0,
			push = 0,
			lift = 0,
		})
		return
	end

	local verdict = ComboGuard.register(victim.combo, now, hit)
	local reaction = verdict.reaction
	local damage = math.min(victim.health, hit.damage * verdict.damageScale)
	victim.health -= damage
	victim.buffered = nil
	victim.chainStep = 0
	gainMeter(core, attacker, damage * Config.Meter.PerDamageDealt)
	gainMeter(core, victim, damage * Config.Meter.PerDamageTaken)

	-- Antes do aviso de acerto: se a interrupção chegasse depois, apagaria nos
	-- clientes a animação de reação que o acerto acabou de tocar.
	endAction(core, victim, true)
	core.emit({
		kind = "Hit",
		attacker = attacker.id,
		victim = victim.id,
		attack = attack,
		hitIndex = pending.hitIndex,
		result = "Hit",
		reaction = reaction,
		damage = damage,
		push = hit.push,
		lift = hit.lift,
	})

	if victim.health <= 0 then
		kill(core, victim, attacker.id, now)
		return
	end

	if victim.state == "Ragdolled" then
		return -- dano em quem já caiu não prolonga a queda
	end
	if reaction == "Knockdown" or reaction == "Slam" then
		knockdown(core, victim, now)
	else
		-- Um golpe fraco nunca encurta o stun de um golpe forte.
		local ends = now + verdict.stun
		if victim.state == "Stunned" then
			ends = math.max(ends, victim.stateEnds)
		end
		setState(core, victim, "Stunned", now, ends)
		ComboGuard.lock(victim.combo, ends)
	end
end

-- Coleta primeiro e aplica depois: se dois golpes acertam no mesmo tick, os
-- dois valem. Sem isso, a ordem interna decidiria quem ganha a troca.
local function collectHits(core: Core, f: Fighter, now: number)
	local action = f.action
	if not action then
		return
	end
	for index, hit in action.attack.hits do
		local opens = action.startedAt + hit.at
		-- previousTick garante que uma queda de FPS não pule a janela inteira.
		if now >= opens and core.previousTick < opens + hit.active then
			for _, target in core.world.findTargets(f.id, hit) do
				local victim = core.fighters[target.id]
				if victim and victim ~= f and not action.struck[index][target.id] then
					table.insert(core.pending, {
						attacker = f,
						victim = victim,
						action = action,
						hitIndex = index,
						facing = target.facingAttacker,
					})
				end
			end
		end
	end
end

-- Teletransporte e investidas mudam a posição: rodam antes de colher acertos.
local function fireMotions(core: Core, f: Fighter, now: number)
	local action = f.action
	if not action then
		return
	end
	local blink = action.attack.blink
	if blink and not action.blinked and now >= action.startedAt + blink.at then
		action.blinked = true
		core.emit({ kind = "Blink", id = f.id, range = blink.range, target = action.target })
	end
	while true do
		local motion = action.attack.motion[action.motionIndex]
		if not motion or now < action.startedAt + motion.at then
			return
		end
		action.motionIndex += 1
		core.emit({ kind = "Motion", id = f.id, motion = motion })
	end
end

-------------------------------------------------------------------------------
-- Relógio
-------------------------------------------------------------------------------

local function advanceState(core: Core, f: Fighter, now: number)
	-- Um tick longo pode atravessar mais de um estado (queda -> levantar -> livre).
	while now >= f.stateEnds do
		local endedAt = f.stateEnds
		if f.state == "Attacking" then
			endAction(core, f, false)
			settle(core, f, endedAt)
		elseif f.state == "Ragdolled" then
			local ends = endedAt + Config.RecoverTime
			f.invulnerableUntil = ends + Config.RecoverInvulnerability
			setState(core, f, "Recovering", endedAt, ends)
		elseif f.state == "Recovering" then
			-- Levantou: o combo acabou. Sem isto, um golpe logo após a proteção
			-- contaria no combo vencido e derrubaria de novo, para sempre.
			ComboGuard.reset(f.combo)
			settle(core, f, endedAt)
		else
			settle(core, f, endedAt)
		end
	end
end

local function flushBuffer(core: Core, f: Fighter, now: number)
	local intent = f.buffered
	if not intent then
		return
	end
	if now - f.bufferedAt > Config.InputBuffer + 0.05 then
		f.buffered = nil
	elseif try(core, f, intent, now, 0) then
		f.buffered = nil
	end
end

-- A fila guarda só o número do slot, e o conjunto acabou de trocar: executar
-- agora daria uma habilidade que o jogador não pediu.
local function dropBufferedAbility(f: Fighter)
	if f.buffered and f.buffered.kind == "Ability" then
		f.buffered = nil
	end
end

local function advance(core: Core, now: number)
	table.clear(core.pending)
	for _, id in core.order do
		local f = core.fighters[id]
		fireMotions(core, f, now)
	end
	-- Em laço separado: quem se teletransporta neste tick já saiu do lugar para
	-- todos, não só para quem entrou na luta depois dele.
	for _, id in core.order do
		collectHits(core, core.fighters[id], now)
	end
	for _, pending in core.pending do
		resolveHit(core, pending, now)
	end
	for _, id in core.order do
		local f = core.fighters[id]
		if f.ultimateEnds > 0 and now >= f.ultimateEnds then
			f.ultimateEnds = 0
			dropBufferedAbility(f)
			setMeter(core, f, 0)
			core.emit({ kind = "Ultimate", id = f.id, active = false, ends = 0 })
		end
		advanceState(core, f, now)
		flushBuffer(core, f, now)
	end
	core.previousTick = now
end

-- Um quadro longo é dividido: num travamento do servidor, quem bateu primeiro
-- continua batendo primeiro, em vez de tudo valer como simultâneo.
function CombatCore.tick(core: Core, now: number)
	local gap = now - core.previousTick
	if gap > MAX_STEP and gap < math.huge then
		local steps = math.min(math.ceil(gap / MAX_STEP), MAX_SUBSTEPS)
		local start = core.previousTick
		for step = 1, steps - 1 do
			advance(core, start + gap * step / steps)
		end
	end
	advance(core, now)
end

-------------------------------------------------------------------------------
-- Integração
-------------------------------------------------------------------------------

function CombatCore.kill(core: Core, id: number, now: number)
	local f = core.fighters[id]
	if f then
		kill(core, f, nil, now)
	end
end

function CombatCore.setMeter(core: Core, id: number, value: number)
	local f = core.fighters[id]
	if f then
		setMeter(core, f, value)
	end
end

-- Usado no cliente: prazo da Ultimate segundo o servidor (0 = inativa). Só avisa
-- quando liga ou desliga; acertar o prazo não repete a transformação.
function CombatCore.setUltimate(core: Core, id: number, ends: number)
	local f = core.fighters[id]
	if not f then
		return
	end
	local wasActive = CombatCore.isUltimateActive(f)
	f.ultimateEnds = ends
	if wasActive ~= CombatCore.isUltimateActive(f) then
		dropBufferedAbility(f)
		core.emit({ kind = "Ultimate", id = id, active = not wasActive, ends = ends })
	end
end

-- Quem mede o mundo conta se o lutador está no ar. Tocar o chão depois de ter
-- decolado encerra o voo; raspar numa pedra ou na beira de uma ilha, não.
function CombatCore.reportAirborne(core: Core, id: number, airborne: boolean, now: number)
	local f = core.fighters[id]
	if not f or not f.flying then
		return
	elseif airborne then
		f.liftedOff = true
		f.touchedAt = nil
	elseif f.liftedOff then
		local touchedAt = f.touchedAt or now
		f.touchedAt = touchedAt
		if now - touchedAt >= Config.Flight.LandTime then
			setFlying(core, f, false, now)
		end
	elseif now >= f.flightStart + Config.Flight.LiftTimeout then
		setFlying(core, f, false, now)
	end
end

-- Usado no cliente: o servidor ligou ou desligou o voo sem a previsão saber.
function CombatCore.setFlying(core: Core, id: number, active: boolean, now: number)
	local f = core.fighters[id]
	if f then
		setFlying(core, f, active, now)
	end
end

-- Usado no cliente quando o servidor confirma um acerto da ação em curso.
function CombatCore.confirmHit(core: Core, id: number, attackId: string)
	local f = core.fighters[id]
	local action = f and f.action
	if action and action.attack.id == attackId then
		action.connected = true
	end
end

-- Usado no cliente quando o servidor aprovou um dash que a previsão não fez.
function CombatCore.forceDash(core: Core, id: number, direction: Types.DashDirection, startedAt: number, now: number)
	local f = core.fighters[id]
	if not f or f.state == "Dead" then
		return
	end
	local spec = Config.Dash[direction]
	if now < startedAt + spec.duration then
		f.buffered = nil
		beginDash(core, f, direction, startedAt)
	else
		setCooldown(core, f, spec.cooldownKey, startedAt + spec.cooldown)
	end
end

-- Usado no cliente quando o servidor começou um golpe diferente do previsto.
function CombatCore.forceAction(core: Core, id: number, attack: AttackSpec, startedAt: number, now: number)
	local f = core.fighters[id]
	if not f or f.state == "Dead" then
		return
	end
	if attack.cooldown > 0 then
		setCooldown(core, f, attack.id, startedAt + attack.cooldown)
	end
	if now >= startedAt + attack.duration then
		return
	end
	f.buffered = nil
	beginAction(core, f, attack, startedAt)
	local action = f.action :: ActiveAction
	while true do
		local motion = attack.motion[action.motionIndex]
		if not motion or now < startedAt + motion.at + motion.duration then
			break
		end
		action.motionIndex += 1 -- investida que já terminou não é repetida
	end
	local basics = f.kit.basics
	local step = table.find(basics.chain, attack) or table.find(basics.air, attack)
	if attack == basics.uppercut or attack == basics.downslam then
		step = #basics.chain
	end
	if step then
		advanceChain(f, attack, step, startedAt)
	end
end

function CombatCore.snapshot(f: Fighter): Types.Snapshot
	return {
		state = f.state,
		stateEnds = f.stateEnds,
		chainStep = f.chainStep,
		chainExpires = f.chainExpires,
		basicReadyAt = f.basicReadyAt,
		meter = f.meter,
		ultimateEnds = f.ultimateEnds,
		flying = f.flying,
		cooldowns = table.clone(f.cooldowns),
	}
end

-- A versão do servidor substitui a previsão local por inteiro.
function CombatCore.applySnapshot(core: Core, id: number, snapshot: Types.Snapshot, now: number)
	local f = core.fighters[id]
	if not f then
		return
	end
	f.buffered = nil
	f.chainStep = snapshot.chainStep
	f.chainExpires = snapshot.chainExpires
	f.basicReadyAt = snapshot.basicReadyAt
	f.meter = snapshot.meter
	CombatCore.setUltimate(core, id, snapshot.ultimateEnds)
	setFlying(core, f, snapshot.flying, now)
	f.cooldowns = table.clone(snapshot.cooldowns)
	endAction(core, f, true)

	local state = snapshot.state
	if state == "Attacking" or state == "Dashing" then
		-- O servidor ainda termina algo que a previsão já descartou: só espera.
		setState(core, f, "Attacking", now, snapshot.stateEnds)
	elseif state == "Free" or state == "Blocking" then
		-- O botão de defesa é do jogador: se ele já soltou enquanto a correção
		-- viajava, copiar "Blocking" prenderia o cliente numa guarda sem fim.
		settle(core, f, now)
	else
		setState(core, f, state, now, snapshot.stateEnds)
	end
end

return CombatCore
