--!strict
-- Elenco definido no briefing: três personagens, 4 habilidades normais + 4 de
-- Ultimate cada, com os nomes aprovados. Este arquivo é a lista de referência;
-- os testes conferem que nenhum kit implementado troca nome, ordem ou quantidade.
--
-- "phase" é a fase do roteiro em que o kit entra no jogo.

export type RosterEntry = {
	id: string,
	phase: number,
	normal: { string },
	ultimateName: string,
	ultimate: { string },
}

local Roster: { RosterEntry } = {
	{
		id = "InstinctiveWarrior",
		phase = 2,
		normal = { "Impact Rush", "Rising Strike", "Phantom Step", "Blue Burst" },
		ultimateName = "Instinto Divino",
		ultimate = { "Dragon Impact", "Divine Counter", "Limitless Rush", "Supreme Wave" },
	},
	{
		id = "ProudPrince",
		phase = 7,
		normal = { "Royal Assault", "Bullet Storm", "Crushing Drop", "Purple Cannon" },
		ultimateName = "Orgulho Absoluto",
		ultimate = { "Final Judgment", "Royal Explosion", "Destruction Sphere", "Ultimate Flash" },
	},
	{
		id = "UntamedFury",
		phase = 7,
		normal = { "Savage Grip", "Wild Rush", "Ground Breaker", "Emerald Burst" },
		ultimateName = "Fúria Lendária",
		ultimate = { "Primal Rampage", "Giant Crusher", "Omega Roar", "Emerald Catastrophe" },
	},
}

return table.freeze(Roster)
