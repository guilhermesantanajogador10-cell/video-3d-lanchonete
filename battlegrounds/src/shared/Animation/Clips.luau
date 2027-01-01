--!strict
-- Animações do combate, escritas à mão como poses-chave. São recursos originais
-- e não dependem de upload nem de AnimationId.
--
-- O quadro de impacto de cada golpe coincide com hit.at em Characters/Basics;
-- os testes conferem essa sincronia.

local PoseMath = require(script.Parent.PoseMath)
local addInstinctiveWarrior = require(script.Parent.InstinctiveWarriorClips)
local addProudPrince = require(script.Parent.ProudPrinceClips)
local addUntamedFury = require(script.Parent.UntamedFuryClips)

type NamedPose = PoseMath.NamedPose
type Ease = PoseMath.Ease
type Clip = PoseMath.Clip

local Clips: { [string]: Clip } = {}

-- Guarda: pé esquerdo à frente, tronco de lado, olhar no adversário.
local GUARD_NAMED: NamedPose = {
	Root = { -6, -28, 0 },
	Position = { 0, -0.2, 0 },
	Neck = { -4, 0, 0 },
	RightArm = { 58, 0, -20 },
	LeftArm = { 76, 0, 12 },
	RightLeg = { -24, 0, 7 },
	LeftLeg = { 24, 0, -5 },
}
local GUARD = PoseMath.compile(GUARD_NAMED)
Clips.GUARD = { length = 1, loop = true, keys = { { time = 0, ease = "Linear", pose = GUARD } } }

type KeyInput = { any } -- { tempo, suavização, pose nomeada ou "GUARD" }

local function clip(name: string, length: number, loop: boolean, inputs: { KeyInput })
	local keys = {}
	local previous = GUARD
	for _, input in inputs do
		local pose = if input[3] == "GUARD" then GUARD else PoseMath.compile(input[3] :: NamedPose, previous)
		table.insert(keys, { time = input[1] :: number, ease = input[2] :: Ease, pose = pose })
		previous = pose
	end
	Clips[name] = { length = length, loop = loop, keys = keys }
end

-- 1. Direto de direita: o quadril puxa, o ombro entrega.
clip("M1_1", 0.40, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.06, "Out", { Root = { -2, -58, 0 }, Position = { 0, -0.2, 0.2 }, RightArm = { -38, 0, 14 }, LeftArm = { 84, 0, 8 } } },
	{ 0.13, "Snap", {
		Root = { -14, 46, 0 }, Position = { 0, -0.32, -0.5 }, RightArm = { 93, 0, -3 }, LeftArm = { 12, 0, -28 },
		RightLeg = { -42, 0, 6 }, LeftLeg = { 32, 0, -4 },
	} },
	{ 0.21, "Linear", { Root = { -14, 52, 0 }, RightArm = { 92, 0, -6 } } },
	{ 0.40, "InOut", "GUARD" },
})

-- 2. Gancho de esquerda na horizontal.
clip("M1_2", 0.40, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.06, "Out", { Root = { -4, 44, 6 }, LeftArm = { 74, 0, -88 }, RightArm = { 66, 0, -18 } } },
	{ 0.13, "Snap", {
		Root = { -10, -56, -8 }, Position = { 0, -0.28, -0.4 }, LeftArm = { 92, 0, 26 }, RightArm = { 40, 0, 30 },
		RightLeg = { -34, 0, 10 }, LeftLeg = { 30, 0, -10 },
	} },
	{ 0.21, "Linear", { Root = { -10, -64, -8 }, LeftArm = { 90, 0, 44 } } },
	{ 0.40, "InOut", "GUARD" },
})

-- 3. Chute frontal: tronco recua para equilibrar a perna.
clip("M1_3", 0.40, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.06, "Out", { Root = { -10, 10, 0 }, Position = { 0, -0.3, 0 }, RightLeg = { -46, 0, 4 }, LeftLeg = { 12, 0, -4 } } },
	{ 0.13, "Snap", {
		Root = { 24, 22, 0 }, Position = { 0, -0.05, -0.35 }, RightLeg = { 96, 0, 0 }, LeftLeg = { -10, 0, -4 },
		RightArm = { -24, 0, 34 }, LeftArm = { 60, 0, -26 }, Neck = { 6, 0, 0 },
	} },
	{ 0.21, "Linear", { RightLeg = { 90, 0, 0 }, Root = { 22, 24, 0 } } },
	{ 0.40, "InOut", "GUARD" },
})

-- 4. Chute giratório alto: a volta inteira do quadril termina no impacto.
clip("M1_4", 0.55, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.09, "In", {
		Root = { -6, 150, 0 }, Position = { 0, -0.35, 0 }, RightLeg = { 20, 0, 40 }, LeftLeg = { 4, 0, -4 },
		RightArm = { 30, 0, 40 }, LeftArm = { 30, 0, -40 }, Neck = { 0, 60, 0 },
	} },
	{ 0.18, "Snap", {
		Root = { 8, 300, -16 }, Position = { 0, 0.05, -0.4 }, RightLeg = { 98, 0, 6 }, LeftLeg = { -8, 0, -6 },
		RightArm = { -30, 0, 50 }, LeftArm = { 50, 0, -60 }, Neck = { 0, 0, 0 },
	} },
	{ 0.28, "Linear", { Root = { 6, 322, -12 }, RightLeg = { 84, 0, -22 } } },
	-- 332 = -28 + 360: fecha a volta exatamente na guarda.
	{ 0.55, "InOut", {
		Root = { -6, 332, 0 }, Position = { 0, -0.2, 0 }, Neck = { -4, 0, 0 }, RightArm = { 58, 0, -20 },
		LeftArm = { 76, 0, 12 }, RightLeg = { -24, 0, 7 }, LeftLeg = { 24, 0, -5 },
	} },
})

-- Uppercut: agacha, explode para cima e estica o corpo todo.
clip("Uppercut", 0.50, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.09, "Out", {
		Root = { -30, -52, 0 }, Position = { 0, -0.75, 0.1 }, RightArm = { -44, 0, 10 }, LeftArm = { 70, 0, 6 },
		RightLeg = { -52, 0, 8 }, LeftLeg = { 48, 0, -6 },
	} },
	{ 0.17, "Snap", {
		Root = { 14, 42, 0 }, Position = { 0, 0.55, -0.45 }, RightArm = { 170, 0, -4 }, LeftArm = { -28, 0, -20 },
		RightLeg = { -16, 0, 4 }, LeftLeg = { 6, 0, -4 }, Neck = { 22, 0, 0 },
	} },
	{ 0.29, "Linear", { Root = { 18, 50, 0 }, RightArm = { 178, 0, -2 } } },
	{ 0.50, "InOut", "GUARD" },
})

-- Downslam: punhos juntos acima da cabeça, desce com o peso do corpo.
clip("Downslam", 0.60, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.09, "Out", {
		Root = { 24, 0, 0 }, Position = { 0, 0.2, 0 }, RightArm = { 205, 0, -14 }, LeftArm = { 205, 0, 14 },
		RightLeg = { -46, 0, 6 }, LeftLeg = { -30, 0, -6 }, Neck = { -8, 0, 0 },
	} },
	{ 0.16, "Snap", {
		Root = { -52, 0, 0 }, Position = { 0, -0.1, -0.3 }, RightArm = { 42, 0, -14 }, LeftArm = { 42, 0, 14 },
		RightLeg = { -38, 0, 8 }, LeftLeg = { 14, 0, -8 }, Neck = { -20, 0, 0 },
	} },
	{ 0.34, "Linear", { Root = { -56, 0, 0 }, RightArm = { 30, 0, -14 }, LeftArm = { 30, 0, 14 } } },
	{ 0.60, "InOut", "GUARD" },
})

clip("DashFront", 0.30, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.06, "Snap", {
		Root = { -46, 0, 0 }, Position = { 0, -0.45, 0 }, RightArm = { -62, 0, 14 }, LeftArm = { -62, 0, -14 },
		RightLeg = { -58, 0, 4 }, LeftLeg = { 38, 0, -4 }, Neck = { -4, 0, 0 },
	} },
	{ 0.30, "In", "GUARD" },
})
clip("DashBack", 0.28, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.06, "Snap", {
		Root = { 24, -12, 0 }, Position = { 0, -0.3, 0 }, RightArm = { 70, 0, 22 }, LeftArm = { 82, 0, -20 },
		RightLeg = { 14, 0, 6 }, LeftLeg = { 50, 0, -4 },
	} },
	{ 0.28, "In", "GUARD" },
})
clip("DashLeft", 0.24, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.05, "Snap", {
		Root = { -10, -10, 32 }, Position = { 0, -0.45, 0 }, RightArm = { 40, 0, 48 }, LeftArm = { 62, 0, -8 },
		RightLeg = { -6, 0, 54 }, LeftLeg = { 10, 0, 6 },
	} },
	{ 0.24, "In", "GUARD" },
})
clip("DashRight", 0.24, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.05, "Snap", {
		Root = { -10, 10, -32 }, Position = { 0, -0.45, 0 }, RightArm = { 62, 0, 8 }, LeftArm = { 40, 0, -48 },
		RightLeg = { 10, 0, -6 }, LeftLeg = { -6, 0, -54 },
	} },
	{ 0.24, "In", "GUARD" },
})

clip("Block", 0.5, true, {
	{ 0, "Linear", {
		Root = { -8, 0, 0 }, Position = { 0, -0.3, 0 }, RightArm = { 118, 0, -36 }, LeftArm = { 108, 0, 36 },
		RightLeg = { -26, 0, 10 }, LeftLeg = { 26, 0, -10 }, Neck = { -12, 0, 0 },
	} },
})
clip("BlockImpact", 0.22, false, {
	{ 0, "Linear", {
		Root = { 14, 0, 0 }, Position = { 0, -0.35, 0.35 }, RightArm = { 100, 0, -34 }, LeftArm = { 92, 0, 34 },
		RightLeg = { -34, 0, 10 }, LeftLeg = { 30, 0, -10 }, Neck = { 0, 0, 0 },
	} },
	{ 0.22, "Out", {
		Root = { -8, 0, 0 }, Position = { 0, -0.3, 0 }, RightArm = { 118, 0, -36 }, LeftArm = { 108, 0, 36 },
		RightLeg = { -26, 0, 10 }, LeftLeg = { 26, 0, -10 }, Neck = { -12, 0, 0 },
	} },
})

-- Impactos: entram já no extremo (sem suavizar), depois relaxam.
clip("HitLeft", 0.45, false, {
	{ 0, "Linear", {
		Root = { 20, 34, 8 }, Position = { 0, -0.25, 0.3 }, Neck = { 24, 48, 0 }, RightArm = { 30, 0, 52 },
		LeftArm = { 8, 0, -58 }, RightLeg = { -34, 0, 8 }, LeftLeg = { 22, 0, -8 },
	} },
	{ 0.45, "Out", { Root = { 6, 4, 2 }, Position = { 0, -0.25, 0.1 }, Neck = { 12, 10, 0 }, RightArm = { 24, 0, 18 }, LeftArm = { 22, 0, -20 } } },
})
clip("HitRight", 0.45, false, {
	{ 0, "Linear", {
		Root = { 18, -36, -8 }, Position = { 0, -0.25, 0.3 }, Neck = { 20, -50, 0 }, RightArm = { 8, 0, 58 },
		LeftArm = { 30, 0, -52 }, RightLeg = { -30, 0, 8 }, LeftLeg = { 26, 0, -8 },
	} },
	{ 0.45, "Out", { Root = { 6, -6, -2 }, Position = { 0, -0.25, 0.1 }, Neck = { 12, -10, 0 }, RightArm = { 22, 0, 20 }, LeftArm = { 24, 0, -18 } } },
})
-- Lançado: curva para trás com os membros atrasados.
clip("Launched", 0.9, false, {
	{ 0, "Linear", {
		Root = { 34, 0, 0 }, Position = { 0, 0, 0 }, Neck = { 40, 0, 0 }, RightArm = { 40, 0, 30 }, LeftArm = { 40, 0, -30 },
		RightLeg = { 10, 0, 8 }, LeftLeg = { 26, 0, -8 },
	} },
	{ 0.25, "Out", {
		Root = { 78, 0, 0 }, Neck = { 96, 0, 0 }, RightArm = { 128, 0, 34 }, LeftArm = { 116, 0, -40 },
		RightLeg = { 62, 0, 12 }, LeftLeg = { 88, 0, -10 },
	} },
	{ 0.9, "InOut", { Root = { 96, 6, 0 }, RightArm = { 168, 0, 44 }, LeftArm = { 156, 0, -48 }, RightLeg = { 80, 0, 14 }, LeftLeg = { 104, 0, -12 } } },
})

-- Levantar: do chão para o joelho e do joelho para a guarda.
clip("GetUp", 0.40, false, {
	{ 0, "Linear", {
		Root = { -84, 0, 0 }, Position = { 0, -2.3, 0 }, Neck = { -60, 0, 0 }, RightArm = { 20, 0, 34 }, LeftArm = { 20, 0, -34 },
		RightLeg = { -84, 0, 6 }, LeftLeg = { -80, 0, -6 },
	} },
	{ 0.18, "Out", {
		Root = { -44, 0, 0 }, Position = { 0, -1.0, 0 }, Neck = { -14, 0, 0 }, RightArm = { 26, 0, 10 }, LeftArm = { 34, 0, -10 },
		RightLeg = { -76, 0, 8 }, LeftLeg = { 58, 0, -8 },
	} },
	{ 0.40, "InOut", "GUARD" },
})

clip("Jump", 0.35, false, {
	{ 0, "Linear", { Root = { -14, 0, 0 }, Position = { 0, -0.3, 0 }, RightArm = { -30, 0, 14 }, LeftArm = { -30, 0, -14 }, RightLeg = { -30, 0, 4 }, LeftLeg = { 26, 0, -4 }, Neck = { 0, 0, 0 } } },
	{ 0.35, "Out", { Root = { -4, 0, 0 }, Position = { 0, 0, 0 }, RightArm = { 56, 0, 34 }, LeftArm = { 40, 0, -40 }, RightLeg = { -22, 0, 6 }, LeftLeg = { 44, 0, -4 } } },
})
clip("Fall", 0.8, true, {
	{ 0, "Linear", { Root = { -10, 0, 0 }, Position = { 0, 0, 0 }, RightArm = { 24, 0, 74 }, LeftArm = { 24, 0, -74 }, RightLeg = { -28, 0, 8 }, LeftLeg = { 26, 0, -8 }, Neck = { -10, 0, 0 } } },
	{ 0.4, "InOut", { RightArm = { 18, 0, 86 }, LeftArm = { 18, 0, -86 }, RightLeg = { -20, 0, 8 }, LeftLeg = { 18, 0, -8 } } },
	{ 0.8, "InOut", { RightArm = { 24, 0, 74 }, LeftArm = { 24, 0, -74 }, RightLeg = { -28, 0, 8 }, LeftLeg = { 26, 0, -8 } } },
})

-- Respiração em guarda.
clip("Idle", 2.4, true, {
	{ 0, "Linear", "GUARD" },
	{ 1.2, "InOut", { Root = { -8, -26, 0 }, Position = { 0, -0.29, 0 }, RightArm = { 54, 0, -18 }, LeftArm = { 71, 0, 11 }, RightLeg = { -26, 0, 7 }, LeftLeg = { 28, 0, -5 } } },
	{ 2.4, "InOut", "GUARD" },
})

-------------------------------------------------------------------------------
-- Voo
-------------------------------------------------------------------------------

-- Pairar: joelho direito recolhido, braços abertos e soltos, olhar no adversário.
local HOVER: NamedPose = {
	Root = { -7, -16, 0 }, Position = { 0, 0, 0 }, Neck = { -3, 0, 0 }, RightArm = { 34, 0, 24 },
	LeftArm = { 46, 0, -18 }, RightLeg = { 34, 0, 6 }, LeftLeg = { -14, 0, -6 },
}
clip("Hover", 2.6, true, {
	{ 0, "Linear", HOVER },
	{ 1.3, "InOut", {
		Root = { -9, -14, 0 }, Position = { 0, 0.22, 0 }, RightArm = { 28, 0, 31 }, LeftArm = { 40, 0, -25 },
		RightLeg = { 27, 0, 6 }, LeftLeg = { -20, 0, -6 },
	} },
	{ 2.6, "InOut", HOVER },
})

-- Voo rápido: corpo deitado no rumo, braços para trás, cabeça erguida.
local CRUISE: NamedPose = {
	Root = { -66, 0, 0 }, Position = { 0, 0, 0 }, Neck = { -14, 0, 0 }, RightArm = { -74, 0, 16 },
	LeftArm = { -74, 0, -16 }, RightLeg = { -70, 0, 5 }, LeftLeg = { -58, 0, -5 },
}
clip("Cruise", 0.9, true, {
	{ 0, "Linear", CRUISE },
	{ 0.45, "InOut", { Root = { -63, 0, 3 }, RightArm = { -70, 0, 20 }, LeftArm = { -78, 0, -13 }, RightLeg = { -60, 0, 5 }, LeftLeg = { -69, 0, -5 } } },
	{ 0.9, "InOut", CRUISE },
})

-- Decolagem: encolhe e estica para cima.
clip("TakeOff", 0.38, false, {
	{ 0, "Linear", "GUARD" },
	{ 0.07, "Out", {
		Root = { -26, 0, 0 }, Position = { 0, -0.6, 0 }, Neck = { 8, 0, 0 }, RightArm = { -40, 0, 26 },
		LeftArm = { -40, 0, -26 }, RightLeg = { 46, 0, 8 }, LeftLeg = { -40, 0, -8 },
	} },
	{ 0.18, "Snap", {
		Root = { 6, 0, 0 }, Position = { 0, 0.3, 0 }, Neck = { 16, 0, 0 }, RightArm = { -16, 0, 22 },
		LeftArm = { -16, 0, -22 }, RightLeg = { -10, 0, 4 }, LeftLeg = { -22, 0, -4 },
	} },
	{ 0.38, "InOut", HOVER },
})

-- Pouso: absorve no joelho, uma mão perto do chão, e volta à guarda.
clip("Land", 0.34, false, {
	{ 0, "Linear", HOVER },
	{ 0.08, "Out", {
		Root = { -40, -12, 0 }, Position = { 0, -0.95, 0 }, Neck = { 0, 0, 0 }, RightArm = { 18, 0, 10 },
		LeftArm = { -30, 0, -46 }, RightLeg = { 62, 0, 10 }, LeftLeg = { -52, 0, -8 },
	} },
	{ 0.34, "InOut", "GUARD" },
})

-- 1. Direto mergulhado: o corpo inteiro vira uma linha atrás do punho.
clip("M1Air_1", 0.40, false, {
	{ 0, "Linear", HOVER },
	{ 0.06, "Out", { Root = { 6, -52, 0 }, RightArm = { -34, 0, 20 }, LeftArm = { 84, 0, 6 }, RightLeg = { 44, 0, 8 }, LeftLeg = { 10, 0, -6 } } },
	{ 0.13, "Snap", {
		Root = { -44, 40, 0 }, Position = { 0, 0, -0.6 }, Neck = { 4, 0, 0 }, RightArm = { 94, 0, -2 },
		LeftArm = { -46, 0, -24 }, RightLeg = { -56, 0, 6 }, LeftLeg = { -30, 0, -8 },
	} },
	{ 0.21, "Linear", { Root = { -46, 45, 0 }, RightArm = { 92, 0, -5 } } },
	{ 0.40, "InOut", HOVER },
})

-- 2. Joelhada subindo, com os braços puxando para baixo.
clip("M1Air_2", 0.40, false, {
	{ 0, "Linear", HOVER },
	{ 0.06, "Out", { Root = { -20, 18, 0 }, RightArm = { 112, 0, -14 }, LeftArm = { 112, 0, 14 }, RightLeg = { -26, 0, 4 }, LeftLeg = { -48, 0, -4 } } },
	{ 0.13, "Snap", {
		Root = { 26, -22, 0 }, Position = { 0, 0.3, -0.55 }, Neck = { 10, 0, 0 }, RightArm = { 10, 0, 18 },
		LeftArm = { 4, 0, -20 }, RightLeg = { -28, 0, 6 }, LeftLeg = { 112, 0, 4 },
	} },
	{ 0.21, "Linear", { Root = { 28, -26, 0 }, LeftLeg = { 106, 0, 4 } } },
	{ 0.40, "InOut", HOVER },
})

-- 3. Chute lateral com o corpo tombado: sem chão, o quadril abre inteiro.
clip("M1Air_3", 0.40, false, {
	{ 0, "Linear", HOVER },
	{ 0.06, "Out", { Root = { 0, -40, 24 }, RightLeg = { 58, 0, 44 }, LeftLeg = { -10, 0, 8 }, RightArm = { 40, 0, 48 }, LeftArm = { 60, 0, -14 } } },
	{ 0.13, "Snap", {
		Root = { 10, 62, 44 }, Position = { 0, 0.1, -0.5 }, Neck = { 0, 0, 10 }, RightLeg = { 94, 0, 4 },
		LeftLeg = { 12, 0, 34 }, RightArm = { -36, 0, 52 }, LeftArm = { 42, 0, -52 },
	} },
	{ 0.21, "Linear", { Root = { 10, 72, 42 }, RightLeg = { 90, 0, -8 } } },
	{ 0.40, "InOut", HOVER },
})

-- Guarda no ar: antebraços fechados e joelhos recolhidos.
clip("AirBlock", 0.5, true, {
	{ 0, "Linear", {
		Root = { -16, 0, 0 }, Position = { 0, 0, 0 }, Neck = { -12, 0, 0 }, RightArm = { 118, 0, -36 },
		LeftArm = { 108, 0, 36 }, RightLeg = { 58, 0, 8 }, LeftLeg = { 34, 0, -8 },
	} },
})

-- Impactos no ar: sem chão para apoiar, as pernas sobem e o corpo dobra no golpe.
clip("AirHitLeft", 0.45, false, {
	{ 0, "Linear", {
		Root = { -24, 38, 14 }, Position = { 0, 0, 0.4 }, Neck = { 22, 46, 0 }, RightArm = { 62, 0, 48 },
		LeftArm = { 44, 0, -62 }, RightLeg = { 62, 0, 12 }, LeftLeg = { 40, 0, -14 },
	} },
	{ 0.45, "Out", {
		Root = { 8, 10, 5 }, Position = { 0, 0, 0.1 }, Neck = { 14, 10, 0 }, RightArm = { 30, 0, 34 },
		LeftArm = { 22, 0, -38 }, RightLeg = { 30, 0, 8 }, LeftLeg = { -4, 0, -8 },
	} },
})
clip("AirHitRight", 0.45, false, {
	{ 0, "Linear", {
		Root = { -22, -40, -14 }, Position = { 0, 0, 0.4 }, Neck = { 20, -48, 0 }, RightArm = { 44, 0, 62 },
		LeftArm = { 62, 0, -48 }, RightLeg = { 38, 0, 14 }, LeftLeg = { 60, 0, -12 },
	} },
	{ 0.45, "Out", {
		Root = { 8, -10, -5 }, Position = { 0, 0, 0.1 }, Neck = { 14, -10, 0 }, RightArm = { 22, 0, 38 },
		LeftArm = { 30, 0, -34 }, RightLeg = { -4, 0, 8 }, LeftLeg = { 30, 0, -8 },
	} },
})

addInstinctiveWarrior(clip :: any)
addProudPrince(clip :: any)
addUntamedFury(clip :: any)

local Locomotion = {}

local cruise = PoseMath.newPose()

-- Mistura pairar e voo rápido conforme a velocidade vista pelo corpo; de lado e
-- para trás ele só se inclina, sem deitar.
function Locomotion.fly(relative: Vector3, now: number, out: PoseMath.Pose)
	PoseMath.sample(Clips.Hover, now, out)
	PoseMath.sample(Clips.Cruise, now, cruise)
	local ahead = math.clamp((-relative.Z - 8) / 26, 0, 1)
	PoseMath.blend(out, cruise, ahead)
	out[1] += 16 * math.clamp(relative.Z / 40, 0, 1)
	out[3] -= 24 * math.clamp(relative.X / 40, -1, 1)
end

-- Passada procedural: a fase avança com a distância percorrida, então o pé não
-- desliza em nenhuma velocidade. run vai de 0 (caminhada) a 1 (corrida).
function Locomotion.stride(phase: number, run: number, out: PoseMath.Pose)
	local swing = math.sin(phase)
	local double = math.cos(phase * 2)
	local legs = 26 + 30 * run
	local arms = 20 + 44 * run
	out[1] = -4 - 16 * run
	out[2] = swing * (5 + 7 * run)
	out[3] = 0
	out[4] = 0
	out[5] = -0.1 - 0.16 * run + double * (0.06 + 0.10 * run)
	out[6] = 0
	out[7], out[8], out[9] = -2, 0, 0
	out[10], out[11], out[12] = -swing * arms + 12 * run, 0, 7 + 5 * run
	out[13], out[14], out[15] = swing * arms + 12 * run, 0, -7 - 5 * run
	out[16], out[17], out[18] = swing * legs, 0, 1
	out[19], out[20], out[21] = -swing * legs, 0, -1
end

return { clips = Clips, stride = Locomotion.stride, fly = Locomotion.fly }
