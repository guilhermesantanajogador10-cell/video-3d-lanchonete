--!strict
-- Botões de toque das quatro habilidades e da Ultimate. São provisórios: a HUD
-- final e personalizável é da Fase 5. Não usam o ContextActionService porque ele
-- aceita no máximo sete botões na tela.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Roster = require(ReplicatedStorage.Shared.Characters.Roster)
local LocalFighter = require(script.Parent.Parent.LocalFighter)
local Screen = require(script.Parent.Parent.Screen)
local TouchButton = require(script.Parent.Parent.TouchButton)

export type Actions = { ability: (slot: number) -> (), ultimate: () -> () }

local AbilityHud = {}

local READY = Color3.fromRGB(38, 104, 196)
local ACTIVE = Color3.fromRGB(196, 140, 38)

-- Distância até o canto inferior direito. Um bloco de 2 x 2 com a Ultimate acima,
-- à esquerda dos botões de golpe, defesa e voo.
type Spot = { small: UDim2, large: UDim2 }
local ABILITY_SPOTS: { Spot } = {
	{ small = UDim2.new(1, -345, 1, -125), large = UDim2.new(1, -450, 1, -185) },
	{ small = UDim2.new(1, -280, 1, -125), large = UDim2.new(1, -380, 1, -185) },
	{ small = UDim2.new(1, -345, 1, -60), large = UDim2.new(1, -450, 1, -115) },
	{ small = UDim2.new(1, -280, 1, -60), large = UDim2.new(1, -380, 1, -115) },
}
local ULTIMATE_SPOT: Spot = { small = UDim2.new(1, -280, 1, -190), large = UDim2.new(1, -380, 1, -255) }

local function namesFor(model: Model, isUltimate: boolean): { string }
	local kit = model:GetAttribute("Kit")
	for _, entry in Roster do
		if entry.id == kit then
			return if isUltimate then entry.ultimate else entry.normal
		end
	end
	return { "1", "2", "3", "4" }
end

function AbilityHud.start(actions: Actions)
	if not UserInputService.TouchEnabled then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "AbilityHud"
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function add(name: string, spot: Spot, press: () -> ()): TextButton
		local button = TouchButton.new(name, "", spot.small, screen)
		button.TextSize = 11
		button.InputBegan:Connect(function(input)
			if TouchButton.isPress(input) then
				press()
			end
		end)
		return button
	end
	local abilities: { TextButton } = {}
	for slot, spot in ABILITY_SPOTS do
		abilities[slot] = add(`Ability{slot}`, spot, function()
			actions.ability(slot)
		end)
	end
	local ultimate = add("Ultimate", ULTIMATE_SPOT, function()
		actions.ultimate()
	end)

	local function place()
		local small = Screen.isSmall()
		for slot, spot in ABILITY_SPOTS do
			abilities[slot].Position = if small then spot.small else spot.large
		end
		ultimate.Position = if small then ULTIMATE_SPOT.small else ULTIMATE_SPOT.large
	end
	place()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end

	local watching: { RBXScriptConnection } = {}
	LocalFighter.onDespawn(function()
		for _, connection in watching do
			connection:Disconnect()
		end
		table.clear(watching)
	end)
	LocalFighter.onSpawn(function(body)
		local model = body.model
		local function refresh()
			local isUltimate = ((model:GetAttribute("UltimateEnds") :: number?) or 0) > 0
			local meter = (model:GetAttribute("Meter") :: number?) or 0
			for slot, name in namesFor(model, isUltimate) do
				abilities[slot].Text = (string.gsub(name, " ", "\n"))
				abilities[slot].BackgroundColor3 = if isUltimate then ACTIVE else TouchButton.IDLE
			end
			local isReady = meter >= Config.Meter.Max
			ultimate.Text = if isUltimate then "Ultimate\nativa" else `Ultimate\n{math.floor(meter)}%`
			ultimate.BackgroundColor3 = if isUltimate then ACTIVE elseif isReady then READY else TouchButton.IDLE
		end
		for _, attribute in { "UltimateEnds", "Meter" } do
			table.insert(watching, model:GetAttributeChangedSignal(attribute):Connect(refresh))
		end
		refresh()
	end)
end

return AbilityHud
