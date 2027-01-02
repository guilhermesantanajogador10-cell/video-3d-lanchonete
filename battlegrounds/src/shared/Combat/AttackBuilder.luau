--!strict
-- Monta e valida golpes. Erros de dados aparecem ao carregar, não no meio da luta.

local Types = require(script.Parent.Parent.Types)

local AttackBuilder = {}

export type HitInput = {
	at: number,
	active: number?,
	size: Vector3,
	offset: Vector3,
	damage: number,
	stun: number?,
	reaction: Types.Reaction?,
	push: number?,
	lift: number?,
	blockable: boolean?,
	hitsRagdolled: boolean?,
	round: boolean?,
	upright: boolean?,
}

function AttackBuilder.hit(input: HitInput): Types.HitSpec
	local reaction: Types.Reaction = input.reaction or "Flinch"
	local spec: Types.HitSpec = {
		at = input.at,
		active = input.active or 0.06,
		size = input.size,
		offset = input.offset,
		damage = input.damage,
		stun = input.stun or 0,
		reaction = reaction,
		push = input.push or 0,
		lift = input.lift or 0,
		blockable = input.blockable ~= false,
		hitsRagdolled = input.hitsRagdolled == true,
		round = input.round,
		upright = input.upright,
	}
	table.freeze(spec :: any)
	return spec
end

function AttackBuilder.attack(spec: Types.AttackSpec): Types.AttackSpec
	local where = `golpe {spec.id}`
	assert(spec.duration > 0, `{where}: duração precisa ser positiva`)
	assert(spec.cooldown >= 0, `{where}: cooldown negativo`)
	assert(#spec.hits > 0 or spec.counter, `{where}: sem janela de acerto`)
	local blink, counter = spec.blink, spec.counter
	if blink then
		assert(blink.range > 0, `{where}: teletransporte sem alcance`)
		assert(blink.at < spec.hits[1].at, `{where}: acerta antes de chegar`)
	end
	if counter then
		assert(counter.active > 0 and counter.at + counter.active <= spec.duration, `{where}: postura passa do fim`)
	end
	for index, hit in spec.hits do
		assert(hit.at >= 0 and hit.active > 0, `{where}: janela {index} inválida`)
		assert(hit.at + hit.active <= spec.duration, `{where}: janela {index} passa do fim da ação`)
		local needsStun = hit.reaction == "Flinch" or hit.reaction == "Launch"
		assert(not needsStun or hit.stun > 0, `{where}: janela {index} precisa de stun`)
		assert(hit.damage >= 0, `{where}: dano negativo`)
	end
	for index, motion in spec.motion do
		assert(motion.at + motion.duration <= spec.duration, `{where}: investida {index} passa do fim`)
	end
	for _, cue in spec.cues do
		assert(cue.at >= 0 and cue.at <= spec.duration, `{where}: cue {cue.cue} fora da ação`)
	end
	for into, rule in spec.cancels do
		assert(rule.at >= 0 and rule.at <= spec.duration, `{where}: cancelamento {into} fora da ação`)
	end
	table.freeze(spec :: any)
	return spec
end

return AttackBuilder
