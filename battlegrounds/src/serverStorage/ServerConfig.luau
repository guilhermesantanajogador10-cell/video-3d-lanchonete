--!strict
-- Limites de validação. Fica em ServerStorage para não ser replicado ao cliente.

return table.freeze({
	Intent = { ratePerSecond = 25, burst = 40 },
	Dev = { ratePerSecond = 5, burst = 5 },

	Movement = {
		SampleInterval = 0.2,
		SpeedTolerance = 1.35, -- folga sobre a velocidade permitida
		BaseSlack = 2.5, -- studs de folga por amostra
		BankSeconds = 0.6, -- quanto de deslocamento não usado pode acumular
		MaxRiseSpeed = 62, -- pulo legítimo sai a 50 studs/s
		ViolationLimit = 3, -- amostras ruins antes de puxar de volta
		ViolationDecay = 0.34, -- por amostra boa
	},
})
