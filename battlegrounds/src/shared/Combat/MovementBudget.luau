--!strict
-- Orçamento de deslocamento. O cliente simula o próprio personagem, então o
-- servidor não impede a trapaça: ele mede e puxa de volta quem se excede.
-- Dashes e investidas concedem orçamento extra no momento em que são aprovados.
--
-- São três verificações:
--   isGross  a cada quadro: um salto grande é desfeito antes de render um golpe;
--   sample   por amostra: excesso leve só é punido se repetir (lag acontece);
--   altura e tempo no ar contados desde o último apoio, contra voo e flutuação.

export type Limits = {
	SampleInterval: number,
	SpeedTolerance: number,
	BaseSlack: number,
	SlackRefill: number,
	GrossExcess: number,
	BankSeconds: number,
	MaxRiseSpeed: number,
	MaxAirHeight: number,
	MaxHoverTime: number,
	HoverFallSpeed: number,
	ViolationLimit: number,
	ViolationDecay: number,
}

export type Budget = {
	bank: number, -- studs horizontais acumulados
	slack: number, -- folga de reserva; é gasta e volta devagar
	riseBank: number, -- altura extra concedida
	height: number, -- altura ganha desde o último apoio
	hover: number, -- segundos no ar sem cair
	violations: number,
}

local MovementBudget = {}

function MovementBudget.new(): Budget
	return { bank = 0, slack = 0, riseBank = 0, height = 0, hover = 0, violations = 0 }
end

function MovementBudget.reset(budget: Budget)
	budget.bank = 0
	budget.slack = 0
	budget.riseBank = 0
	budget.height = 0
	budget.hover = 0
	budget.violations = 0
end

function MovementBudget.grant(budget: Budget, horizontal: number, rise: number)
	budget.bank += horizontal
	budget.riseBank += rise
end

-- Salto que nenhum lag explica. dt é o tempo desde a última amostra.
function MovementBudget.isGross(
	budget: Budget,
	limits: Limits,
	dt: number,
	maxSpeed: number,
	horizontal: number,
	rise: number
): boolean
	-- NaN nunca é um deslocamento legítimo e passaria por qualquer comparação.
	if horizontal ~= horizontal or rise ~= rise then
		return true
	end
	local margin = limits.BaseSlack + limits.GrossExcess
	return horizontal > budget.bank + maxSpeed * limits.SpeedTolerance * dt + margin
		or rise > budget.riseBank + limits.MaxRiseSpeed * dt + margin
end

-- Devolve true quando o jogador precisa ser puxado de volta.
function MovementBudget.sample(
	budget: Budget,
	limits: Limits,
	dt: number,
	maxSpeed: number,
	horizontal: number,
	rise: number,
	grounded: boolean
): boolean
	if horizontal ~= horizontal or rise ~= rise then
		budget.violations = limits.ViolationLimit
		return true
	end

	if grounded then
		budget.height = 0
		budget.hover = 0
	else
		budget.height += rise
		if rise > -limits.HoverFallSpeed * dt then
			budget.hover += dt
		else
			budget.hover = math.max(0, budget.hover - dt)
		end
	end

	budget.slack = math.min(limits.BaseSlack, budget.slack + limits.SlackRefill * dt)
	local allowance = maxSpeed * limits.SpeedTolerance * dt
	local excess = math.max(0, horizontal - budget.bank - allowance)
	local bad = excess > budget.slack
		or rise > budget.riseBank + limits.MaxRiseSpeed * dt + limits.BaseSlack
		or budget.height > budget.riseBank + limits.MaxAirHeight
		or budget.hover > limits.MaxHoverTime

	if bad then
		budget.violations += 1
		budget.bank = 0
	else
		budget.violations = math.max(0, budget.violations - limits.ViolationDecay)
		budget.slack -= excess
		local bankCap = maxSpeed * limits.SpeedTolerance * limits.BankSeconds
		local bank = math.max(0, budget.bank + allowance - horizontal)
		if bank > bankCap then
			-- Crédito de dash sobrevive alguns instantes (latência) e some.
			bank = bankCap + math.max(0, bank - allowance - bankCap) * 0.7
		end
		budget.bank = bank
	end
	if grounded then
		budget.riseBank *= 0.5
	end
	return budget.violations >= limits.ViolationLimit
end

return MovementBudget
