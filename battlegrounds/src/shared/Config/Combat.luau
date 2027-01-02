--!strict
-- Todos os números de balanceamento do combate. Unidades: segundos, studs, % de vida.
-- O cliente consegue ler este arquivo; quem decide é sempre o servidor.

type DashSpec = {
	speed: number,
	exitSpeed: number,
	duration: number,
	cooldown: number,
	cooldownKey: string,
}

local Combat = {
	-- M1
	ChainWindow = 0.55, -- tempo após um M1 para continuar a sequência
	ChainCooldown = 0.95, -- pausa depois do 4º golpe
	InputBuffer = 0.22, -- entrada antecipada aceita e guardada

	-- Dash (velocidade inicial cai linearmente até ExitSpeed)
	Dash = {
		Front = { speed = 82, exitSpeed = 26, duration = 0.30, cooldown = 3.0, cooldownKey = "DashFront" },
		Back = { speed = 66, exitSpeed = 18, duration = 0.28, cooldown = 3.0, cooldownKey = "DashFront" },
		Left = { speed = 70, exitSpeed = 18, duration = 0.24, cooldown = 1.8, cooldownKey = "DashSide" },
		Right = { speed = 70, exitSpeed = 18, duration = 0.24, cooldown = 1.8, cooldownKey = "DashSide" },
	} :: { [string]: DashSpec },

	-- Bloqueio
	BlockStartup = 0.07, -- tempo até a guarda valer
	BlockFacingDot = 0, -- 0 = protege os 180° da frente

	-- Ragdoll e recuperação
	KnockdownTime = 1.35,
	RecoverTime = 0.40, -- animação de levantar
	RecoverInvulnerability = 0.45, -- continua após levantar; atacar encerra

	-- Proteção contra combos infinitos (ver ComboGuard)
	Combo = {
		MaxDuration = 7.0, -- nenhum combo prende a vítima além disso
		MaxHits = 22,
		MaxLaunches = 1, -- segundo lançamento do mesmo combo derruba
		FreeHits = 4, -- acertos antes do decaimento
		StunDecay = 0.93, -- multiplicador por acerto extra
		MinStunScale = 0.45,
		DamageDecay = 0.06, -- redução por acerto extra
		MinDamageScale = 0.40,
		ResetGrace = 0.60, -- tempo livre para o combo ser considerado encerrado
		MinUsefulStun = 0.08,
	},

	-- Barra de Ultimate (0 a 100)
	Meter = {
		Max = 100,
		PerDamageDealt = 1.15,
		PerDamageTaken = 0.60,
		PerBlockedHit = 0.8,
		UltimateDuration = 30,
	},

	-- Compensação de latência
	MaxBackdate = 0.08, -- quanto o início de um golpe pode ser adiantado
	MaxRewind = 0.20, -- quanto o servidor volta no tempo para validar um acerto
	InterpolationDelay = 0.05,

	-- Movimento por estado
	WalkSpeed = 20,
	JumpPower = 50,
	-- Pulo travado. Com zero, o botão de pulo do celular some e solta o toque,
	-- e o uppercut (pulo segurado) ficaria impossível no Android.
	LockedJumpPower = 0.01,
	StateSpeed = {
		Free = 1,
		Attacking = 0.35,
		Blocking = 0.35,
		Dashing = 0,
		Stunned = 0,
		Ragdolled = 0,
		Recovering = 0,
		Dead = 0,
	} :: { [string]: number },

	LungeStopDistance = 3.6, -- a investida para a esta distância de quem está à frente

	-- Voo. Os estados freiam como no chão (StateSpeed).
	Flight = {
		Speed = 44,
		TakeoffSpeed = 30, -- impulso para cima ao decolar
		TakeoffTime = 0.22,
		LiftTimeout = 1, -- sem sair do chão neste tempo (teto baixo), desliga
		LandTime = 0.12, -- contato com o chão que conta como pouso; menos é raspão
		Ceiling = 180, -- altura máxima, em coordenada Y do mapa
		MaxPitch = 60, -- graus: inclinação máxima de um golpe
	},

	RespawnTime = 3,
}

return table.freeze(Combat)
