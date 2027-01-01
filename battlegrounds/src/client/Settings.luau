--!strict
-- Preferências neste aparelho: aplica na hora, avisa quem depende delas e manda ao
-- servidor quando o jogador para de mexer.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kits = require(ReplicatedStorage.Shared.Characters.Kits)
local Preferences = require(ReplicatedStorage.Shared.Interface.Preferences)
local Net = require(ReplicatedStorage.Shared.Network.Net)

export type Preferences = Preferences.Preferences

local Settings = {}

local SEND_DELAY = 0.6

-- Os gráficos são guardados à parte no toque: o que o computador aguenta não serve ao celular.
Settings.QUALITY = if UserInputService.TouchEnabled then "touchQuality" else "quality"
Settings.SHADOWS = if UserInputService.TouchEnabled then "touchShadows" else "shadows"

local player = Players.LocalPlayer
local current = Preferences.sanitize(nil)
local listeners: { (Preferences) -> () } = {}
local edits = 0
local edited: { [string]: boolean } = {} -- campos mudados nesta partida
local unsent: { [string]: any } = {}

local function apply()
	local values = current :: any
	player:SetAttribute("EffectsQuality", values[Settings.QUALITY])
	player:SetAttribute("ShakeScale", current.shake)
	player:SetAttribute("ImpactFrames", current.flashes)
	Lighting.GlobalShadows = values[Settings.SHADOWS]
	for _, listener in listeners do
		listener(current)
	end
end

function Settings.get(): Preferences
	return current
end

-- Chama na hora e a cada mudança.
function Settings.onChange(listener: (Preferences) -> ())
	table.insert(listeners, listener)
	listener(current)
end

-- Troca só os campos informados, e manda só eles: o salvo pode ainda nem ter chegado.
function Settings.set(change: { [string]: any })
	current = Preferences.merge(current, change)
	for key in change do
		edited[key] = true
		unsent[key] = (current :: any)[key]
	end
	apply()
	edits += 1
	local edit = edits
	task.delay(SEND_DELAY, function()
		if edit == edits then
			Net.get("Settings"):FireServer(unsent)
			unsent = {}
		end
	end)
end

function Settings.start()
	current.character = Kits.DEFAULT
	apply()
	Net.get("Settings").OnClientEvent:Connect(function(saved: unknown)
		-- O que o jogador já mudou nesta partida vale mais que o salvo.
		local mine: { [string]: any } = {}
		for key in edited do
			mine[key] = (current :: any)[key]
		end
		current = Preferences.merge(Preferences.sanitize(saved), mine)
		apply()
	end)
end

return Settings
