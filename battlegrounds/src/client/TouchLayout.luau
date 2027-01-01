--!strict
-- Onde fica cada botão de toque: o lugar padrão do aparelho ou o que o jogador escolheu.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Device = require(script.Parent.Device)
local Screen = require(script.Parent.Screen)
local Settings = require(script.Parent.Settings)
local Theme = require(script.Parent.Theme)
local TouchButton = require(script.Parent.TouchButton)

type Spot = { x: number, y: number, scale: number }

local TouchLayout = {}

-- Canto de cima do botão até o canto inferior direito da tela. Em tablets o pulo do
-- Roblox é maior e fica mais alto.
local DEFAULTS: { [string]: { small: Vector2, large: Vector2 } } = {
	Basic = { small = Vector2.new(-150, -90), large = Vector2.new(-240, -150) },
	Block = { small = Vector2.new(-215, -60), large = Vector2.new(-310, -115) },
	Dash = { small = Vector2.new(-150, -155), large = Vector2.new(-240, -220) },
	Flight = { small = Vector2.new(-215, -125), large = Vector2.new(-310, -185) },
	Ability1 = { small = Vector2.new(-345, -125), large = Vector2.new(-450, -185) },
	Ability2 = { small = Vector2.new(-280, -125), large = Vector2.new(-380, -185) },
	Ability3 = { small = Vector2.new(-345, -60), large = Vector2.new(-450, -115) },
	Ability4 = { small = Vector2.new(-280, -60), large = Vector2.new(-380, -115) },
	Ultimate = { small = Vector2.new(-280, -190), large = Vector2.new(-380, -255) },
	LockOn = { small = Vector2.new(-215, -190), large = Vector2.new(-310, -255) },
	Descend = { small = Vector2.new(-85, -155), large = Vector2.new(-138, -275) },
}

local tracked: { [string]: TouchButton.Face } = {}
local screens: { [ScreenGui]: boolean } = {} -- valor: só existe no toque?
local isVisible = true

-- Centro do botão e tamanho. Sem "chosen", o padrão do aparelho.
function TouchLayout.place(id: string, chosen: Spot?): (UDim2, number)
	if chosen then
		return UDim2.fromScale(chosen.x, chosen.y), chosen.scale
	end
	local default = if Screen.isSmall() then DEFAULTS[id].small else DEFAULTS[id].large
	-- Pixels inteiros, para cima e para a esquerda: o arredondamento não encosta no pulo.
	local half = math.floor(TouchButton.SIZE / 2)
	return UDim2.new(1, default.X + half, 1, default.Y + half), 1
end

local function apply(id: string, face: TouchButton.Face)
	local position, scale = TouchLayout.place(id, Settings.get().buttons[id])
	face.button.Position = position
	TouchButton.resize(face, scale)
end

-- Mantém o botão no lugar certo enquanto ele existir.
function TouchLayout.track(id: string, face: TouchButton.Face)
	tracked[id] = face
	apply(id, face)
end

function TouchLayout.untrack(id: string)
	tracked[id] = nil
end

local function refreshScreens()
	for screen, touchOnly in screens do
		if screen.Parent then
			screen.Enabled = isVisible and (not touchOnly or Device.isTouch())
		else
			screens[screen] = nil
		end
	end
end

-- Tela de botões que some junto com as outras quando o menu abre.
function TouchLayout.screen(name: string, touchOnly: boolean): ScreenGui
	local screen = Theme.screen(name, 0)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	screens[screen] = touchOnly
	refreshScreens()
	return screen
end

function TouchLayout.setVisible(visible: boolean)
	isVisible = visible
	refreshScreens()
end

function TouchLayout.start()
	local function refresh()
		for id, face in tracked do
			apply(id, face)
		end
	end
	Settings.onChange(refresh)
	Device.onChange(refreshScreens)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
end

return TouchLayout
