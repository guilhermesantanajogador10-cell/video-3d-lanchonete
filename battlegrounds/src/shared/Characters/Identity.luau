--!strict
-- CAMADA DE IDENTIDADE — única parte do projeto ligada a nome e aparência.
--
-- Nada de combate lê este arquivo. Os valores atuais são recursos provisórios
-- originais: os títulos criados no briefing e um corpo neutro de blocos.

export type Identity = {
	displayName: string,
	palette: { skin: Color3, primary: Color3, secondary: Color3, energy: Color3 },
}

local Identity: { [string]: Identity } = {
	InstinctiveWarrior = {
		displayName = "Guerreiro Instintivo",
		palette = {
			skin = Color3.fromRGB(196, 164, 140),
			primary = Color3.fromRGB(58, 66, 82),
			secondary = Color3.fromRGB(176, 186, 198),
			energy = Color3.fromRGB(150, 214, 255),
		},
	},
	ProudPrince = {
		displayName = "Príncipe Orgulhoso",
		palette = {
			skin = Color3.fromRGB(196, 164, 140),
			primary = Color3.fromRGB(74, 58, 82),
			secondary = Color3.fromRGB(176, 186, 198),
			energy = Color3.fromRGB(190, 140, 255),
		},
	},
	UntamedFury = {
		displayName = "Fúria Incontrolável",
		palette = {
			skin = Color3.fromRGB(196, 164, 140),
			primary = Color3.fromRGB(58, 78, 66),
			secondary = Color3.fromRGB(176, 186, 198),
			energy = Color3.fromRGB(130, 255, 160),
		},
	},
}

return Identity
