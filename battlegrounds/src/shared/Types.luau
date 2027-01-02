--!strict
-- Tipos que atravessam as fronteiras entre sistemas. Sem lógica aqui.

export type FighterState =
	"Free"
	| "Attacking"
	| "Blocking"
	| "Dashing"
	| "Stunned"
	| "Ragdolled"
	| "Recovering"
	| "Dead"

export type DashDirection = "Front" | "Back" | "Left" | "Right"

-- Como a vítima reage a um acerto.
--   Flinch    : stun curto, em pé
--   Launch    : stun no ar (extensor de combo)
--   Knockdown : ragdoll com empurrão (finalizador)
--   Slam      : ragdoll cravado no chão (finalizador aéreo)
export type Reaction = "Flinch" | "Launch" | "Knockdown" | "Slam"

export type ComboRole = "Starter" | "Extender" | "Finisher"

-- Categorias para as quais uma ação pode ser cancelada.
export type CancelInto = "Basic" | "Ability" | "Dash"

export type CancelRule = {
	at: number, -- segundos desde o início da ação
	requires: "Any" | "Hit", -- "Hit": só cancela se algum golpe conectou
}

export type HitSpec = {
	at: number, -- início da janela ativa
	active: number, -- duração da janela ativa
	size: Vector3, -- caixa orientada, em studs
	offset: Vector3, -- centro da caixa relativo ao atacante (-Z = frente)
	damage: number,
	stun: number, -- ignorado em Knockdown/Slam
	reaction: Reaction,
	push: number, -- velocidade horizontal, para longe do atacante
	lift: number, -- velocidade vertical (negativa em Slam)
	blockable: boolean,
	hitsRagdolled: boolean,
	round: boolean?, -- em volta: além da caixa, vale o círculo de diâmetro size.X
	upright: boolean?, -- o centro segue a mira, mas a caixa fica sempre em pé
}

export type MotionSpec = {
	at: number,
	duration: number,
	speed: number, -- studs/s para a frente do atacante
	lift: number, -- studs/s para cima; 0 deixa a gravidade agir
	stopAtTarget: boolean, -- para antes de atravessar o alvo
}

-- Marcadores sincronizados de VFX/áudio na mesma linha do tempo dos golpes.
export type CueSpec = {
	at: number,
	cue: string,
}

-- Teletransporte: o servidor escolhe o alvo e o ponto de chegada.
export type BlinkSpec = {
	at: number,
	range: number, -- studs
}

-- Postura de contra-ataque: um golpe recebido na janela não causa nada e
-- dispara "answer" contra quem bateu.
export type CounterSpec = {
	at: number,
	active: number,
	answer: AttackSpec,
}

export type AttackSpec = {
	id: string,
	category: "Basic" | "Ability",
	role: ComboRole,
	clip: string,
	duration: number,
	cooldown: number, -- 0 para M1 (usa chainCooldown)
	canTurn: boolean,
	hits: { HitSpec },
	motion: { MotionSpec },
	cues: { CueSpec },
	cancels: { [CancelInto]: CancelRule },
	blink: BlinkSpec?,
	counter: CounterSpec?,
}

export type BasicSet = {
	chain: { AttackSpec }, -- exatamente quatro
	air: { AttackSpec }, -- os três primeiros em voo; o quarto é o downslam
	uppercut: AttackSpec,
	downslam: AttackSpec,
}

export type Kit = {
	id: string,
	maxHealth: number,
	basics: BasicSet,
	abilities: { [number]: AttackSpec }, -- slots 1..4
	ultimate: { [number]: AttackSpec }, -- slots 1..4
}

export type Intent =
	{ kind: "Basic", jumpHeld: boolean, airborne: boolean }
	| { kind: "Ability", slot: number }
	| { kind: "Dash", direction: DashDirection }
	| { kind: "Block", held: boolean }
	| { kind: "Ultimate" }
	| { kind: "Flight", on: boolean }

export type HitResult = "Hit" | "Blocked"

export type Target = {
	id: number,
	facingAttacker: boolean, -- a vítima está de frente para o atacante?
}

-- O núcleo não conhece o Roblox: tudo que depende do mundo entra por aqui.
export type World = {
	findTargets: (attackerId: number, hit: HitSpec) -> { Target },
}

export type Snapshot = {
	state: FighterState,
	stateEnds: number,
	chainStep: number,
	chainExpires: number,
	basicReadyAt: number,
	meter: number,
	ultimateEnds: number,
	flying: boolean,
	cooldowns: { [string]: number },
}

export type CombatEvent =
	{ kind: "State", id: number, state: FighterState, ends: number }
	| { kind: "Action", id: number, attack: AttackSpec, startedAt: number }
	| { kind: "ActionEnd", id: number, attack: AttackSpec, interrupted: boolean }
	| { kind: "Dash", id: number, direction: DashDirection, startedAt: number }
	| { kind: "Motion", id: number, motion: MotionSpec }
	| { kind: "Blink", id: number, range: number, target: number? }
	| { kind: "Countered", id: number, attacker: number }
	| {
		kind: "Hit",
		attacker: number,
		victim: number,
		attack: AttackSpec,
		hitIndex: number,
		result: HitResult,
		reaction: Reaction,
		damage: number,
		push: number,
		lift: number,
	}
	| { kind: "Cooldown", id: number, key: string, readyAt: number }
	| { kind: "Meter", id: number, value: number }
	| { kind: "Ultimate", id: number, active: boolean, ends: number }
	| { kind: "Flight", id: number, active: boolean }
	| { kind: "Death", id: number, killer: number? }

return nil
