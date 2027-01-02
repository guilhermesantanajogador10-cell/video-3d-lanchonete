--!strict
-- Guerreiro Instintivo — configuração individual (nomes em Roster).
--
-- Como o kit se conecta:
--   M1 x3 -> Impact Rush            pressão no chão
--   qualquer extensor -> Rising Strike     leva a luta para o ar
--   Rising Strike -> Phantom Step   persegue quem foi lançado
--   Phantom Step -> M1 ou Blue Burst       continua ou finaliza
-- Blue Burst e M1_4 encerram o combo. Só há um lançamento por combo: quem usa o
-- uppercut abre mão do Rising Strike como lançador.

local Types = require(script.Parent.Parent.Types)
local Basics = require(script.Parent.Basics)
local AttackBuilder = require(script.Parent.Parent.Combat.AttackBuilder)

local hit = AttackBuilder.hit
local PREFIX = "InstinctiveWarrior"

-- Golpes rápidos em sequência, com o mesmo alcance e empurrão curto.
local function flurry(times: { number }, damage: number, stun: number): { Types.HitSpec }
	local hits = {}
	for _, at in times do
		table.insert(hits, hit({
			at = at,
			size = Vector3.new(5.5, 6, 6.5),
			offset = Vector3.new(0, 0, -3.25),
			damage = damage,
			stun = stun,
			push = 9,
		}))
	end
	return hits
end

-- Raio contínuo: pulsos curtos ao longo do feixe e um estouro no fim.
local function wave(
	from: number,
	interval: number,
	pulses: number,
	size: Vector3,
	damage: number
): { Types.HitSpec }
	local hits = {}
	for pulse = 0, pulses - 1 do
		table.insert(hits, hit({
			at = from + pulse * interval,
			size = size,
			offset = Vector3.new(0, 0, -(size.Z / 2 + 1)),
			damage = damage,
			stun = 0.45,
			push = 5,
		}))
	end
	return hits
end

-------------------------------------------------------------------------------
-- Habilidades normais
-------------------------------------------------------------------------------

local impactHits = flurry({ 0.16, 0.29, 0.42, 0.55 }, 2, 0.45)
table.insert(impactHits, hit({
	at = 0.74,
	size = Vector3.new(6, 6, 7),
	offset = Vector3.new(0, 0, -3.5),
	damage = 4,
	stun = 1.0,
	push = 13,
}))

local impactRush = AttackBuilder.attack({
	id = `{PREFIX}.ImpactRush`,
	category = "Ability",
	role = "Extender",
	clip = "ImpactRush",
	duration = 1.05,
	cooldown = 9,
	canTurn = true,
	hits = impactHits,
	motion = {
		{ at = 0.04, duration = 0.12, speed = 78, lift = 0, stopAtTarget = true },
		{ at = 0.26, duration = 0.10, speed = 24, lift = 0, stopAtTarget = true },
		{ at = 0.39, duration = 0.10, speed = 24, lift = 0, stopAtTarget = true },
		{ at = 0.52, duration = 0.10, speed = 24, lift = 0, stopAtTarget = true },
		{ at = 0.66, duration = 0.12, speed = 34, lift = 0, stopAtTarget = true },
	},
	cues = {
		{ at = 0.02, cue = "Burst" },
		{ at = 0.13, cue = "Swing" },
		{ at = 0.26, cue = "Swing" },
		{ at = 0.39, cue = "Swing" },
		{ at = 0.52, cue = "Swing" },
		{ at = 0.70, cue = "HeavySwing" },
	},
	cancels = {
		Basic = { at = 0.90, requires = "Hit" },
		Ability = { at = 0.82, requires = "Hit" },
		Dash = { at = 0.84, requires = "Hit" },
	},
})

local risingStrike = AttackBuilder.attack({
	id = `{PREFIX}.RisingStrike`,
	category = "Ability",
	role = "Extender",
	clip = "RisingStrike",
	duration = 0.70,
	cooldown = 10,
	canTurn = true,
	hits = {
		hit({
			at = 0.21,
			active = 0.10,
			size = Vector3.new(5.5, 8.5, 6),
			offset = Vector3.new(0, 1, -3),
			damage = 9,
			stun = 1.15,
			reaction = "Launch",
			push = 6,
			lift = 70,
		}),
	},
	motion = { { at = 0.09, duration = 0.12, speed = 40, lift = 0, stopAtTarget = true } },
	cues = {
		{ at = 0.04, cue = "Gather" },
		{ at = 0.17, cue = "HeavySwing" },
		{ at = 0.21, cue = "Rise" },
	},
	cancels = {
		Ability = { at = 0.33, requires = "Hit" },
		Dash = { at = 0.36, requires = "Hit" },
	},
})

local phantomStep = AttackBuilder.attack({
	id = `{PREFIX}.PhantomStep`,
	category = "Ability",
	role = "Extender",
	clip = "PhantomStep",
	duration = 0.66,
	cooldown = 11,
	canTurn = false,
	blink = { at = 0.14, range = 26 },
	hits = {
		hit({
			at = 0.29,
			active = 0.10,
			size = Vector3.new(6, 9, 7),
			offset = Vector3.new(0, -0.5, -3),
			damage = 8,
			stun = 1.0,
			push = 8,
		}),
	},
	motion = {},
	cues = {
		{ at = 0.10, cue = "Vanish" },
		{ at = 0.25, cue = "HeavySwing" },
	},
	cancels = {
		Basic = { at = 0.44, requires = "Hit" },
		Ability = { at = 0.42, requires = "Hit" },
		Dash = { at = 0.46, requires = "Hit" },
	},
})

-- Mais alto que o desenho: numa ladeira, o alvo fica acima ou abaixo da linha do raio.
local burstHits = wave(0.45, 0.10, 4, Vector3.new(5, 12, 44), 2.5)
table.insert(burstHits, hit({
	at = 0.87,
	active = 0.08,
	size = Vector3.new(6, 12, 44),
	offset = Vector3.new(0, 0, -23),
	damage = 6,
	reaction = "Knockdown",
	push = 74,
	lift = 22,
}))

local blueBurst = AttackBuilder.attack({
	id = `{PREFIX}.BlueBurst`,
	category = "Ability",
	role = "Finisher",
	clip = "BlueBurst",
	duration = 1.20,
	cooldown = 14,
	canTurn = true,
	hits = burstHits,
	motion = {},
	cues = {
		{ at = 0.02, cue = "Charge" },
		{ at = 0.45, cue = "Beam" },
		{ at = 0.87, cue = "BeamBurst" },
	},
	cancels = {},
})

-------------------------------------------------------------------------------
-- Ultimate: Instinto Divino
-------------------------------------------------------------------------------

local dragonImpact = AttackBuilder.attack({
	id = `{PREFIX}.DragonImpact`,
	category = "Ability",
	role = "Finisher",
	clip = "DragonImpact",
	duration = 1.15,
	cooldown = 12,
	canTurn = false,
	hits = {
		hit({
			at = 0.32,
			active = 0.32,
			size = Vector3.new(6.5, 7, 9),
			offset = Vector3.new(0, 0, -4),
			damage = 8,
			stun = 1.0, -- no fim de um combo longo ainda segura até o gancho
			push = 6,
		}),
		hit({
			at = 0.74,
			active = 0.08,
			size = Vector3.new(8, 9, 11),
			offset = Vector3.new(0, 0.5, -5),
			damage = 15,
			reaction = "Knockdown",
			push = 86,
			lift = 44,
		}),
	},
	motion = { { at = 0.30, duration = 0.34, speed = 98, lift = 0, stopAtTarget = true } },
	cues = {
		{ at = 0.02, cue = "Charge" },
		{ at = 0.30, cue = "Dragon" },
		{ at = 0.70, cue = "HeavySwing" },
	},
	cancels = {},
})

-- Resposta do Divine Counter: aparece às costas de quem atacou.
local divineAnswer = AttackBuilder.attack({
	id = `{PREFIX}.DivineCounterStrike`,
	category = "Ability",
	role = "Extender",
	clip = "DivineCounterStrike",
	duration = 0.60,
	cooldown = 0,
	canTurn = false,
	blink = { at = 0.05, range = 80 }, -- além do alcance do maior raio
	hits = {
		hit({
			at = 0.16,
			active = 0.10,
			size = Vector3.new(7, 9, 7.5),
			offset = Vector3.new(0, 0, -3),
			damage = 14,
			stun = 1.15,
			push = 10,
		}),
	},
	motion = {},
	cues = {
		{ at = 0.01, cue = "Vanish" },
		{ at = 0.12, cue = "HeavySwing" },
	},
	cancels = {
		Basic = { at = 0.36, requires = "Hit" },
		Ability = { at = 0.34, requires = "Hit" },
		Dash = { at = 0.36, requires = "Hit" },
	},
})

local divineCounter = AttackBuilder.attack({
	id = `{PREFIX}.DivineCounter`,
	category = "Ability",
	role = "Starter",
	clip = "DivineCounter",
	duration = 1.10,
	cooldown = 10,
	canTurn = true,
	counter = { at = 0.08, active = 0.62, answer = divineAnswer },
	hits = {},
	motion = {},
	cues = { { at = 0.06, cue = "Stance" } },
	cancels = {},
})

local limitlessHits = flurry({ 0.18, 0.30, 0.42, 0.54, 0.66, 0.78, 0.90, 1.02 }, 1.8, 0.5)
table.insert(limitlessHits, hit({
	at = 1.26,
	active = 0.10,
	size = Vector3.new(6.5, 8.5, 7.5),
	offset = Vector3.new(0, 1, -3.5),
	damage = 7,
	stun = 2.0, -- cobre a queda e a carga do Supreme Wave
	reaction = "Launch",
	push = 8,
	lift = 66,
}))

local limitlessMotion: { Types.MotionSpec } = {
	{ at = 0.04, duration = 0.13, speed = 92, lift = 0, stopAtTarget = true },
}
local limitlessCues: { Types.CueSpec } = { { at = 0.02, cue = "Burst" } }
for index = 1, 8 do
	local at = limitlessHits[index].at
	table.insert(limitlessCues, { at = at - 0.03, cue = "Swing" })
	if index > 1 then
		table.insert(limitlessMotion, { at = at - 0.03, duration = 0.08, speed = 26, lift = 0, stopAtTarget = true })
	end
end
table.insert(limitlessMotion, { at = 1.14, duration = 0.12, speed = 36, lift = 0, stopAtTarget = true })
table.insert(limitlessCues, { at = 1.10, cue = "Gather" })
table.insert(limitlessCues, { at = 1.22, cue = "HeavySwing" })
table.insert(limitlessCues, { at = 1.26, cue = "Rise" })

local limitlessRush = AttackBuilder.attack({
	id = `{PREFIX}.LimitlessRush`,
	category = "Ability",
	role = "Extender",
	clip = "LimitlessRush",
	duration = 1.70,
	cooldown = 14,
	canTurn = true,
	hits = limitlessHits,
	motion = limitlessMotion,
	cues = limitlessCues,
	cancels = {
		-- Espera a vítima descer: antes disso o Dragon Impact passa por baixo dela.
		Ability = { at = 1.62, requires = "Hit" },
		Dash = { at = 1.40, requires = "Hit" },
	},
})

local supremeHits = wave(0.70, 0.11, 8, Vector3.new(10, 11, 72), 2.2)
table.insert(supremeHits, hit({
	at = 1.62,
	active = 0.10,
	size = Vector3.new(13, 14, 74),
	offset = Vector3.new(0, 0, -38),
	damage = 14,
	reaction = "Knockdown",
	push = 96,
	lift = 36,
}))

local supremeWave = AttackBuilder.attack({
	id = `{PREFIX}.SupremeWave`,
	category = "Ability",
	role = "Finisher",
	clip = "SupremeWave",
	duration = 2.05,
	cooldown = 20,
	canTurn = true,
	hits = supremeHits,
	motion = {},
	cues = {
		{ at = 0.02, cue = "GreatCharge" },
		{ at = 0.70, cue = "GreatBeam" },
		{ at = 1.62, cue = "GreatBeamBurst" },
	},
	cancels = {},
})

local kit: Types.Kit = {
	id = PREFIX,
	maxHealth = 100,
	basics = Basics.build({
		prefix = PREFIX,
		damageScale = 1,
		reachBonus = 0,
	}),
	abilities = { impactRush, risingStrike, phantomStep, blueBurst },
	ultimate = { dragonImpact, divineCounter, limitlessRush, supremeWave },
}

return kit
