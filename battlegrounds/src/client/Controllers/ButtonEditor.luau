--!strict
-- Tela de mover e redimensionar os botões de toque. Mexe em cópias: os botões de verdade
-- ficam escondidos, e nada vale até tocar em "Pronto".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Preferences = require(ReplicatedStorage.Shared.Interface.Preferences)
local FighterView = require(script.Parent.Parent.FighterView)
local Settings = require(script.Parent.Parent.Settings)
local Theme = require(script.Parent.Parent.Theme)
local TouchButton = require(script.Parent.Parent.TouchButton)
local TouchLayout = require(script.Parent.Parent.TouchLayout)

local ButtonEditor = {}

local STEP = 0.1
local BAR_BOTTOM = 52 -- um botão embaixo da barra não poderia mais ser pego
local TITLES: { [string]: string } = {
	Basic = "Golpe",
	Block = "Defesa",
	Dash = "Dash",
	Flight = "Voar",
	Ultimate = "Ultimate",
	LockOn = "Lock-on",
	Descend = "Descer",
}

local screen: ScreenGui? = nil
local connections: { RBXScriptConnection } = {}

local function titleOf(id: string): string
	local slot = tonumber(string.match(id, "^Ability(%d)$"))
	if slot then
		return FighterView.roster(Settings.get().character).normal[slot]
	end
	return TITLES[id]
end

function ButtonEditor.isOpen(): boolean
	return screen ~= nil
end

function ButtonEditor.close()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if screen then
		screen:Destroy()
		screen = nil
	end
end

function ButtonEditor.open(onDone: () -> ())
	ButtonEditor.close()
	local gui = Theme.screen("ButtonEditor", 20)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	screen = gui

	local shade = Theme.block("Shade", Theme.INK, 0.4, gui)
	shade.Size = UDim2.fromScale(1, 1)
	shade.Active = true -- segura os toques que iriam para o jogo

	local draft = table.clone(Settings.get().buttons)
	local faces: { [string]: TouchButton.Face } = {}
	local selected = "Basic"
	local chosenLabel: TextLabel

	local function refresh()
		for id, face in faces do
			local position, scale = TouchLayout.place(id, draft[id])
			face.button.Position = position
			TouchButton.resize(face, scale)
			TouchButton.show(face, nil, id == selected, "")
		end
		chosenLabel.Text = titleOf(selected)
	end

	-- Muda o botão sem deixá-lo sair da tela. "center" em pixels.
	local function put(id: string, center: Vector2, scale: number)
		local area = gui.AbsoluteSize
		local size = math.clamp(scale, Preferences.MIN_SCALE, Preferences.MAX_SCALE)
		local half = TouchButton.SIZE * size / 2
		local top = BAR_BOTTOM + half
		draft[id] = {
			x = math.clamp(center.X, half, math.max(half, area.X - half)) / area.X,
			y = math.clamp(center.Y, top, math.max(top, area.Y - half)) / area.Y,
			scale = size,
		}
		refresh()
	end

	local function read(id: string): (Vector2, number)
		local position, scale = TouchLayout.place(id, draft[id])
		local area = gui.AbsoluteSize
		return Vector2.new(
			position.X.Scale * area.X + position.X.Offset,
			position.Y.Scale * area.Y + position.Y.Offset
		),
			scale
	end

	-- Um dedo por vez.
	local drag: { id: string, input: InputObject, from: Vector2, center: Vector2 }? = nil
	for _, id in Preferences.BUTTONS do
		local face = TouchButton.new(id, (string.gsub(titleOf(id), " ", "\n")), gui)
		TouchButton.tint(face, Theme.energy(Settings.get().character))
		face.button.InputBegan:Connect(function(input)
			if TouchButton.isPress(input) and not drag then
				selected = id
				drag = {
					id = id,
					input = input,
					from = Vector2.new(input.Position.X, input.Position.Y),
					center = (read(id)),
				}
				refresh()
			end
		end)
		faces[id] = face
	end
	table.insert(
		connections,
		UserInputService.InputChanged:Connect(function(input)
			if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
				local moved = Vector2.new(input.Position.X, input.Position.Y) - drag.from
				local _, scale = read(drag.id)
				put(drag.id, drag.center + moved, scale)
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input)
			if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then
				drag = nil
			end
		end)
	)

	local bar = Theme.block("Bar", Theme.INK, 0.05, gui)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 6)
	bar.Size = UDim2.fromOffset(430, 44)
	bar.ZIndex = 3
	local function add(name: string, text: string, x: number, width: number, run: () -> ())
		local button = Theme.button(name, text, 17, bar)
		button.Position = UDim2.fromOffset(x, 0)
		button.Size = UDim2.new(0, width, 1, 0)
		button.Activated:Connect(function()
			run()
		end)
	end
	local function resize(step: number)
		local center, scale = read(selected)
		put(selected, center, scale + step)
	end
	add("Smaller", "−", 0, 44, function()
		resize(-STEP)
	end)
	chosenLabel = Theme.label("Chosen", "", 17, bar)
	chosenLabel.Position = UDim2.fromOffset(46, 0)
	chosenLabel.Size = UDim2.new(0, 118, 1, 0)
	chosenLabel.TextXAlignment = Enum.TextXAlignment.Center
	add("Bigger", "+", 166, 44, function()
		resize(STEP)
	end)
	add("Reset", "Restaurar", 220, 100, function()
		draft = {}
		refresh()
	end)
	add("Done", "Pronto", 330, 100, function()
		Settings.set({ buttons = draft })
		ButtonEditor.close()
		onDone()
	end)
	local note = Theme.label("Note", "Arraste para mover. Lock-on e Descer só aparecem durante o voo.", 15, gui)
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.Position = UDim2.new(0.5, 0, 0, 54)
	note.Size = UDim2.fromOffset(430, 20)
	note.TextXAlignment = Enum.TextXAlignment.Center
	refresh()
end

return ButtonEditor
