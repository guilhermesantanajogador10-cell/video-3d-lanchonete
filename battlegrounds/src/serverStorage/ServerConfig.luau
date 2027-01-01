--!strict
-- Limites de validação. Fica em ServerStorage para não ser replicado ao cliente.

return table.freeze({
	Intent = { ratePerSecond = 25, burst = 40 },
	Dev = { ratePerSecond = 5, burst = 5 },
	Settings = { ratePerSecond = 2, burst = 5 },

	Movement = {
		SampleInterval = 0.2,
		SpeedTolerance = 1.25, -- folga sobre a velocidade permitida
		BaseSlack = 4, -- studs de reserva para variação de rede
		SlackRefill = 1.5, -- studs de reserva recuperados por segundo
		GrossExcess = 8, -- acima da folga, desfaz na hora
		BankSeconds = 0.4, -- quanto de deslocamento não usado pode acumular
		StateGrace = 0.35, -- tempo para o corpo perder a velocidade anterior
		SpawnGrace = 0.5,
		MaxRiseSpeed = 62, -- pulo legítimo sai a 50 studs/s
		MaxAirHeight = 11, -- o pulo sobe 6,4 studs
		MaxHoverTime = 0.9, -- segundos no ar sem cair
		HoverFallSpeed = 6, -- studs/s; abaixo disso não é queda
		ViolationLimit = 3, -- amostras ruins antes de puxar de volta
		ViolationDecay = 0.2, -- por amostra boa
	},
})
