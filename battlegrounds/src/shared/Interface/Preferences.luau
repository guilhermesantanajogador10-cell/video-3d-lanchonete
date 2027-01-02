--!strict
-- Preferências do jogador: gráficos, conforto, personagem e botões de toque.
-- "sanitize" aceita qualquer coisa e devolve sempre um conjunto completo e válido. O
-- servidor a usa no que vem do cliente e do DataStore; o cliente, no que vem do servidor.

-- Centro do botão em fração da tela (0 a 1) e tamanho em relação ao padrão.
export type Spot = { x: number, y: number, scale: number }

export type Preferences = {
	quality: number, -- 1 baixa, 2 média, 3 alta
	shadows: boolean,
	touchQuality: number, -- os mesmos dois, para aparelhos de toque
	touchShadows: boolean,
	shake: number, -- 0 a 1
	flashes: boolean,
	stats: boolean, -- FPS e ping
	character: string,
	buttons: { [string]: Spot }, -- só os que o jogador mudou
}

export type Change = { [string]: any } -- só alguns campos

local Preferences = {}

Preferences.MIN_SCALE = 0.8
Preferences.MAX_SCALE = 1.6

Preferences.BUTTONS = table.freeze({
	"Basic",
	"Block",
	"Dash",
	"Flight",
	"Ability1",
	"Ability2",
	"Ability3",
	"Ability4",
	"Ultimate",
	"LockOn",
	"Descend",
})

local MAX_ID = 40 -- letras no nome do personagem

-- NaN não passa: ele falha nas duas comparações.
local function number(value: unknown, low: number, high: number, default: number): number
	if type(value) == "number" and value >= low and value <= high then
		return value
	end
	return default
end

local function boolean(value: unknown, default: boolean): boolean
	return if type(value) == "boolean" then value else default
end

local function spot(value: unknown): Spot?
	if type(value) ~= "table" then
		return nil
	end
	local raw = value :: { [string]: unknown }
	local x, y = number(raw.x, 0, 1, -1), number(raw.y, 0, 1, -1)
	if x < 0 or y < 0 then
		return nil
	end
	return { x = x, y = y, scale = number(raw.scale, Preferences.MIN_SCALE, Preferences.MAX_SCALE, 1) }
end

function Preferences.sanitize(value: unknown): Preferences
	local raw: { [string]: unknown } = if type(value) == "table" then value :: any else {}
	local buttons: { [string]: Spot } = {}
	if type(raw.buttons) == "table" then
		for _, id in Preferences.BUTTONS do
			buttons[id] = spot((raw.buttons :: any)[id]) :: any
		end
	end
	local character = raw.character
	return {
		quality = math.round(number(raw.quality, 1, 3, 3)),
		shadows = boolean(raw.shadows, true),
		touchQuality = math.round(number(raw.touchQuality, 1, 3, 2)),
		touchShadows = boolean(raw.touchShadows, false), -- centenas de peças do mapa têm sombra
		shake = number(raw.shake, 0, 1, 1),
		flashes = boolean(raw.flashes, true),
		stats = boolean(raw.stats, true),
		character = if type(character) == "string" and #character <= MAX_ID then character else "",
		buttons = buttons,
	}
end

-- Só os campos conhecidos que vieram em "value", já válidos.
function Preferences.change(value: unknown): Change
	local result: Change = {}
	if type(value) == "table" then
		for key, item in Preferences.sanitize(value) :: any do
			if (value :: any)[key] ~= nil then
				result[key] = item
			end
		end
	end
	return result
end

function Preferences.merge(base: Preferences, value: unknown): Preferences
	local merged = table.clone(base) :: any
	for key, item in Preferences.change(value) do
		merged[key] = item
	end
	return merged
end

return table.freeze(Preferences)
