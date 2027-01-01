--!strict
-- Poses do Príncipe Orgulhoso. Mesmas regras de Clips.luau: o quadro de impacto
-- coincide com hit.at em Characters/ProudPrince. Ele luta ereto, com pouca flexão e
-- uma mão só sempre que dá.

type AddClip = (name: string, length: number, loop: boolean, inputs: { { any } }) -> ()

return function(add: AddClip)
	-- Royal Assault: palma, costas da mão, cotovelo e um chute de lado que afasta.
	add("RoyalAssault", 0.98, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.08, "Out", {
			Root = { -28, 40, 0 }, Position = { 0, -0.3, 0 }, Neck = { 0, 0, 0 }, RightArm = { 40, 0, 20 }, LeftArm = { -30, 0, -14 },
			RightLeg = { -44, 0, 4 }, LeftLeg = { 42, 0, -4 },
		} },
		{ 0.17, "Snap", {
			Root = { -12, -50, 0 }, Position = { 0, -0.2, -0.5 }, RightArm = { -26, 0, 22 }, LeftArm = { 92, 0, 4 },
			RightLeg = { -36, 0, 6 }, LeftLeg = { 30, 0, -4 },
		} },
		{ 0.26, "Out", { Root = { -6, -74, 0 }, RightArm = { 84, 0, -22 }, LeftArm = { 40, 0, -20 } } },
		{ 0.33, "Snap", {
			Root = { -8, 38, -6 }, Position = { 0, -0.15, -0.5 }, RightArm = { 92, 0, 40 }, LeftArm = { -20, 0, -30 },
			RightLeg = { -30, 0, 8 }, LeftLeg = { 26, 0, -8 },
		} },
		{ 0.49, "Snap", {
			Root = { -16, -62, 6 }, Position = { 0, -0.25, -0.6 }, RightArm = { 20, 0, 30 }, LeftArm = { 84, 0, 62 },
			RightLeg = { -38, 0, 6 }, LeftLeg = { 34, 0, -6 },
		} },
		{ 0.60, "Out", {
			Root = { 4, 70, 14 }, Position = { 0, -0.1, -0.2 }, Neck = { 0, 0, 6 }, RightArm = { 30, 0, 26 }, LeftArm = { 50, 0, -16 },
			RightLeg = { 62, 0, 30 }, LeftLeg = { 2, 0, -2 },
		} },
		{ 0.68, "Snap", {
			Root = { 12, 86, 30 }, Position = { 0, 0, -0.5 }, Neck = { 0, 0, 10 }, RightArm = { -20, 0, 34 }, LeftArm = { 34, 0, -46 },
			RightLeg = { 96, 0, 4 }, LeftLeg = { 4, 0, 18 },
		} },
		{ 0.80, "Linear", { Root = { 12, 92, 30 }, RightLeg = { 94, 0, 0 } } },
		{ 0.98, "InOut", "GUARD" },
	})

	-- Bullet Storm: braços alternados, sem sair do lugar. Cada mão dispara um acerto.
	local RIGHT_SHOT = {
		Root = { -6, 18, 0 }, Position = { 0, -0.2, -0.1 }, Neck = { -2, 0, 0 }, RightArm = { 92, 0, -4 }, LeftArm = { 62, 0, 16 },
		RightLeg = { -32, 0, 10 }, LeftLeg = { 28, 0, -10 },
	}
	local LEFT_SHOT = {
		Root = { -6, -18, 0 }, Position = { 0, -0.2, -0.1 }, Neck = { -2, 0, 0 }, RightArm = { 62, 0, -16 }, LeftArm = { 92, 0, 4 },
		RightLeg = { -32, 0, 10 }, LeftLeg = { 28, 0, -10 },
	}
	add("BulletStorm", 1.30, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.14, "Out", {
			Root = { 6, 0, 0 }, Position = { 0, -0.15, 0.1 }, Neck = { -8, 0, 0 }, RightArm = { 50, 0, 60 }, LeftArm = { 50, 0, -60 },
			RightLeg = { -28, 0, 10 }, LeftLeg = { 26, 0, -10 },
		} },
		{ 0.24, "Snap", RIGHT_SHOT },
		{ 0.33, "Snap", LEFT_SHOT },
		{ 0.42, "Snap", RIGHT_SHOT },
		{ 0.51, "Snap", LEFT_SHOT },
		{ 0.60, "Snap", RIGHT_SHOT },
		{ 0.69, "Snap", LEFT_SHOT },
		{ 0.78, "Snap", RIGHT_SHOT },
		{ 0.87, "Snap", {
			Root = { -12, 0, 0 }, Position = { 0, -0.3, -0.35 }, Neck = { -2, 0, 0 }, RightArm = { 92, 0, -12 }, LeftArm = { 92, 0, 12 },
			RightLeg = { -42, 0, 10 }, LeftLeg = { 34, 0, -10 },
		} },
		{ 1.02, "Linear", { Root = { -10, 0, 0 } } },
		{ 1.30, "InOut", "GUARD" },
	})

	-- Crushing Drop: sobe de braços cruzados e desce com o calcanhar.
	add("CrushingDrop", 0.92, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.08, "Out", {
			Root = { -30, 0, 0 }, Position = { 0, -0.8, 0 }, Neck = { 10, 0, 0 }, RightArm = { -30, 0, 16 }, LeftArm = { -30, 0, -16 },
			RightLeg = { -54, 0, 6 }, LeftLeg = { 48, 0, -6 },
		} },
		{ 0.24, "Out", {
			Root = { 16, 0, 0 }, Position = { 0, 0.2, 0 }, Neck = { -24, 0, 0 }, RightArm = { 66, 0, -44 }, LeftArm = { 62, 0, 44 },
			RightLeg = { 122, 0, 2 }, LeftLeg = { -14, 0, -4 },
		} },
		{ 0.40, "Snap", {
			Root = { -34, 10, 0 }, Position = { 0, -0.1, -0.4 }, Neck = { -10, 0, 0 }, RightArm = { -24, 0, 40 }, LeftArm = { -20, 0, -44 },
			RightLeg = { 44, 0, 2 }, LeftLeg = { -52, 0, -6 },
		} },
		{ 0.58, "Out", {
			Root = { -38, 12, 0 }, Position = { 0, -0.95, -0.2 }, RightLeg = { 58, 0, 4 }, LeftLeg = { -66, 0, -6 },
			RightArm = { 10, 0, 26 }, LeftArm = { -40, 0, -30 },
		} },
		{ 0.92, "InOut", "GUARD" },
	})

	-- Purple Cannon: uma mão só, de lado; a outra fica recolhida no quadril.
	add("PurpleCannon", 1.05, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.16, "Out", {
			Root = { -2, 64, 0 }, Position = { 0, -0.3, 0.1 }, Neck = { 0, 0, 0 }, RightArm = { 40, 0, 30 }, LeftArm = { 78, 0, 10 },
			RightLeg = { -30, 0, 14 }, LeftLeg = { 26, 0, -14 },
		} },
		{ 0.36, "InOut", { Root = { 0, 78, 0 }, Position = { 0, -0.4, 0.25 }, RightArm = { 14, 0, 46 }, LeftArm = { 84, 0, 20 } } },
		{ 0.46, "Snap", {
			Root = { -8, -72, 0 }, Position = { 0, -0.35, -0.4 }, Neck = { -2, 0, 0 }, RightArm = { -34, 0, 20 }, LeftArm = { 92, 0, 0 },
			RightLeg = { -44, 0, 12 }, LeftLeg = { 38, 0, -12 },
		} },
		{ 0.62, "Snap", { Root = { 4, -66, 0 }, Position = { 0, -0.35, 0.15 }, LeftArm = { 108, 0, 0 } } },
		{ 0.78, "Linear", { Root = { 2, -62, 0 } } },
		{ 1.05, "InOut", "GUARD" },
	})

	-- Final Judgment: ergue a mão aberta, aponta o lugar e baixa o braço como sentença.
	add("FinalJudgment", 1.50, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.26, "Out", {
			Root = { 8, -14, 0 }, Position = { 0, 0, 0 }, Neck = { 4, 0, 0 }, RightArm = { 172, 0, 6 }, LeftArm = { 6, 0, -14 },
			RightLeg = { -12, 0, 6 }, LeftLeg = { 10, 0, -6 },
		} },
		{ 0.40, "InOut", { Root = { 12, -16, 0 }, RightArm = { 180, 0, 2 } } },
		{ 0.68, "Linear", { Root = { 14, -18, 0 }, Position = { 0, 0.05, 0.1 } } },
		{ 0.78, "Snap", {
			Root = { -16, 26, 0 }, Position = { 0, -0.25, -0.3 }, Neck = { -6, 0, 0 }, RightArm = { 64, 0, 0 }, LeftArm = { -18, 0, -22 },
			RightLeg = { -34, 0, 6 }, LeftLeg = { 26, 0, -6 },
		} },
		{ 1.16, "Linear", { Root = { -14, 28, 0 }, RightArm = { 58, 0, 2 } } },
		{ 1.50, "InOut", "GUARD" },
	})

	-- Royal Explosion: fecha os braços no peito e abre tudo de uma vez.
	add("RoyalExplosion", 1.20, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.20, "Out", {
			Root = { -26, 0, 0 }, Position = { 0, -0.5, 0 }, Neck = { -18, 0, 0 }, RightArm = { 74, 0, -56 }, LeftArm = { 68, 0, 56 },
			RightLeg = { -30, 0, 10 }, LeftLeg = { 32, 0, -10 },
		} },
		{ 0.44, "InOut", { Root = { -34, 0, 0 }, Position = { 0, -0.7, 0 }, RightArm = { 80, 0, -60 }, LeftArm = { 74, 0, 60 } } },
		{ 0.52, "Snap", {
			Root = { 20, 0, 0 }, Position = { 0, 0.15, 0 }, Neck = { 24, 0, 0 }, RightArm = { 30, 0, 96 }, LeftArm = { 30, 0, -96 },
			RightLeg = { -16, 0, 20 }, LeftLeg = { 14, 0, -20 },
		} },
		{ 0.84, "Linear", { Root = { 22, 0, 0 }, Position = { 0, 0.2, 0 }, RightArm = { 24, 0, 104 }, LeftArm = { 24, 0, -104 } } },
		{ 1.20, "InOut", "GUARD" },
	})

	-- Destruction Sphere: junta a energia acima da cabeça e arremessa com o corpo todo.
	add("DestructionSphere", 1.75, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.24, "Out", {
			Root = { 10, 0, 0 }, Position = { 0, -0.1, 0.1 }, Neck = { 14, 0, 0 }, RightArm = { 168, 0, 16 }, LeftArm = { 168, 0, -16 },
			RightLeg = { -20, 0, 12 }, LeftLeg = { 18, 0, -12 },
		} },
		{ 0.66, "InOut", { Root = { 24, 0, 0 }, Position = { 0, 0, 0.35 }, RightArm = { 190, 0, 12 }, LeftArm = { 190, 0, -12 } } },
		{ 0.78, "Snap", {
			Root = { -34, 0, 0 }, Position = { 0, -0.5, -0.7 }, Neck = { 2, 0, 0 }, RightArm = { 88, 0, -10 }, LeftArm = { 88, 0, 10 },
			RightLeg = { -58, 0, 8 }, LeftLeg = { 48, 0, -8 },
		} },
		{ 1.20, "Out", { Root = { -14, -20, 0 }, Position = { 0, -0.3, -0.2 }, RightArm = { 30, 0, 10 }, LeftArm = { 90, 0, 2 }, RightLeg = { -34, 0, 8 }, LeftLeg = { 30, 0, -8 } } },
		-- Fecha a mão: a esfera explode.
		{ 1.48, "Snap", { Root = { -6, -30, 0 }, Position = { 0, -0.2, 0 }, LeftArm = { 96, 0, 30 } } },
		{ 1.75, "InOut", "GUARD" },
	})

	-- Ultimate Flash: cruza os braços, abre em cruz e fecha as mãos à frente, uma sobre a outra.
	add("UltimateFlash", 2.05, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.22, "Out", {
			Root = { -10, 0, 0 }, Position = { 0, -0.3, 0 }, Neck = { -12, 0, 0 }, RightArm = { 84, 0, -58 }, LeftArm = { 78, 0, 58 },
			RightLeg = { -26, 0, 12 }, LeftLeg = { 26, 0, -12 },
		} },
		{ 0.68, "InOut", {
			Root = { 16, 0, 0 }, Position = { 0, -0.35, 0.3 }, Neck = { 2, 0, 0 }, RightArm = { 96, 0, 88 }, LeftArm = { 96, 0, -88 },
			RightLeg = { -36, 0, 18 }, LeftLeg = { 34, 0, -18 },
		} },
		{ 0.84, "Snap", {
			Root = { -12, 24, 0 }, Position = { 0, -0.5, -0.5 }, Neck = { -2, 0, 0 }, RightArm = { 96, 0, -14 }, LeftArm = { 86, 0, 26 },
			RightLeg = { -54, 0, 14 }, LeftLeg = { 42, 0, -14 },
		} },
		{ 1.48, "Linear", { Root = { 4, 24, 0 }, Position = { 0, -0.55, 0.2 } } },
		{ 1.58, "Snap", { Root = { -24, 26, 0 }, Position = { 0, -0.6, -0.8 }, RightLeg = { -64, 0, 12 } } },
		{ 1.76, "Linear", { Root = { -22, 26, 0 } } },
		{ 2.05, "InOut", "GUARD" },
	})

	-- Orgulho Absoluto: descruza os braços devagar e encara de cima.
	add("ProudPrinceAwaken", 1.00, false, {
		{ 0, "Linear", "GUARD" },
		{ 0.28, "Out", {
			Root = { -12, 0, 0 }, Position = { 0, -0.25, 0 }, Neck = { -30, 0, 0 }, RightArm = { 70, 0, -56 }, LeftArm = { 64, 0, 56 },
			RightLeg = { -14, 0, 8 }, LeftLeg = { 14, 0, -8 },
		} },
		{ 0.42, "Snap", {
			Root = { 14, 0, 0 }, Position = { 0, 0.1, 0 }, Neck = { 12, 0, 0 }, RightArm = { -10, 0, 40 }, LeftArm = { -10, 0, -40 },
			RightLeg = { -8, 0, 10 }, LeftLeg = { 8, 0, -10 },
		} },
		{ 0.76, "Linear", { Root = { 12, 0, 0 }, Neck = { 6, 0, 0 } } },
		{ 1.00, "InOut", "GUARD" },
	})

	-- Parado na Ultimate: braços cruzados, queixo erguido.
	local CROSSED = {
		Root = { 5, -12, 0 }, Position = { 0, 0, 0 }, Neck = { 9, 0, 0 }, RightArm = { 66, 0, -48 }, LeftArm = { 60, 0, 50 },
		RightLeg = { -6, 0, 9 }, LeftLeg = { 7, 0, -9 },
	}
	add("ProudPrinceUltimateIdle", 3.4, true, {
		{ 0, "Linear", CROSSED },
		{ 1.7, "InOut", { Root = { 3, -10, 0 }, Position = { 0, -0.05, 0 }, Neck = { 7, 0, 0 }, RightArm = { 69, 0, -48 }, LeftArm = { 63, 0, 50 } } },
		{ 3.4, "InOut", CROSSED },
	})
end
