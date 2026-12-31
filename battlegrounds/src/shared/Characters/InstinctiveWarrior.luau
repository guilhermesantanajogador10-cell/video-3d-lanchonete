--!strict
-- Guerreiro Instintivo — configuração individual.
-- Fase 1: combate básico. As oito habilidades (nomes em Roster) entram na Fase 2.

local Types = require(script.Parent.Parent.Types)
local Basics = require(script.Parent.Basics)

local kit: Types.Kit = {
	id = "InstinctiveWarrior",
	maxHealth = 100,
	basics = Basics.build({
		prefix = "InstinctiveWarrior",
		damageScale = 1,
		reachBonus = 0,
	}),
	abilities = {},
	ultimate = {},
}

return kit
