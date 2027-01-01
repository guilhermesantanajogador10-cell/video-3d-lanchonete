--!strict
-- Registro dos kits jogáveis e índice numérico dos golpes.
-- A rede envia o número, não o nome: dois bytes em vez de uma string.

local Types = require(script.Parent.Parent.Types)

local kits: { Types.Kit } = {
	require(script.Parent.InstinctiveWarrior) :: Types.Kit,
	require(script.Parent.ProudPrince) :: Types.Kit,
	require(script.Parent.UntamedFury) :: Types.Kit,
}

local Kits = {}

Kits.DEFAULT = "InstinctiveWarrior"

local byId: { [string]: Types.Kit } = {}
local attacks: { Types.AttackSpec } = {}
local numberOf: { [string]: number } = {}

local function register(attack: Types.AttackSpec)
	assert(numberOf[attack.id] == nil, `golpe repetido: {attack.id}`)
	table.insert(attacks, attack)
	numberOf[attack.id] = #attacks
	if attack.counter then
		register(attack.counter.answer)
	end
end

-- Ordem fixa: servidor e cliente chegam aos mesmos números.
for _, kit in kits do
	assert(byId[kit.id] == nil, `kit repetido: {kit.id}`)
	assert(#kit.basics.chain == 4, `{kit.id}: a sequência de M1 tem quatro golpes`)
	byId[kit.id] = kit
	for _, attack in kit.basics.chain do
		register(attack)
	end
	assert(#kit.basics.air == 3, `{kit.id}: a sequência em voo tem três golpes e o downslam`)
	for _, attack in kit.basics.air do
		register(attack)
	end
	register(kit.basics.uppercut)
	register(kit.basics.downslam)
	for slot = 1, 4 do
		if kit.abilities[slot] then
			register(kit.abilities[slot])
		end
	end
	for slot = 1, 4 do
		if kit.ultimate[slot] then
			register(kit.ultimate[slot])
		end
	end
end

function Kits.get(id: string): Types.Kit
	return assert(byId[id], `kit desconhecido: {id}`)
end

-- O personagem já pode ser jogado?
function Kits.has(id: string): boolean
	return byId[id] ~= nil
end

function Kits.all(): { Types.Kit }
	return kits
end

function Kits.attackNumber(attack: Types.AttackSpec): number
	return numberOf[attack.id]
end

function Kits.attackFromNumber(number: number): Types.AttackSpec?
	return attacks[number]
end

return Kits
