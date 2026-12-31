--!strict
-- Proteção contra combos infinitos. Um registro por vítima.
--
-- Garantia: do primeiro acerto até a vítima voltar a agir passam no máximo
-- MaxDuration + KnockdownTime + RecoverTime segundos, seja qual for a sequência.
--   1. cada acerto extra dá menos stun e menos dano;
--   2. o stun nunca passa do prazo do combo;
--   3. estourado o prazo, os acertos ou os lançamentos, o golpe vira derrubada,
--      e quem levanta fica invulnerável por um instante.
-- Soltar a vítima por um piscar de olhos não zera nada: é preciso ResetGrace.

local Config = require(script.Parent.Parent.Config.Combat)
local Types = require(script.Parent.Parent.Types)

local C = Config.Combo

export type ComboState = {
	hits: number,
	launches: number,
	startedAt: number,
	lockedUntil: number, -- quando a vítima fica livre
}

export type Verdict = {
	damageScale: number,
	stun: number,
	reaction: Types.Reaction,
}

local ComboGuard = {}

function ComboGuard.new(): ComboState
	return { hits = 0, launches = 0, startedAt = 0, lockedUntil = -math.huge }
end

function ComboGuard.reset(combo: ComboState)
	combo.hits = 0
	combo.launches = 0
	combo.startedAt = 0
	combo.lockedUntil = -math.huge
end

function ComboGuard.isOver(combo: ComboState, now: number): boolean
	return combo.hits == 0 or now > combo.lockedUntil + C.ResetGrace
end

function ComboGuard.register(combo: ComboState, now: number, hit: Types.HitSpec): Verdict
	if ComboGuard.isOver(combo, now) then
		ComboGuard.reset(combo)
		combo.startedAt = now
	end
	combo.hits += 1

	local extra = math.max(0, combo.hits - C.FreeHits)
	local damageScale = math.max(C.MinDamageScale, 1 - extra * C.DamageDecay)
	local stunScale = math.max(C.MinStunScale, C.StunDecay ^ extra)

	local reaction = hit.reaction
	local deadline = combo.startedAt + C.MaxDuration
	local stun = math.min(hit.stun * stunScale, deadline - now)

	if reaction == "Launch" then
		combo.launches += 1
		if combo.launches > C.MaxLaunches then
			reaction = "Knockdown"
		end
	end
	if combo.hits >= C.MaxHits or (hit.stun > 0 and stun < C.MinUsefulStun) then
		if reaction == "Flinch" or reaction == "Launch" then
			reaction = "Knockdown"
		end
	end

	if reaction == "Knockdown" or reaction == "Slam" then
		stun = 0
	end
	return { damageScale = damageScale, stun = stun, reaction = reaction }
end

-- O núcleo informa até quando a vítima ficará presa.
function ComboGuard.lock(combo: ComboState, untilTime: number)
	combo.lockedUntil = math.max(combo.lockedUntil, untilTime)
end

return ComboGuard
