--!strict
-- Poses da Fúria Incontrolável. Mesmas regras de Clips.luau: o quadro de impacto
-- coincide com hit.at em Characters/UntamedFury. Base larga, tronco curvado e balanços
-- que usam o corpo inteiro.

type AddClip = (name: string, length: number, loop: boolean, inputs: { { any } }) -> ()

-- Marteladas do Primal Rampage. Cada uma termina onde a outra começa.
local RIGHT_HAMMER = {
	Root = { -30, 58, -8 }, Position = { 0, -0.55, -0.6 }, Neck = { 2, 0, 0 }, RightArm = { 78, 0, -18 }, LeftArm = { -40, 0, -34 },
	RightLeg = { -50, 0, 14 }, LeftLeg = { 30, 0, -14 },
}
local LEFT_HAMMER = {
	Root = { -30, -58, 8 }, Position = { 0, -0.55, -0.6 }, Neck = { 2, 0, 0 }, RightArm = { -40, 0, 34 }, LeftArm = { 78, 0, 18 },
	RightLeg = { -40, 0, 14 }, LeftLeg = { 48, 0, -14 },
}

return function(add: AddClip)
	-- Savage Grip: agarra com a direita, aperta duas vezes e arremessa para cima.
	add("SavageGrip", 1.20, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.10, "Out", {
			Root = { -30, -48, 0 }, Position = { 0, -0.6, 0.1 }, Neck = { 6, 0, 0 }, RightArm = { 30, 0, 52 }, LeftArm = { 40, 0, -44 },
			RightLeg = { -50, 0, 12 }, LeftLeg = { 46, 0, -12 },
		} },
		{ 0.20, "Snap", {
			Root = { -22, 40, 0 }, Position = { 0, -0.5, -0.6 }, Neck = { 2, 0, 0 }, RightArm = { 94, 0, -6 }, LeftArm = { 20, 0, -40 },
			RightLeg = { -44, 0, 14 }, LeftLeg = { 40, 0, -14 },
		} },
		{ 0.34, "Out", { Root = { 4, 30, 0 }, Position = { 0, -0.3, -0.2 }, RightArm = { 112, 0, -4 }, LeftArm = { 60, 0, -50 } } },
		{ 0.44, "Snap", { Root = { -12, 46, 0 }, Position = { 0, -0.4, -0.4 }, RightArm = { 106, 0, -10 }, LeftArm = { 92, 0, 20 } } },
		{ 0.54, "Out", { Root = { 6, 26, 0 }, Position = { 0, -0.3, -0.1 }, RightArm = { 114, 0, -4 }, LeftArm = { 50, 0, -54 } } },
		{ 0.62, "Snap", { Root = { -12, 48, 0 }, Position = { 0, -0.4, -0.4 }, RightArm = { 106, 0, -10 }, LeftArm = { 94, 0, 22 } } },
		{ 0.74, "Out", {
			Root = { -40, -30, 0 }, Position = { 0, -1.0, 0 }, Neck = { 16, 0, 0 }, RightArm = { 24, 0, 10 }, LeftArm = { 24, 0, -24 },
			RightLeg = { -64, 0, 14 }, LeftLeg = { 58, 0, -14 },
		} },
		{ 0.84, "Snap", {
			Root = { 26, 30, 0 }, Position = { 0, 0.35, -0.3 }, Neck = { 30, 0, 0 }, RightArm = { 172, 0, 10 }, LeftArm = { 40, 0, -66 },
			RightLeg = { -22, 0, 12 }, LeftLeg = { 14, 0, -12 },
		} },
		{ 0.98, "Linear", { Root = { 28, 34, 0 }, RightArm = { 180, 0, 12 } } },
		{ 1.20, "InOut", "GUARD" },
	})

	-- Wild Rush: ombro à frente até bater; depois o braço de trás passa por cima.
	add("WildRush", 1.15, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.10, "Out", {
			Root = { -38, 30, 0 }, Position = { 0, -0.9, 0.2 }, Neck = { 12, 0, 0 }, RightArm = { -30, 0, 26 }, LeftArm = { 60, 0, 30 },
			RightLeg = { -62, 0, 10 }, LeftLeg = { 46, 0, -10 },
		} },
		{ 0.18, "Snap", {
			Root = { -48, -66, 0 }, Position = { 0, -0.6, -0.6 }, Neck = { 16, 0, 0 }, RightArm = { -44, 0, 30 }, LeftArm = { 40, 0, 52 },
			RightLeg = { -66, 0, 6 }, LeftLeg = { 50, 0, -6 },
		} },
		{ 0.36, "Linear", { RightLeg = { 24, 0, 6 }, LeftLeg = { -60, 0, -6 } } },
		{ 0.54, "Linear", { Root = { -42, -70, 0 }, RightLeg = { -56, 0, 6 }, LeftLeg = { 46, 0, -6 } } },
		{ 0.64, "Out", { Root = { 6, -84, 0 }, Position = { 0, -0.2, 0 }, RightArm = { 176, 0, 24 }, LeftArm = { 30, 0, -30 } } },
		{ 0.72, "Snap", RIGHT_HAMMER },
		{ 0.88, "Linear", { Root = { -32, 62, -8 }, RightArm = { 58, 0, -26 } } },
		{ 1.15, "InOut", "GUARD" },
	})

	-- Ground Breaker: os dois punhos sobem, seguram e caem no chão.
	add("GroundBreaker", 1.15, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.18, "Out", {
			Root = { 14, 0, 0 }, Position = { 0, 0, 0.1 }, Neck = { 10, 0, 0 }, RightArm = { 182, 0, 12 }, LeftArm = { 182, 0, -12 },
			RightLeg = { -22, 0, 18 }, LeftLeg = { 20, 0, -18 },
		} },
		{ 0.38, "InOut", { Root = { 26, 0, 0 }, Position = { 0, 0.1, 0.25 }, RightArm = { 204, 0, 8 }, LeftArm = { 204, 0, -8 } } },
		{ 0.46, "Snap", {
			Root = { -74, 0, 0 }, Position = { 0, -1.0, -0.5 }, Neck = { 24, 0, 0 }, RightArm = { 38, 0, -4 }, LeftArm = { 38, 0, 4 },
			RightLeg = { -70, 0, 20 }, LeftLeg = { 30, 0, -20 },
		} },
		{ 0.74, "Linear", { Root = { -76, 0, 0 }, Position = { 0, -1.05, -0.5 } } },
		{ 1.15, "InOut", "GUARD" },
	})

	-- Emerald Burst: encolhe em volta da energia e descarrega pelo peito aberto.
	add("EmeraldBurst", 1.25, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.16, "Out", {
			Root = { -38, 0, 0 }, Position = { 0, -0.7, 0.1 }, Neck = { -6, 0, 0 }, RightArm = { 52, 0, -28 }, LeftArm = { 52, 0, 28 },
			RightLeg = { -40, 0, 16 }, LeftLeg = { 40, 0, -16 },
		} },
		{ 0.32, "InOut", { Root = { -46, 0, 0 }, Position = { 0, -0.85, 0.3 } } },
		{ 0.40, "Snap", {
			Root = { 12, 0, 0 }, Position = { 0, -0.45, -0.35 }, Neck = { 10, 0, 0 }, RightArm = { 70, 0, 46 }, LeftArm = { 70, 0, -46 },
			RightLeg = { -46, 0, 18 }, LeftLeg = { 38, 0, -18 },
		} },
		{ 0.68, "Linear", { Root = { 16, 0, 0 }, Position = { 0, -0.45, 0 } } },
		{ 0.76, "Snap", { Root = { 2, 0, 0 }, Position = { 0, -0.5, -0.7 }, RightArm = { 84, 0, 30 }, LeftArm = { 84, 0, -30 } } },
		{ 0.94, "Linear", { Root = { 4, 0, 0 } } },
		{ 1.25, "InOut", "GUARD" },
	})

	-- Primal Rampage: seis marteladas andando e uma cabeçada que trava a vítima.
	add("PrimalRampage", 1.80, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.10, "Out", {
			Root = { -40, -50, 0 }, Position = { 0, -0.8, 0 }, Neck = { 10, 0, 0 }, RightArm = { 150, 0, 40 }, LeftArm = { 20, 0, -40 },
			RightLeg = { -60, 0, 12 }, LeftLeg = { 52, 0, -12 },
		} },
		{ 0.20, "Snap", RIGHT_HAMMER },
		{ 0.38, "Snap", LEFT_HAMMER },
		{ 0.56, "Snap", RIGHT_HAMMER },
		{ 0.74, "Snap", LEFT_HAMMER },
		{ 0.92, "Snap", RIGHT_HAMMER },
		{ 1.10, "Snap", LEFT_HAMMER },
		{ 1.26, "Out", {
			Root = { 30, 0, 0 }, Position = { 0, -0.2, 0.4 }, Neck = { 30, 0, 0 }, RightArm = { 80, 0, 44 }, LeftArm = { 80, 0, -44 },
			RightLeg = { -34, 0, 16 }, LeftLeg = { 30, 0, -16 },
		} },
		{ 1.36, "Snap", {
			Root = { -52, 0, 0 }, Position = { 0, -0.4, -0.9 }, Neck = { -18, 0, 0 }, RightArm = { 50, 0, 20 }, LeftArm = { 50, 0, -20 },
			RightLeg = { -60, 0, 12 }, LeftLeg = { 44, 0, -12 },
		} },
		{ 1.52, "Linear", { Root = { -50, 0, 0 } } },
		{ 1.80, "InOut", "GUARD" },
	})

	-- Giant Crusher: salta, abre o corpo no alto e desce com os dois punhos.
	add("GiantCrusher", 1.25, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.14, "Out", {
			Root = { -46, 0, 0 }, Position = { 0, -1.1, 0 }, Neck = { 20, 0, 0 }, RightArm = { -46, 0, 24 }, LeftArm = { -46, 0, -24 },
			RightLeg = { -66, 0, 12 }, LeftLeg = { 64, 0, -12 },
		} },
		{ 0.36, "Out", {
			Root = { 34, 0, 0 }, Position = { 0, 0.3, 0 }, Neck = { -14, 0, 0 }, RightArm = { 206, 0, 14 }, LeftArm = { 206, 0, -14 },
			RightLeg = { -40, 0, 14 }, LeftLeg = { -40, 0, -14 },
		} },
		{ 0.56, "Snap", {
			Root = { -64, 0, 0 }, Position = { 0, -0.5, -0.5 }, Neck = { 14, 0, 0 }, RightArm = { 46, 0, -6 }, LeftArm = { 46, 0, 6 },
			RightLeg = { -46, 0, 18 }, LeftLeg = { 40, 0, -18 },
		} },
		{ 0.86, "Out", { Root = { -74, 0, 0 }, Position = { 0, -1.05, -0.5 }, RightLeg = { -72, 0, 18 }, LeftLeg = { 34, 0, -18 } } },
		{ 1.25, "InOut", "GUARD" },
	})

	-- Omega Roar: puxa o ar com o tronco todo e solta com a cabeça para trás.
	add("OmegaRoar", 1.15, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.24, "Out", {
			Root = { -40, 0, 0 }, Position = { 0, -0.7, 0.1 }, Neck = { -24, 0, 0 }, RightArm = { 60, 0, -30 }, LeftArm = { 60, 0, 30 },
			RightLeg = { -42, 0, 16 }, LeftLeg = { 42, 0, -16 },
		} },
		{ 0.38, "Snap", {
			Root = { 22, 0, 0 }, Position = { 0, -0.35, -0.2 }, Neck = { 44, 0, 0 }, RightArm = { -18, 0, 62 }, LeftArm = { -18, 0, -62 },
			RightLeg = { -34, 0, 20 }, LeftLeg = { 30, 0, -20 },
		} },
		{ 0.58, "Snap", { Root = { 28, 0, 0 }, Position = { 0, -0.4, -0.3 }, Neck = { 52, 0, 0 }, RightArm = { -24, 0, 74 }, LeftArm = { -24, 0, -74 } } },
		{ 0.82, "Linear", { Root = { 26, 0, 0 } } },
		{ 1.15, "InOut", "GUARD" },
	})

	-- Emerald Catastrophe: crava os punhos, treme com a energia e explode de pé.
	add("EmeraldCatastrophe", 2.30, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.30, "Out", {
			Root = { 20, 0, 0 }, Position = { 0, 0, 0.1 }, Neck = { 16, 0, 0 }, RightArm = { 190, 0, 30 }, LeftArm = { 190, 0, -30 },
			RightLeg = { -24, 0, 18 }, LeftLeg = { 22, 0, -18 },
		} },
		{ 0.68, "InOut", { Root = { 28, 0, 0 }, Position = { 0, 0.1, 0.2 }, RightArm = { 204, 0, 24 }, LeftArm = { 204, 0, -24 } } },
		{ 0.80, "Snap", {
			Root = { -70, 0, 0 }, Position = { 0, -1.0, -0.4 }, Neck = { 20, 0, 0 }, RightArm = { 40, 0, 12 }, LeftArm = { 40, 0, -12 },
			RightLeg = { -70, 0, 22 }, LeftLeg = { 40, 0, -22 },
		} },
		{ 1.20, "Linear", { Root = { -64, 0, 3 }, Position = { 0, -0.9, -0.4 } } },
		{ 1.62, "InOut", { Root = { -72, 0, -3 }, Position = { 0, -1.1, -0.3 } } },
		{ 1.78, "Snap", {
			Root = { 30, 0, 0 }, Position = { 0, 0.3, 0 }, Neck = { 40, 0, 0 }, RightArm = { 110, 0, 84 }, LeftArm = { 110, 0, -84 },
			RightLeg = { -18, 0, 24 }, LeftLeg = { 16, 0, -24 },
		} },
		{ 2.02, "Linear", { Root = { 32, 0, 0 }, RightArm = { 104, 0, 92 }, LeftArm = { 104, 0, -92 } } },
		{ 2.30, "InOut", "GUARD" },
	})

	-- Fúria Lendária: dobra de dor e arrebenta para fora.
	add("UntamedFuryAwaken", 1.00, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.28, "Out", {
			Root = { -56, 0, 0 }, Position = { 0, -1.0, 0 }, Neck = { -20, 0, 0 }, RightArm = { 96, 0, -40 }, LeftArm = { 96, 0, 40 },
			RightLeg = { -56, 0, 18 }, LeftLeg = { 50, 0, -18 },
		} },
		{ 0.42, "Snap", {
			Root = { 32, 0, 0 }, Position = { 0, -0.1, 0 }, Neck = { 50, 0, 0 }, RightArm = { 40, 0, 88 }, LeftArm = { 40, 0, -88 },
			RightLeg = { -30, 0, 24 }, LeftLeg = { 26, 0, -24 },
		} },
		{ 0.76, "Linear", { Root = { 34, 0, 3 }, RightArm = { 34, 0, 96 }, LeftArm = { 34, 0, -96 } } },
		{ 1.00, "InOut", "GUARD" },
	})

	-- Parado na Ultimate: curvado, braços soltos, ofegante.
	local HUNCHED = {
		Root = { -24, -8, 0 }, Position = { 0, -0.45, 0 }, Neck = { 12, 0, 0 }, RightArm = { 28, 0, 26 }, LeftArm = { 34, 0, -24 },
		RightLeg = { -30, 0, 16 }, LeftLeg = { 28, 0, -16 },
	}
	add("UntamedFuryUltimateIdle", 1.5, true, {
		{ 0, "Linear", HUNCHED },
		{ 0.75, "InOut", { Root = { -16, -6, 2 }, Position = { 0, -0.3, 0 }, Neck = { 8, 0, 0 }, RightArm = { 20, 0, 36 }, LeftArm = { 26, 0, -34 } } },
		{ 1.5, "InOut", HUNCHED },
	})
end
