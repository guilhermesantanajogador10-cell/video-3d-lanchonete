--!strict
-- Entradas do jogador na rede: (tipo, argumento).
-- decode trata tudo que chega como hostil e devolve nil ao menor desvio.
-- O cliente nunca informa alvo, dano, posição nem se está no ar.

local Types = require(script.Parent.Parent.Types)

type Intent = Types.Intent

local KIND = table.freeze({ Basic = 1, Ability = 2, Dash = 3, Block = 4, Ultimate = 5, Flight = 6 })
local DIRECTIONS: { Types.DashDirection } = { "Front", "Back", "Left", "Right" }

local IntentCodec = {}

function IntentCodec.directionNumber(direction: Types.DashDirection): number
	return table.find(DIRECTIONS, direction) :: number
end

function IntentCodec.directionFromNumber(number: number): Types.DashDirection?
	return DIRECTIONS[number]
end

function IntentCodec.encode(intent: Intent): (number, any)
	if intent.kind == "Basic" then
		return KIND.Basic, intent.jumpHeld
	elseif intent.kind == "Ability" then
		return KIND.Ability, intent.slot
	elseif intent.kind == "Dash" then
		return KIND.Dash, IntentCodec.directionNumber(intent.direction)
	elseif intent.kind == "Block" then
		return KIND.Block, intent.held
	elseif intent.kind == "Flight" then
		return KIND.Flight, intent.on
	end
	return KIND.Ultimate, nil
end

local function smallInteger(value: unknown, max: number): number?
	-- NaN falha em value == floor(value); infinito falha no teto.
	if typeof(value) == "number" and value >= 1 and value <= max and value == math.floor(value) then
		return value
	end
	return nil
end

function IntentCodec.decode(kind: unknown, argument: unknown): Intent?
	if kind == KIND.Basic then
		if typeof(argument) == "boolean" then
			-- "airborne" é preenchido pelo servidor com o que ele mesmo mede.
			return { kind = "Basic", jumpHeld = argument, airborne = false }
		end
	elseif kind == KIND.Ability then
		local slot = smallInteger(argument, 4)
		if slot then
			return { kind = "Ability", slot = slot }
		end
	elseif kind == KIND.Dash then
		local number = smallInteger(argument, #DIRECTIONS)
		if number then
			return { kind = "Dash", direction = DIRECTIONS[number] }
		end
	elseif kind == KIND.Block then
		if typeof(argument) == "boolean" then
			return { kind = "Block", held = argument }
		end
	elseif kind == KIND.Ultimate then
		return { kind = "Ultimate" }
	elseif kind == KIND.Flight then
		if typeof(argument) == "boolean" then
			return { kind = "Flight", on = argument }
		end
	end
	return nil
end

return IntentCodec
