--!strict
-- Fúria Incontrolável — configuração individual (nomes em Roster).
--
-- Corpo a corpo pesado: alcança um pouco mais, aguenta mais e demora mais a sair do golpe.
-- Como o kit se conecta:
--   M1 x3 -> Wild Rush              atropela e continua perto
--   Wild Rush -> Savage Grip        agarra, castiga e joga para cima
--   Savage Grip -> Emerald Burst    finaliza quem está no ar
--   Savage Grip -> Ground Breaker   finaliza em volta, de perto
-- Na Ultimate, Omega Roar e Primal Rampage abrem; as outras duas encerram.

local Types = require(script.Parent.Parent.Types)
local Basics = require(script.Parent.Basics)
local AttackBuilder = require(script.Parent.Parent.Combat.AttackBuilder)

local hit = AttackBuilder.hit
local PREFIX = "UntamedFury"

-------------------------------------------------------------------------------
-- Habilidades normais
-------------------------------------------------------------------------------

-- O agarrão é um stun sem empurrão: a vítima fica onde a mão alcança. Defender anula,
-- como em qualquer golpe.
local savageGrip = AttackBuilder.attack({
	id = `{PREFIX}.SavageGrip`,
	category = "Ability",
	role = "Extender",
	clip = "SavageGrip",
	duration = 1.20,
	cooldown = 11,
	canTurn = true,
	hits = {
		hit({ at = 0.20, active = 0.10, size = Vector3.new(5.5, 7, 6.5), offset = Vector3.new(0, 0, -3.25), damage = 2, stun = 0.7, push = 0 }),
		hit({ at = 0.44, size = Vector3.new(6, 8, 7.5), offset = Vector3.new(0, 0, -3.5), damage = 3, stun = 0.6, push = 0 }),
		hit({ at = 0.62, size = Vector3.new(6, 8, 7.5), offset = Vector3.new(0, 0, -3.5), damage = 3, stun = 0.6, push = 0 }),
		hit({
			at = 0.84,
			active = 0.10,
			size = Vector3.new(6.5, 9, 8),
			offset = Vector3.new(0, 0.5, -3.75),
			damage = 5,
			stun = 1.5,
			reaction = "Launch",
			push = 12,
			lift = 62,
		}),
	},
	motion = { { at = 0.08, duration = 0.14, speed = 62, lift = 0, stopAtTarget = true } },
	cues = {
		{ at = 0.16, cue = "HeavySwing" },
		{ at = 0.44, cue = "Squeeze" },
		{ at = 0.62, cue = "Squeeze" },
		{ at = 0.84, cue = "Rise" },
	},
	cancels = {
		Ability = { at = 1.00, requires = "Hit" },
		Dash = { at = 1.02, requires = "Hit" },
	},
})

local wildRush = AttackBuilder.attack({
	id = `{PREFIX}.WildRush`,
	category = "Ability",
	role = "Extender",
	clip = "WildRush",
	duration = 1.15,
	cooldown = 10,
	canTurn = true,
	hits = {
		hit({
			at = 0.18,
			active = 0.36,
			size = Vector3.new(7, 7, 7.5),
			offset = Vector3.new(0, 0, -3),
			damage = 4,
			stun = 1.0,
			push = 12,
		}),
		hit({ at = 0.72, size = Vector3.new(7, 7, 8), offset = Vector3.new(0, 0, -4), damage = 6, stun = 1.15, push = 12 }),
	},
	motion = {
		{ at = 0.16, duration = 0.38, speed = 76, lift = 0, stopAtTarget = true },
		{ at = 0.62, duration = 0.12, speed = 40, lift = 0, stopAtTarget = true },
	},
	cues = {
		{ at = 0.14, cue = "Burst" },
		{ at = 0.66, cue = "HeavySwing" },
	},
	cancels = {
		Basic = { at = 0.98, requires = "Hit" },
		Ability = { at = 0.90, requires = "Hit" },
		Dash = { at = 0.94, requires = "Hit" },
	},
})

local groundBreaker = AttackBuilder.attack({
	id = `{PREFIX}.GroundBreaker`,
	category = "Ability",
	role = "Finisher",
	clip = "GroundBreaker",
	duration = 1.15,
	cooldown = 13,
	canTurn = true,
	hits = {
		hit({
			at = 0.46,
			active = 0.12,
			size = Vector3.new(20, 11, 20),
			offset = Vector3.new(0, 0, -6),
			damage = 15,
			reaction = "Knockdown",
			push = 46,
			lift = 46,
			round = true,
		}),
	},
	motion = {},
	cues = {
		{ at = 0.02, cue = "Gather" },
		{ at = 0.38, cue = "HeavySwing" },
		{ at = 0.46, cue = "Crash" },
	},
	cancels = {},
})

local emeraldHits: { Types.HitSpec } = {}
for index = 0, 2 do
	table.insert(emeraldHits, hit({
		at = 0.40 + index * 0.11,
		size = Vector3.new(11, 12, 26),
		offset = Vector3.new(0, 1, -14),
		damage = 2.5,
		stun = 0.5,
		push = 4,
	}))
end
table.insert(emeraldHits, hit({
	at = 0.76,
	active = 0.10,
	size = Vector3.new(13, 14, 30),
	offset = Vector3.new(0, 1, -16),
	damage = 10,
	reaction = "Knockdown",
	push = 80,
	lift = 28,
}))

local emeraldBurst = AttackBuilder.attack({
	id = `{PREFIX}.EmeraldBurst`,
	category = "Ability",
	role = "Finisher",
	clip = "EmeraldBurst",
	duration = 1.25,
	cooldown = 14,
	canTurn = true,
	hits = emeraldHits,
	motion = {},
	cues = {
		{ at = 0.02, cue = "Charge" },
		{ at = 0.40, cue = "Blast" },
		{ at = 0.76, cue = "BlastBurst" },
	},
	cancels = {},
})

-------------------------------------------------------------------------------
-- Ultimate: Fúria Lendária
-------------------------------------------------------------------------------

local RAMPAGE = { 0.20, 0.38, 0.56, 0.74, 0.92, 1.10 }
local rampageHits: { Types.HitSpec } = {}
local rampageMotion: { Types.MotionSpec } = {
	{ at = 0.05, duration = 0.14, speed = 88, lift = 0, stopAtTarget = true },
}
local rampageCues: { Types.CueSpec } = { { at = 0.02, cue = "Burst" } }
for index, at in RAMPAGE do
	table.insert(rampageHits, hit({
		at = at,
		size = Vector3.new(7, 7.5, 8),
		offset = Vector3.new(0, 0, -4),
		damage = 2.3,
		stun = 0.6,
		push = 9,
	}))
	table.insert(rampageCues, { at = at - 0.04, cue = "HeavySwing" })
	if index > 1 then
		table.insert(rampageMotion, { at = at - 0.06, duration = 0.09, speed = 30, lift = 0, stopAtTarget = true })
	end
end
table.insert(rampageHits, hit({
	at = 1.36,
	active = 0.10,
	size = Vector3.new(8, 9, 9),
	offset = Vector3.new(0, 0, -4.5),
	damage = 5,
	stun = 1.9,
	push = 14,
}))
table.insert(rampageMotion, { at = 1.26, duration = 0.10, speed = 40, lift = 0, stopAtTarget = true })
table.insert(rampageCues, { at = 1.18, cue = "Gather" })
table.insert(rampageCues, { at = 1.32, cue = "HeavySwing" })

local primalRampage = AttackBuilder.attack({
	id = `{PREFIX}.PrimalRampage`,
	category = "Ability",
	role = "Extender",
	clip = "PrimalRampage",
	duration = 1.80,
	cooldown = 14,
	canTurn = true,
	hits = rampageHits,
	motion = rampageMotion,
	cues = rampageCues,
	cancels = {
		Ability = { at = 1.52, requires = "Hit" },
		Dash = { at = 1.50, requires = "Hit" },
	},
})

local giantCrusher = AttackBuilder.attack({
	id = `{PREFIX}.GiantCrusher`,
	category = "Ability",
	role = "Finisher",
	clip = "GiantCrusher",
	duration = 1.25,
	cooldown = 13,
	canTurn = false,
	hits = {
		hit({
			at = 0.56,
			active = 0.14,
			size = Vector3.new(16, 15, 18),
			offset = Vector3.new(0, -2, -3),
			damage = 13.8,
			reaction = "Slam",
			push = 12,
			lift = -90,
		}),
	},
	motion = {
		{ at = 0.14, duration = 0.22, speed = 16, lift = 44, stopAtTarget = false },
		{ at = 0.42, duration = 0.20, speed = 40, lift = -60, stopAtTarget = true },
	},
	cues = {
		{ at = 0.04, cue = "Gather" },
		{ at = 0.42, cue = "HeavySwing" },
		{ at = 0.60, cue = "GreatCrash" },
	},
	cancels = {},
})

-- Em volta dele. Abre a luta contra quem cerca: prende, mas não derruba.
local omegaRoar = AttackBuilder.attack({
	id = `{PREFIX}.OmegaRoar`,
	category = "Ability",
	role = "Extender",
	clip = "OmegaRoar",
	duration = 1.15,
	cooldown = 14,
	canTurn = false,
	hits = {
		hit({ at = 0.38, size = Vector3.new(20, 16, 20), offset = Vector3.zero, damage = 3, stun = 0.7, push = 0, round = true }),
		hit({
			at = 0.58,
			active = 0.10,
			size = Vector3.new(28, 18, 28),
			offset = Vector3.zero,
			damage = 4,
			stun = 1.5,
			push = 10,
			round = true,
		}),
	},
	motion = {},
	cues = {
		{ at = 0.02, cue = "Implode" },
		{ at = 0.38, cue = "Roar" },
	},
	cancels = {
		Ability = { at = 0.80, requires = "Hit" },
		Dash = { at = 0.80, requires = "Hit" },
	},
})

local catastropheHits: { Types.HitSpec } = {}
for index = 0, 4 do
	table.insert(catastropheHits, hit({
		at = 0.80 + index * 0.18,
		size = Vector3.new(34, 22, 34),
		offset = Vector3.zero,
		damage = 3,
		stun = 0.7,
		push = 0,
		round = true,
	}))
end
table.insert(catastropheHits, hit({
	at = 1.78,
	active = 0.12,
	size = Vector3.new(44, 28, 44),
	offset = Vector3.zero,
	damage = 13,
	reaction = "Knockdown",
	push = 90,
	lift = 50,
	round = true,
}))

local emeraldCatastrophe = AttackBuilder.attack({
	id = `{PREFIX}.EmeraldCatastrophe`,
	category = "Ability",
	role = "Finisher",
	clip = "EmeraldCatastrophe",
	duration = 2.30,
	cooldown = 20,
	canTurn = false,
	hits = catastropheHits,
	motion = {},
	cues = {
		{ at = 0.02, cue = "Implode" },
		{ at = 0.80, cue = "Eruption" },
		{ at = 1.78, cue = "Nova" },
	},
	cancels = {},
})

local kit: Types.Kit = {
	id = PREFIX,
	maxHealth = 110,
	basics = Basics.build({
		prefix = PREFIX,
		damageScale = 1,
		reachBonus = 0.5,
	}),
	abilities = { savageGrip, wildRush, groundBreaker, emeraldBurst },
	ultimate = { primalRampage, giantCrusher, omegaRoar, emeraldCatastrophe },
}

return kit
