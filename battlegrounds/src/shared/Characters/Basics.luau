--!strict
-- Sequência de quatro M1 com variações de uppercut e downslam no 4º golpe.
-- Cada personagem pode ajustar dano e alcance; o ritmo é comum a todos, para
-- que o tempo de reação aprendido com um sirva contra os outros.

local Types = require(script.Parent.Parent.Types)
local AttackBuilder = require(script.Parent.Parent.Combat.AttackBuilder)

export type Tuning = {
	prefix: string, -- prefixo dos ids, ex.: "InstinctiveWarrior"
	damageScale: number,
	reachBonus: number, -- studs a mais no alcance
}

local Basics = {}

local function jab(tuning: Tuning, step: number, damage: number, stun: number, clip: string): Types.AttackSpec
	return AttackBuilder.attack({
		id = `{tuning.prefix}.M1_{step}`,
		category = "Basic",
		role = "Starter",
		clip = clip,
		duration = 0.40,
		cooldown = 0,
		canTurn = true,
		hits = {
			AttackBuilder.hit({
				at = 0.13,
				size = Vector3.new(5, 5.5, 5.5 + tuning.reachBonus),
				offset = Vector3.new(0, 0, -(3 + tuning.reachBonus / 2)),
				damage = damage * tuning.damageScale,
				stun = stun,
				push = 11,
			}),
		},
		motion = { { at = 0.05, duration = 0.10, speed = 24, lift = 0, stopAtTarget = true } },
		cues = { { at = 0.09, cue = "Swing" } },
		cancels = {
			Basic = { at = 0.30, requires = "Any" },
			Ability = { at = 0.20, requires = "Hit" },
			Dash = { at = 0.22, requires = "Hit" },
		},
	})
end

-- Em voo: mesmo ritmo, mais avanço e uma caixa mais alta, porque os dois se
-- movem nas três direções.
local function airJab(tuning: Tuning, step: number, damage: number, stun: number): Types.AttackSpec
	local clip = `M1Air_{step}`
	return AttackBuilder.attack({
		id = `{tuning.prefix}.{clip}`,
		category = "Basic",
		role = "Starter",
		clip = clip,
		duration = 0.40,
		cooldown = 0,
		canTurn = true,
		hits = {
			AttackBuilder.hit({
				at = 0.13,
				size = Vector3.new(6, 7, 6.5 + tuning.reachBonus),
				offset = Vector3.new(0, 0, -(3.5 + tuning.reachBonus / 2)),
				damage = damage * tuning.damageScale,
				stun = stun,
				push = 11,
			}),
		},
		motion = { { at = 0.04, duration = 0.12, speed = 34, lift = 0, stopAtTarget = true } },
		cues = { { at = 0.09, cue = "Swing" } },
		cancels = {
			Basic = { at = 0.30, requires = "Any" },
			Ability = { at = 0.20, requires = "Hit" },
			Dash = { at = 0.22, requires = "Hit" },
		},
	})
end

function Basics.build(tuning: Tuning): Types.BasicSet
	local reach = tuning.reachBonus
	local set: Types.BasicSet = {
		chain = {
			jab(tuning, 1, 3.5, 0.58, "M1_1"),
			jab(tuning, 2, 3.5, 0.58, "M1_2"),
			-- Stun maior no 3º: dá tempo de pular e emendar o downslam.
			jab(tuning, 3, 4.0, 0.85, "M1_3"),
			AttackBuilder.attack({
				id = `{tuning.prefix}.M1_4`,
				category = "Basic",
				role = "Finisher",
				clip = "M1_4",
				duration = 0.55,
				cooldown = 0,
				canTurn = true,
				hits = {
					AttackBuilder.hit({
						at = 0.18,
						active = 0.08,
						size = Vector3.new(5.5, 5.5, 6.5 + reach),
						offset = Vector3.new(0, 0, -(3.5 + reach / 2)),
						damage = 5 * tuning.damageScale,
						reaction = "Knockdown",
						push = 62,
						lift = 24,
					}),
				},
				motion = { { at = 0.07, duration = 0.13, speed = 30, lift = 0, stopAtTarget = true } },
				cues = { { at = 0.14, cue = "HeavySwing" } },
				cancels = {},
			}),
		},

		air = {
			airJab(tuning, 1, 3.5, 0.58),
			airJab(tuning, 2, 3.5, 0.58),
			airJab(tuning, 3, 4.0, 0.65),
		},

		-- 4º golpe no chão com o pulo segurado: lança e abre extensão aérea.
		uppercut = AttackBuilder.attack({
			id = `{tuning.prefix}.Uppercut`,
			category = "Basic",
			role = "Extender",
			clip = "Uppercut",
			duration = 0.50,
			cooldown = 0,
			canTurn = true,
			hits = {
				AttackBuilder.hit({
					at = 0.17,
					active = 0.08,
					size = Vector3.new(5, 7.5, 5.5 + reach),
					offset = Vector3.new(0, 1, -(3 + reach / 2)),
					damage = 4.5 * tuning.damageScale,
					stun = 1.05,
					reaction = "Launch",
					push = 7,
					lift = 64,
				}),
			},
			motion = { { at = 0.08, duration = 0.10, speed = 22, lift = 0, stopAtTarget = true } },
			cues = { { at = 0.13, cue = "HeavySwing" } },
			cancels = {
				Ability = { at = 0.28, requires = "Hit" },
				Dash = { at = 0.30, requires = "Hit" },
			},
		}),

		-- 4º golpe no ar: crava no chão.
		downslam = AttackBuilder.attack({
			id = `{tuning.prefix}.Downslam`,
			category = "Basic",
			role = "Finisher",
			clip = "Downslam",
			duration = 0.60,
			cooldown = 0,
			canTurn = true,
			hits = {
				AttackBuilder.hit({
					at = 0.16,
					active = 0.12,
					size = Vector3.new(6, 9, 6 + reach),
					offset = Vector3.new(0, -2, -(2.5 + reach / 2)),
					damage = 6 * tuning.damageScale,
					reaction = "Slam",
					push = 8,
					lift = -85,
				}),
			},
			motion = { { at = 0.16, duration = 0.14, speed = 6, lift = -60, stopAtTarget = true } },
			cues = { { at = 0.12, cue = "HeavySwing" } },
			cancels = {},
		}),
	}
	table.freeze(set :: any)
	return set
end

return Basics
