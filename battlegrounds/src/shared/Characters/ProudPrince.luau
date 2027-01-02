--!strict
-- Príncipe Orgulhoso — configuração individual (nomes em Roster).
--
-- Luta a distância e pune quem foge. Como o kit se conecta:
--   M1 x3 -> Royal Assault          chega perto e prende
--   Royal Assault -> Bullet Storm   segura a vítima de longe
--   Bullet Storm -> Purple Cannon   finaliza de longe
--   Bullet Storm -> Crushing Drop   finaliza de perto, e também pega quem está no ar
-- Na Ultimate, Final Judgment abre para qualquer uma das outras.

local Types = require(script.Parent.Parent.Types)
local Basics = require(script.Parent.Basics)
local AttackBuilder = require(script.Parent.Parent.Combat.AttackBuilder)

local hit = AttackBuilder.hit
local PREFIX = "ProudPrince"

-- Projétil: caixas que avançam com ele. Quem está no caminho só é pego pelo trecho
-- em que está.
type Shot = {
	from: number, -- saída
	interval: number, -- entre um trecho e o seguinte
	steps: number,
	start: number, -- frente do primeiro trecho, em studs
	stride: number,
	size: Vector3,
	damage: number,
	stun: number?,
	reaction: Types.Reaction?,
	push: number,
	lift: number?,
}
local function shot(spec: Shot): { Types.HitSpec }
	local hits = {}
	for step = 0, spec.steps - 1 do
		table.insert(hits, hit({
			at = spec.from + step * spec.interval,
			active = spec.interval,
			size = spec.size,
			offset = Vector3.new(0, 0, -(spec.start + step * spec.stride)),
			damage = spec.damage,
			stun = spec.stun,
			reaction = spec.reaction,
			push = spec.push,
			lift = spec.lift,
		}))
	end
	return hits
end

-------------------------------------------------------------------------------
-- Habilidades normais
-------------------------------------------------------------------------------

local royalAssault = AttackBuilder.attack({
	id = `{PREFIX}.RoyalAssault`,
	category = "Ability",
	role = "Extender",
	clip = "RoyalAssault",
	duration = 0.98,
	cooldown = 9,
	canTurn = true,
	hits = {
		hit({ at = 0.17, size = Vector3.new(5.5, 6, 7), offset = Vector3.new(0, 0, -3.5), damage = 2.5, stun = 0.5, push = 8 }),
		hit({ at = 0.33, size = Vector3.new(5.5, 6, 7), offset = Vector3.new(0, 0, -3.5), damage = 2.5, stun = 0.5, push = 8 }),
		hit({ at = 0.49, size = Vector3.new(5.5, 6, 7), offset = Vector3.new(0, 0, -3.5), damage = 2.5, stun = 0.55, push = 8 }),
		-- Chute que afasta: abre o espaço da Bullet Storm.
		hit({ at = 0.68, size = Vector3.new(6, 6, 7.5), offset = Vector3.new(0, 0, -3.75), damage = 4, stun = 1.15, push = 34 }),
	},
	motion = {
		{ at = 0.04, duration = 0.13, speed = 84, lift = 0, stopAtTarget = true },
		{ at = 0.29, duration = 0.08, speed = 24, lift = 0, stopAtTarget = true },
		{ at = 0.45, duration = 0.08, speed = 24, lift = 0, stopAtTarget = true },
		{ at = 0.60, duration = 0.10, speed = 30, lift = 0, stopAtTarget = true },
	},
	cues = {
		{ at = 0.02, cue = "Burst" },
		{ at = 0.14, cue = "Swing" },
		{ at = 0.30, cue = "Swing" },
		{ at = 0.46, cue = "Swing" },
		{ at = 0.64, cue = "HeavySwing" },
	},
	cancels = {
		Basic = { at = 0.84, requires = "Hit" },
		Ability = { at = 0.76, requires = "Hit" },
		Dash = { at = 0.78, requires = "Hit" },
	},
})

local STORM_LENGTH = 38
local stormHits: { Types.HitSpec } = {}
for index = 0, 7 do
	table.insert(stormHits, hit({
		at = 0.38 + index * 0.09,
		size = Vector3.new(5, 12, STORM_LENGTH), -- alta, para valer em ladeira
		offset = Vector3.new(0, 0, -(STORM_LENGTH / 2 + 1)),
		damage = 1.4,
		stun = if index == 7 then 1.5 else 0.42, -- o último segura até a próxima habilidade
		push = 3,
	}))
end

local bulletStorm = AttackBuilder.attack({
	id = `{PREFIX}.BulletStorm`,
	category = "Ability",
	role = "Extender",
	clip = "BulletStorm",
	duration = 1.44,
	cooldown = 12,
	canTurn = true,
	hits = stormHits,
	motion = {},
	cues = {
		{ at = 0.02, cue = "Gather" },
		{ at = 0.36, cue = "Volley" },
	},
	cancels = {
		Ability = { at = 1.12, requires = "Hit" },
		Dash = { at = 1.14, requires = "Hit" },
	},
})

local crushingDrop = AttackBuilder.attack({
	id = `{PREFIX}.CrushingDrop`,
	category = "Ability",
	role = "Finisher",
	clip = "CrushingDrop",
	duration = 0.92,
	cooldown = 11,
	canTurn = false,
	hits = {
		hit({
			at = 0.40,
			active = 0.14,
			size = Vector3.new(8, 13, 13), -- alta e um pouco para trás: ele passa por cima do alvo
			offset = Vector3.new(0, -2, -2.5),
			damage = 14,
			reaction = "Slam",
			push = 10,
			lift = -85,
		}),
	},
	motion = {
		{ at = 0.08, duration = 0.18, speed = 14, lift = 42, stopAtTarget = false },
		{ at = 0.30, duration = 0.16, speed = 36, lift = -62, stopAtTarget = true },
	},
	cues = {
		{ at = 0.06, cue = "Gather" },
		{ at = 0.30, cue = "HeavySwing" },
		{ at = 0.44, cue = "Crash" },
	},
	cancels = {},
})

local purpleCannon = AttackBuilder.attack({
	id = `{PREFIX}.PurpleCannon`,
	category = "Ability",
	role = "Finisher",
	clip = "PurpleCannon",
	duration = 1.05,
	cooldown = 14,
	canTurn = true,
	hits = shot({
		from = 0.46,
		interval = 0.08,
		steps = 3,
		start = 10,
		stride = 18,
		size = Vector3.new(7, 16, 20), -- alta, para valer em ladeira
		damage = 16,
		reaction = "Knockdown",
		push = 78,
		lift = 24,
	}),
	motion = {},
	cues = {
		{ at = 0.02, cue = "Charge" },
		{ at = 0.46, cue = "Shell" },
	},
	cancels = {},
})

-------------------------------------------------------------------------------
-- Ultimate: Orgulho Absoluto
-------------------------------------------------------------------------------

-- Coluna que cai à frente: a primeira janela prende, a segunda é a queda.
local PILLAR = Vector3.new(0, 10, -15)
local finalJudgment = AttackBuilder.attack({
	id = `{PREFIX}.FinalJudgment`,
	category = "Ability",
	role = "Extender",
	clip = "FinalJudgment",
	duration = 1.50,
	cooldown = 13,
	canTurn = true,
	hits = {
		hit({
			at = 0.40,
			active = 0.08,
			size = Vector3.new(13, 30, 24),
			offset = PILLAR,
			damage = 4,
			stun = 0.8,
			push = 0,
			upright = true,
		}),
		hit({
			at = 0.78,
			active = 0.12,
			size = Vector3.new(13, 30, 26),
			offset = PILLAR,
			damage = 9,
			stun = 2.0, -- cobre a queda e a carga da próxima
			reaction = "Launch",
			push = 4,
			lift = 62,
			upright = true,
		}),
	},
	motion = {},
	cues = {
		{ at = 0.02, cue = "Gather" },
		{ at = 0.36, cue = "Verdict" },
		{ at = 0.78, cue = "Pillar" },
	},
	cancels = {
		Ability = { at = 1.30, requires = "Hit" },
		Dash = { at = 1.05, requires = "Hit" },
	},
})

-- Em volta dele, inclusive atrás. De perto, é a resposta a quem cerca.
local royalExplosion = AttackBuilder.attack({
	id = `{PREFIX}.RoyalExplosion`,
	category = "Ability",
	role = "Finisher",
	clip = "RoyalExplosion",
	duration = 1.20,
	cooldown = 13,
	canTurn = false,
	hits = {
		hit({
			at = 0.52,
			active = 0.12,
			size = Vector3.new(28, 20, 28),
			offset = Vector3.zero,
			damage = 16,
			reaction = "Knockdown",
			push = 84,
			lift = 40,
			round = true,
		}),
	},
	motion = {},
	cues = {
		{ at = 0.02, cue = "Implode" },
		{ at = 0.52, cue = "Nova" },
	},
	cancels = {},
})

local sphereHits = shot({
	from = 0.78,
	interval = 0.13,
	steps = 5,
	start = 8,
	stride = 11,
	size = Vector3.new(13, 14, 14),
	damage = 4,
	stun = 1.1, -- até a explosão
	push = 12,
})
table.insert(sphereHits, hit({
	at = 1.48,
	active = 0.10,
	size = Vector3.new(18, 22, 62),
	offset = Vector3.new(0, 0, -32),
	damage = 14,
	reaction = "Knockdown",
	push = 70,
	lift = 46,
}))

local destructionSphere = AttackBuilder.attack({
	id = `{PREFIX}.DestructionSphere`,
	category = "Ability",
	role = "Finisher",
	clip = "DestructionSphere",
	duration = 1.95,
	cooldown = 16,
	canTurn = false,
	hits = sphereHits,
	motion = {},
	cues = {
		{ at = 0.10, cue = "GreatCharge" }, -- 0,68 s de som até o disparo
		{ at = 0.78, cue = "Sphere" },
		{ at = 1.48, cue = "SphereBurst" },
	},
	cancels = {},
})

local flashHits: { Types.HitSpec } = {}
for index = 0, 6 do
	table.insert(flashHits, hit({
		at = 0.84 + index * 0.10,
		size = Vector3.new(12, 13, 72),
		offset = Vector3.new(0, 0, -37),
		damage = 2.2,
		stun = 0.45,
		push = 5,
	}))
end
table.insert(flashHits, hit({
	at = 1.58,
	active = 0.10,
	size = Vector3.new(15, 16, 74),
	offset = Vector3.new(0, 0, -38), -- o Divine Counter precisa alcançar quem atira do limite
	damage = 17,
	reaction = "Knockdown",
	push = 100,
	lift = 34,
}))

local ultimateFlash = AttackBuilder.attack({
	id = `{PREFIX}.UltimateFlash`,
	category = "Ability",
	role = "Finisher",
	clip = "UltimateFlash",
	duration = 2.05,
	cooldown = 20,
	canTurn = true,
	hits = flashHits,
	motion = {},
	cues = {
		{ at = 0.16, cue = "GreatCharge" },
		{ at = 0.84, cue = "GreatBeam" },
		{ at = 1.58, cue = "GreatBeamBurst" },
	},
	cancels = {},
})

local kit: Types.Kit = {
	id = PREFIX,
	maxHealth = 95,
	basics = Basics.build({
		prefix = PREFIX,
		damageScale = 1,
		reachBonus = 0,
	}),
	abilities = { royalAssault, bulletStorm, crushingDrop, purpleCannon },
	ultimate = { finalJudgment, royalExplosion, destructionSphere, ultimateFlash },
}

return kit
