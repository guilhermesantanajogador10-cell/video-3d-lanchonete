--!strict
-- Botões que só existem durante o voo: Lock-on, em qualquer aparelho, e Descer,
-- no toque. Eles são criados ao decolar e DESTRUÍDOS ao pousar, não escondidos.
-- Visual provisório; a HUD final é da Fase 5.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Screen = require(script.Parent.Parent.Screen)

export type Actions = { lock: () -> (), descend: (held: boolean) -> () }

local FlightHud = {}

local SIZE = 55
local IDLE = Color3.fromRGB(20, 24, 34)
local ACTIVE = Color3.fromRGB(196, 62, 62)
local WHITE = Color3.new(1, 1, 1)

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local lockButton: TextButton? = nil
local marker: BillboardGui? = nil
local held: InputObject? = nil -- o toque que está segurando Descer
local released: RBXScriptConnection? = nil

local function round(target: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = target
end

local function makeButton(name: string, text: string, position: UDim2, parent: Instance): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = text
	button.Size = UDim2.fromOffset(SIZE, SIZE)
	button.Position = position
	button.BackgroundColor3 = IDLE
	button.BackgroundTransparency = 0.35
	button.TextColor3 = WHITE
	button.TextSize = 13
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = parent
	round(button)
	return button
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

function FlightHud.show(actions: Actions)
	if gui then
		return
	end
	local small = Screen.isSmall()
	local screen = Instance.new("ScreenGui")
	screen.Name = "FlightHud"
	screen.ResetOnSpawn = false
	screen.Parent = player:WaitForChild("PlayerGui")
	gui = screen

	local lock = makeButton(
		"LockOn",
		"Lock-on",
		if small then UDim2.new(1, -215, 1, -190) else UDim2.new(1, -310, 1, -255),
		screen
	)
	lock.Activated:Connect(function()
		actions.lock()
	end)
	lockButton = lock

	if UserInputService.TouchEnabled then
		local descend = makeButton(
			"Descend",
			"Descer",
			if small then UDim2.new(1, -85, 1, -155) else UDim2.new(1, -138, 1, -275),
			screen
		)
		descend.InputBegan:Connect(function(input)
			if isPress(input) and not held then
				held = input
				actions.descend(true)
			end
		end)
		-- O dedo pode deslizar para fora antes de levantar, e aí o botão não avisa.
		released = UserInputService.InputEnded:Connect(function(input)
			if held and (input == held or input.UserInputType == Enum.UserInputType.MouseButton1) then
				held = nil
				actions.descend(false)
			end
		end)
	end
end

-- Losango sobre quem está travado; nil tira a marca.
function FlightHud.mark(target: BasePart?)
	if marker then
		marker:Destroy()
		marker = nil
	end
	local lock = lockButton
	if not lock then
		return
	end
	lock.Text = if target then "Soltar" else "Lock-on"
	lock.BackgroundColor3 = if target then ACTIVE else IDLE
	if target then
		local board = Instance.new("BillboardGui")
		board.Name = "LockMarker"
		board.Adornee = target
		board.AlwaysOnTop = true
		board.Size = UDim2.fromOffset(30, 30)
		local diamond = Instance.new("Frame")
		diamond.AnchorPoint = Vector2.new(0.5, 0.5)
		diamond.Position = UDim2.fromScale(0.5, 0.5)
		diamond.Size = UDim2.fromOffset(19, 19)
		diamond.Rotation = 45
		diamond.BackgroundTransparency = 1
		diamond.Parent = board
		local stroke = Instance.new("UIStroke")
		stroke.Color = ACTIVE
		stroke.Thickness = 2.5
		stroke.Parent = diamond
		board.ResetOnSpawn = false
		board.Parent = player:WaitForChild("PlayerGui")
		marker = board
	end
end

function FlightHud.hide()
	FlightHud.mark(nil)
	if released then
		released:Disconnect()
		released = nil
		held = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
		lockButton = nil
	end
end

return FlightHud
