--!strict
-- Orçamento de deslocamento. O cliente simula o próprio personagem, então o
-- servidor não impede a trapaça: ele mede e puxa de volta quem acumula excesso.
-- Dashes e investidas concedem orçamento extra no momento em que são aprovados.

export type Limits = {
	SampleInterval: number,
	SpeedTolerance: number,
	BaseSlack: number,
	BankSeconds: number,
	MaxRiseSpeed: number,
	ViolationLimit: number,
	ViolationDecay: number,
}

export type Budget = {
	bank: number, -- studs horizontais acumulados
	riseBank: number, -- studs verticais concedidos
	violations: number,
}

local MovementBudget = {}

function MovementBudget.new(): Budget
	return { bank = 0, riseBank = 0, violations = 0 }
end

function MovementBudget.reset(budget: Budget)
	budget.bank = 0
	budget.riseBank = 0
	budget.violations = 0
end

function MovementBudget.grant(budget: Budget, horizontal: number, rise: number)
	budget.bank += horizontal
	budget.riseBank += rise
end

-- Devolve true quando o jogador precisa ser puxado de volta.
function MovementBudget.sample(
	budget: Budget,
	limits: Limits,
	dt: number,
	maxSpeed: number,
	horizontal: number,
	rise: number
): boolean
	-- NaN nunca é um deslocamento legítimo e passaria por qualquer comparação.
	if horizontal ~= horizontal or rise ~= rise then
		budget.violations = limits.ViolationLimit
		return true
	end

	local allowance = maxSpeed * limits.SpeedTolerance * dt
	local available = budget.bank + allowance + limits.BaseSlack
	local riseAvailable = budget.riseBank + limits.MaxRiseSpeed * dt + limits.BaseSlack
	local bad = horizontal > available or rise > riseAvailable

	if bad then
		budget.violations += 1
		budget.bank = 0
		budget.riseBank = 0
	else
		budget.violations = math.max(0, budget.violations - limits.ViolationDecay)
		local bankCap = maxSpeed * limits.SpeedTolerance * limits.BankSeconds
		local bank = math.max(0, budget.bank + allowance - horizontal)
		if bank > bankCap then
			-- Crédito de dash sobrevive alguns instantes (latência) e some.
			bank = bankCap + math.max(0, bank - allowance - bankCap) * 0.7
		end
		budget.bank = bank
		-- Só consome o crédito vertical com o que passou do pulo normal.
		budget.riseBank = math.max(0, budget.riseBank - math.max(0, rise - limits.MaxRiseSpeed * dt))
	end
	return budget.violations >= limits.ViolationLimit
end

return MovementBudget
