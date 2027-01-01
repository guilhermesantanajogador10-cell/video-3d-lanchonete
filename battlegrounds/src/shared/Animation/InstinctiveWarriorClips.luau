--!strict
-- Poses das habilidades do Guerreiro Instintivo. Mesmas regras de Clips.luau: o
-- quadro de impacto coincide com hit.at em Characters/InstinctiveWarrior.

type AddClip = (name: string, length: number, loop: boolean, inputs: { { any } }) -> ()

-- Golpes da sequência rápida. Cada um termina onde o outro lado começa.
local RIGHT_PUNCH = {
	Root = { -16, 46, 0 }, Position = { 0, -0.34, -0.5 }, Neck = { -4, 0, 0 }, RightArm = { 93, 0, -4 }, LeftArm = { 20, 0, -30 },
	RightLeg = { -44, 0, 6 }, LeftLeg = { 34, 0, -4 },
}
local LEFT_PUNCH = {
	Root = { -14, -52, 0 }, Position = { 0, -0.3, -0.5 }, Neck = { -4, 0, 0 }, RightArm = { 22, 0, 32 }, LeftArm = { 93, 0, 5 },
	RightLeg = { -28, 0, 8 }, LeftLeg = { 36, 0, -8 },
}
local RIGHT_KNEE = {
	Root = { 10, 24, 0 }, Position = { 0, 0, -0.55 }, Neck = { -2, 0, 0 }, RightArm = { -28, 0, 26 }, LeftArm = { 72, 0, -18 },
	RightLeg = { 84, 0, -4 }, LeftLeg = { -18, 0, -4 },
}
local LEFT_KICK = {
	Root = { 14, -40, 12 }, Position = { 0, -0.05, -0.45 }, Neck = { 2, 0, 0 }, RightArm = { 58, 0, 30 }, LeftArm = { -24, 0, -40 },
	RightLeg = { -12, 0, 6 }, LeftLeg = { 88, 0, -14 },
}

return function(add: AddClip)
	-- Impact Rush: quatro socos sem recuar a base e uma joelhada que fecha.
	add("ImpactRush", 1.05, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.07, "Out", { Root = { -34, -50, 0 }, Position = { 0, -0.5, 0 }, RightArm = { -46, 0, 12 }, LeftArm = { 80, 0, 6 }, RightLeg = { -56, 0, 4 }, LeftLeg = { 40, 0, -4 } } },
		{ 0.16, "Snap", RIGHT_PUNCH },
		{ 0.29, "Snap", LEFT_PUNCH },
		{ 0.42, "Snap", RIGHT_PUNCH },
		{ 0.55, "Snap", LEFT_PUNCH },
		{ 0.65, "Out", { Root = { -24, -34, 0 }, Position = { 0, -0.55, 0 }, RightArm = { 60, 0, 10 }, LeftArm = { 84, 0, 10 }, RightLeg = { -48, 0, 6 }, LeftLeg = { 40, 0, -6 } } },
		{ 0.74, "Snap", RIGHT_KNEE },
		{ 0.84, "Linear", { Root = { 12, 30, 0 }, RightLeg = { 80, 0, -4 } } },
		{ 1.05, "InOut", "GUARD" },
	})

	-- Rising Strike: chute vertical com o tronco inclinado para trás.
	add("RisingStrike", 0.70, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.12, "Out", {
			Root = { -42, -20, 0 }, Position = { 0, -0.95, 0.1 }, Neck = { 16, 0, 0 }, RightArm = { 30, 0, 24 }, LeftArm = { 46, 0, -20 },
			RightLeg = { -70, 0, 6 }, LeftLeg = { 56, 0, -6 },
		} },
		{ 0.21, "Snap", {
			Root = { 40, 16, 0 }, Position = { 0, 0.35, -0.4 }, Neck = { 34, 0, 0 }, RightArm = { -34, 0, 46 }, LeftArm = { -20, 0, -52 },
			RightLeg = { 158, 0, 2 }, LeftLeg = { -14, 0, -4 },
		} },
		{ 0.34, "Linear", { Root = { 44, 18, 0 }, RightLeg = { 166, 0, 0 } } },
		{ 0.70, "InOut", "GUARD" },
	})

	-- Phantom Step: recolhe, some, reaparece já girando o braço.
	add("PhantomStep", 0.66, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.10, "Out", {
			Root = { -26, 0, 0 }, Position = { 0, -0.7, 0 }, Neck = { 6, 0, 0 }, RightArm = { 70, 0, -44 }, LeftArm = { 62, 0, 44 },
			RightLeg = { -44, 0, 8 }, LeftLeg = { 44, 0, -8 },
		} },
		{ 0.20, "Out", { Root = { -4, -96, 0 }, Position = { 0, -0.2, 0.15 }, Neck = { 0, -10, 0 }, RightArm = { 86, 0, -70 }, LeftArm = { 20, 0, -30 } } },
		{ 0.29, "Snap", {
			Root = { -10, 64, -8 }, Position = { 0, -0.25, -0.35 }, Neck = { 0, 0, 0 }, RightArm = { 90, 0, 34 }, LeftArm = { 14, 0, -56 },
			RightLeg = { -20, 0, 16 }, LeftLeg = { 30, 0, -10 },
		} },
		{ 0.42, "Linear", { Root = { -10, 82, -8 }, RightArm = { 86, 0, 58 } } },
		{ 0.66, "InOut", "GUARD" },
	})

	-- Blue Burst: braços abertos juntam energia; as palmas se fecham à frente.
	add("BlueBurst", 1.20, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.16, "Out", {
			Root = { 6, 0, 0 }, Position = { 0, -0.35, 0.1 }, Neck = { -6, 0, 0 }, RightArm = { 64, 0, 84 }, LeftArm = { 64, 0, -84 },
			RightLeg = { -34, 0, 14 }, LeftLeg = { 28, 0, -14 },
		} },
		{ 0.38, "InOut", { Root = { 14, 0, 0 }, Position = { 0, -0.5, 0.35 }, RightArm = { 58, 0, 62 }, LeftArm = { 58, 0, -62 } } },
		{ 0.45, "Snap", {
			Root = { -16, 0, 0 }, Position = { 0, -0.5, -0.5 }, Neck = { -4, 0, 0 }, RightArm = { 92, 0, -20 }, LeftArm = { 92, 0, 20 },
			RightLeg = { -52, 0, 10 }, LeftLeg = { 40, 0, -10 },
		} },
		{ 0.80, "Linear", { Root = { -8, 0, 0 }, Position = { 0, -0.5, 0 } } },
		{ 0.87, "Snap", { Root = { -24, 0, 0 }, Position = { 0, -0.55, -0.7 } } },
		{ 0.97, "Linear", { Root = { -22, 0, 0 } } },
		{ 1.20, "InOut", "GUARD" },
	})

	-- Dragon Impact: o corpo inteiro vira a lança; termina num gancho para cima.
	add("DragonImpact", 1.15, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.24, "Out", {
			Root = { -26, -82, 0 }, Position = { 0, -0.95, 0.35 }, Neck = { 4, 0, 0 }, RightArm = { -60, 0, 18 }, LeftArm = { 88, 0, 4 },
			RightLeg = { -66, 0, 10 }, LeftLeg = { 60, 0, -10 },
		} },
		{ 0.32, "Snap", {
			Root = { -62, 24, 0 }, Position = { 0, -0.3, -0.6 }, Neck = { 14, 0, 0 }, RightArm = { 94, 0, -6 }, LeftArm = { -58, 0, -20 },
			RightLeg = { -74, 0, 4 }, LeftLeg = { -46, 0, -6 },
		} },
		{ 0.60, "Linear", { Root = { -64, 30, 0 } } },
		{ 0.67, "Out", {
			Root = { -34, -46, 0 }, Position = { 0, -0.9, -0.2 }, Neck = { 10, 0, 0 }, RightArm = { -30, 0, 14 }, LeftArm = { 70, 0, 4 },
			RightLeg = { -58, 0, 8 }, LeftLeg = { 56, 0, -8 },
		} },
		{ 0.74, "Snap", {
			Root = { 18, 52, 0 }, Position = { 0, 0.75, -0.6 }, Neck = { 26, 0, 0 }, RightArm = { 164, 0, -6 }, LeftArm = { -36, 0, -26 },
			RightLeg = { -24, 0, 4 }, LeftLeg = { 48, 0, -4 },
		} },
		{ 0.90, "Linear", { Root = { 22, 62, 0 }, RightArm = { 172, 0, -4 } } },
		{ 1.15, "InOut", "GUARD" },
	})

	-- Divine Counter: guarda baixa e corpo solto; quase parado de propósito.
	add("DivineCounter", 1.10, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.08, "Out", {
			Root = { 4, -34, 0 }, Position = { 0, -0.05, 0.1 }, Neck = { 0, 0, 0 }, RightArm = { 10, 0, 16 }, LeftArm = { 34, 0, -12 },
			RightLeg = { -12, 0, 6 }, LeftLeg = { 14, 0, -6 },
		} },
		{ 0.38, "InOut", { Root = { 5, -26, 4 }, Position = { 0.12, -0.1, 0.1 }, LeftArm = { 42, 0, -8 } } },
		{ 0.70, "InOut", { Root = { 4, -36, -3 }, Position = { -0.08, -0.05, 0.1 }, LeftArm = { 34, 0, -12 } } },
		{ 1.10, "InOut", "GUARD" },
	})

	-- Resposta: esquiva com o tronco e palma esquerda nas costas do atacante.
	add("DivineCounterStrike", 0.60, false, {
		{ 0, "Linear", {
			Root = { 22, -44, 16 }, Position = { 0.3, -0.35, 0.3 }, Neck = { 0, 0, 0 }, RightArm = { 24, 0, 40 }, LeftArm = { 30, 0, -36 },
			RightLeg = { -26, 0, 12 }, LeftLeg = { 20, 0, -8 },
		} },
		{ 0.09, "Out", { Root = { -8, 58, 0 }, Position = { 0, -0.4, 0.2 }, LeftArm = { -34, 0, -16 }, RightArm = { 70, 0, -10 } } },
		{ 0.16, "Snap", {
			Root = { -20, -56, 0 }, Position = { 0, -0.4, -0.65 }, LeftArm = { 92, 0, 6 }, RightArm = { -36, 0, 24 },
			RightLeg = { -52, 0, 8 }, LeftLeg = { 44, 0, -6 },
		} },
		{ 0.34, "Linear", { Root = { -20, -62, 0 } } },
		{ 0.60, "InOut", "GUARD" },
	})

	-- Limitless Rush: oito golpes alternando punhos e pernas e um chute que lança.
	add("LimitlessRush", 1.70, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.08, "Out", { Root = { -40, -40, 0 }, Position = { 0, -0.6, 0 }, RightArm = { -52, 0, 12 }, LeftArm = { -40, 0, -12 }, RightLeg = { -60, 0, 4 }, LeftLeg = { 44, 0, -4 } } },
		{ 0.18, "Snap", RIGHT_PUNCH },
		{ 0.30, "Snap", LEFT_PUNCH },
		{ 0.42, "Snap", RIGHT_KNEE },
		{ 0.54, "Snap", LEFT_PUNCH },
		{ 0.66, "Snap", RIGHT_PUNCH },
		{ 0.78, "Snap", LEFT_KICK },
		{ 0.90, "Snap", RIGHT_PUNCH },
		{ 1.02, "Snap", LEFT_PUNCH },
		{ 1.16, "Out", {
			Root = { -40, 26, 0 }, Position = { 0, -1.0, 0 }, Neck = { 14, 0, 0 }, RightArm = { 40, 0, 24 }, LeftArm = { 30, 0, -24 },
			RightLeg = { 54, 0, 6 }, LeftLeg = { -70, 0, -6 },
		} },
		{ 1.26, "Snap", {
			Root = { 36, -18, 0 }, Position = { 0, 0.55, -0.45 }, Neck = { 30, 0, 0 }, RightArm = { -30, 0, 54 }, LeftArm = { -30, 0, -54 },
			RightLeg = { -18, 0, 4 }, LeftLeg = { 156, 0, -2 },
		} },
		{ 1.42, "Linear", { Root = { 40, -20, 0 }, LeftLeg = { 164, 0, 0 } } },
		{ 1.70, "InOut", "GUARD" },
	})

	-- Supreme Wave: puxa tudo para trás, firma os pés e descarrega com as duas mãos.
	add("SupremeWave", 2.05, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.18, "Out", {
			Root = { -20, 0, 0 }, Position = { 0, -0.75, 0 }, Neck = { 8, 0, 0 }, RightArm = { -58, 0, 34 }, LeftArm = { -58, 0, -34 },
			RightLeg = { -40, 0, 18 }, LeftLeg = { 46, 0, -18 },
		} },
		{ 0.58, "InOut", { Root = { -30, 0, 0 }, Position = { 0, -1.05, 0.3 }, RightArm = { -72, 0, 26 }, LeftArm = { -72, 0, -26 }, RightLeg = { -52, 0, 18 }, LeftLeg = { 58, 0, -18 } } },
		{ 0.70, "Snap", {
			Root = { -8, 0, 0 }, Position = { 0, -0.6, -0.55 }, Neck = { 0, 0, 0 }, RightArm = { 90, 0, -14 }, LeftArm = { 90, 0, 14 },
			RightLeg = { -56, 0, 14 }, LeftLeg = { 42, 0, -14 },
		} },
		{ 1.52, "Linear", { Root = { 6, 0, 0 }, Position = { 0, -0.7, 0.15 } } },
		{ 1.62, "Snap", { Root = { -26, 0, 0 }, Position = { 0, -0.7, -0.9 }, RightLeg = { -66, 0, 12 } } },
		{ 1.76, "Linear", { Root = { -24, 0, 0 } } },
		{ 2.05, "InOut", "GUARD" },
	})

	-- Instinto Divino: recolhe e abre. É só visual; agir interrompe.
	add("Awaken", 1.00, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.28, "Out", {
			Root = { -34, 0, 0 }, Position = { 0, -0.8, 0 }, Neck = { -24, 0, 0 }, RightArm = { 66, 0, -48 }, LeftArm = { 66, 0, 48 },
			RightLeg = { -34, 0, 12 }, LeftLeg = { 40, 0, -12 },
		} },
		{ 0.42, "Snap", {
			Root = { 18, 0, 0 }, Position = { 0, 0.1, 0 }, Neck = { 34, 0, 0 }, RightArm = { -26, 0, 52 }, LeftArm = { -26, 0, -52 },
			RightLeg = { -16, 0, 14 }, LeftLeg = { 12, 0, -14 },
		} },
		{ 0.76, "Linear", { Root = { 20, 0, 0 }, Position = { 0, 0.2, 0 }, RightArm = { -22, 0, 58 }, LeftArm = { -22, 0, -58 } } },
		{ 1.00, "InOut", "GUARD" },
	})

	-- Parado no Instinto Divino: em pé e sem guarda. A calma é a postura dele.
	local CALM = {
		Root = { 2, -24, 0 }, Position = { 0, 0, 0 }, Neck = { -5, 0, 0 }, RightArm = { 4, 0, 13 }, LeftArm = { 12, 0, -12 },
		RightLeg = { -9, 0, 6 }, LeftLeg = { 11, 0, -6 },
	}
	add("UltimateIdle", 3.2, true, {
		{ 0, "Linear", CALM },
		{ 1.6, "InOut", { Root = { 0, -21, 0 }, Position = { 0, -0.07, 0 }, RightArm = { 8, 0, 18 }, LeftArm = { 17, 0, -17 } } },
		{ 3.2, "InOut", CALM },
	})
end
