--!strict
-- Menu lateral: personagem, ajustes e controles. Enquanto está aberto, o InputController
-- não deixa nenhum golpe sair; o personagem continua no mundo e pode apanhar.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Identity = require(Shared.Characters.Identity)
local Kits = require(Shared.Characters.Kits)
local Roster = require(Shared.Characters.Roster)
local Device = require(script.Parent.Parent.Device)
local LocalFighter = require(script.Parent.Parent.LocalFighter)
local Settings = require(script.Parent.Parent.Settings)
local Theme = require(script.Parent.Parent.Theme)
local TouchLayout = require(script.Parent.Parent.TouchLayout)
local ButtonEditor = require(script.Parent.ButtonEditor)

local Menu = {}

local WIDTH = 384
local TAB_HEIGHT = 46
local ROW_HEIGHT = 44

type Option = { text: string, value: any }

local KEYS: { [string]: { { string } } } = {
	Keyboard = {
		{ "Golpe", "Botão esquerdo" },
		{ "Defesa", "F" },
		{ "Dash", "Q" },
		{ "Habilidades", "1  2  3  4" },
		{ "Ultimate", "G" },
		{ "Voar", "V" },
		{ "Subir / Descer", "Espaço / Ctrl ou C" },
		{ "Lock-on, em voo", "T" },
		{ "Menu", "M" },
	},
	Gamepad = {
		{ "Golpe", "R2" },
		{ "Defesa", "L2" },
		{ "Dash", "B" },
		{ "Habilidades", "X  Y  L1  R1" },
		{ "Ultimate", "Direcional ↑" },
		{ "Voar", "Direcional ↓" },
		{ "Subir / Descer", "A / L3" },
		{ "Lock-on, em voo", "R3" },
		{ "Menu", "Direcional →" },
	},
}

local screen: ScreenGui
local content: ScrollingFrame
local closeButton: TextButton
local tabs: { { button: TextButton, mark: Frame, build: () -> () } } = {}
local currentTab = 1
local onOpen: () -> ()

local showTab: (index: number) -> ()

local function rowFrame(name: string, height: number): Frame
	local row = Theme.block(name, Theme.BONE, 1, content)
	row.Size = UDim2.new(1, 0, 0, height)
	row.LayoutOrder = #content:GetChildren()
	return row
end

-- Rótulo à esquerda e as opções à direita; a escolhida fica cheia.
local function choice(name: string, text: string, options: { Option }, current: any, pick: (value: any) -> ())
	local row = rowFrame(name, ROW_HEIGHT)
	local label = Theme.label("Label", text, 17, row)
	label.Size = UDim2.new(0.42, 0, 1, 0)
	local width = 0.58 / #options
	for index, option in options do
		local button = Theme.button(`{name}{index}`, option.text, 16, row)
		button.Position = UDim2.new(0.42 + width * (index - 1), 2, 0, 3)
		button.Size = UDim2.new(width, -4, 1, -6)
		if option.value == current then
			button.BackgroundTransparency = 0
			button.TextColor3 = Theme.INK
		end
		button.Activated:Connect(function()
			pick(option.value)
			showTab(currentTab)
		end)
	end
end

local function preference(name: string, key: string, text: string, options: { Option })
	choice(name, text, options, (Settings.get() :: any)[key], function(value)
		Settings.set({ [key] = value })
	end)
end

local function action(name: string, text: string, run: () -> ())
	local button = Theme.button(name, text, 17, rowFrame(`{name}Row`, ROW_HEIGHT))
	button.Size = UDim2.new(1, 0, 1, -6)
	button.Activated:Connect(function()
		run()
	end)
end

local function buildCharacters()
	local body = LocalFighter.get()
	local playing = body and body.model:GetAttribute("Kit")
	local chosen = Settings.get().character
	for _, entry in Roster do
		local isOpen = Kits.has(entry.id)
		local row = rowFrame(`{entry.id}Row`, 100)
		local button = Theme.button(entry.id, "", 17, row)
		button.Size = UDim2.new(1, 0, 1, -8)
		button.BackgroundTransparency = if entry.id == chosen then 0.82 else 0.94
		button.Selectable = isOpen
		button.AutoButtonColor = isOpen
		local color = if isOpen then Theme.energy(entry.id) else Theme.BONE
		if entry.id == chosen then
			Theme.slat("Mark", color, UDim2.new(0, 5, 0, 24), UDim2.fromOffset(14, 20), button)
		end
		local function line(name: string, text: string, size: number, y: number, height: number): TextLabel
			local label = Theme.label(name, text, size, button)
			label.Position = UDim2.fromOffset(28, y)
			label.Size = UDim2.new(1, -36, 0, height)
			label.TextTransparency = if isOpen then 0 else 0.5
			label.TextWrapped = true
			label.TextYAlignment = Enum.TextYAlignment.Top
			return label
		end
		line("CharacterName", Identity[entry.id].displayName, 23, 5, 28).TextColor3 = color
		line("Normal", table.concat(entry.normal, "  ·  "), 13, 35, 16)
		line("Ultimate", `{entry.ultimateName}:  {table.concat(entry.ultimate, "  ·  ")}`, 13, 52, 34)
		local status = line("Status", "", 14, 10, 18)
		status.TextXAlignment = Enum.TextXAlignment.Right
		if not isOpen then
			status.Text = "Em breve"
		elseif entry.id == playing then
			status.Text = if entry.id == chosen then "Em uso" else "Em uso até renascer"
		elseif entry.id == chosen then
			status.Text = "Entra quando você renascer"
		end
		button.Activated:Connect(function()
			if isOpen then
				Settings.set({ character = entry.id })
				showTab(currentTab)
			end
		end)
	end
end

local NO_YES: { Option } = { { text = "Não", value = false }, { text = "Sim", value = true } }

local function buildSettings()
	preference("quality", Settings.QUALITY, "Efeitos", {
		{ text = "Baixa", value = 1 },
		{ text = "Média", value = 2 },
		{ text = "Alta", value = 3 },
	})
	preference("shadows", Settings.SHADOWS, "Sombras", NO_YES)
	preference("shake", "shake", "Tremor da câmera", {
		{ text = "Sem", value = 0 },
		{ text = "Metade", value = 0.5 },
		{ text = "Total", value = 1 },
	})
	preference("flashes", "flashes", "Clarões de impacto", NO_YES)
	preference("stats", "stats", "FPS e ping", NO_YES)
end

local function buildControls()
	local kind = Device.kind()
	if kind == "Touch" then
		action("EditButtons", "Mover e redimensionar botões", function()
			screen.Enabled = false
			ButtonEditor.open(Menu.close)
		end)
		local isCustom = next(Settings.get().buttons) ~= nil
		action("ResetButtons", if isCustom then "Voltar ao lugar padrão" else "Botões no lugar padrão", function()
			Settings.set({ buttons = {} })
			showTab(currentTab)
		end)
		local note = Theme.label("Note", "O direcional e o botão de pulo são do Roblox e não mudam de lugar.", 15, rowFrame("NoteRow", 40))
		note.Size = UDim2.fromScale(1, 1)
		note.TextWrapped = true
		note.TextTransparency = 0.35
		return
	end
	for index, pair in KEYS[kind] do
		local row = rowFrame(`Key{index}`, 30)
		local label = Theme.label("Label", pair[1], 17, row)
		label.Size = UDim2.fromScale(0.5, 1)
		local key = Theme.label("Key", pair[2], 17, row)
		key.Position = UDim2.fromScale(0.5, 0)
		key.Size = UDim2.fromScale(0.5, 1)
		key.TextXAlignment = Enum.TextXAlignment.Right
		key.TextTransparency = 0.25
	end
end

function showTab(index: number)
	-- No controle, refazer a lista perderia o que estava em foco.
	local focused = GuiService.SelectedObject
	local focusedName = focused and focused.Name
	currentTab = index
	for _, child in content:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	for position, tab in tabs do
		tab.mark.Visible = position == index
		tab.button.TextTransparency = if position == index then 0 else 0.45
	end
	tabs[index].build()
	if Device.kind() == "Gamepad" then
		local target: Instance? = tabs[index].button
		for _, item in content:GetDescendants() do
			if item.Name == focusedName then
				target = item
			end
		end
		GuiService.SelectedObject = target :: any
	end
end

function Menu.isOpen(): boolean
	return screen.Enabled or ButtonEditor.isOpen()
end

-- Largura da tela que o menu ocupa, à esquerda; nil quando ocupa tudo.
function Menu.covers(): number?
	if ButtonEditor.isOpen() then
		return nil
	end
	return if screen.Enabled then WIDTH else 0
end

function Menu.open()
	if not Menu.isOpen() then
		onOpen()
		TouchLayout.setVisible(false)
		screen.Enabled = true
		closeButton.Modal = true -- solta o cursor preso da primeira pessoa e do Shift Lock
		showTab(currentTab)
	end
end

function Menu.close()
	ButtonEditor.close()
	screen.Enabled = false
	closeButton.Modal = false
	GuiService.SelectedObject = nil
	TouchLayout.setVisible(true)
end

function Menu.toggle()
	if Menu.isOpen() then
		Menu.close()
	else
		Menu.open()
	end
end

-- "opened" roda antes de abrir: solta o que o jogador estava segurando.
function Menu.start(opened: () -> ())
	onOpen = opened
	screen = Theme.screen("Menu", 10)
	screen.Enabled = false
	local panel = Theme.block("Panel", Theme.INK, 0.08, screen)
	panel.Size = UDim2.new(0, WIDTH, 1, 0)
	panel.Active = true

	local names = { "Personagem", "Ajustes", "Controles" }
	local builders = { buildCharacters, buildSettings, buildControls }
	local width = (WIDTH - TAB_HEIGHT) / #names
	for index, name in names do
		local button = Theme.button(name, name, 19, panel)
		button.BackgroundTransparency = 1
		button.Position = UDim2.fromOffset(width * (index - 1), 0)
		button.Size = UDim2.fromOffset(width, TAB_HEIGHT)
		local mark = Theme.slat("Mark", Theme.BONE, UDim2.fromOffset(4, 20), UDim2.new(0, 10, 0.5, 0), button)
		tabs[index] = { button = button, mark = mark, build = builders[index] }
		button.Activated:Connect(function()
			showTab(index)
		end)
	end
	closeButton = Theme.button("Close", "×", 36, panel)
	closeButton.BackgroundTransparency = 1
	closeButton.Position = UDim2.fromOffset(WIDTH - TAB_HEIGHT, 0)
	closeButton.Size = UDim2.fromOffset(TAB_HEIGHT, TAB_HEIGHT)
	closeButton.Activated:Connect(Menu.close)

	content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(14, TAB_HEIGHT + 6)
	content.Size = UDim2.new(1, -24, 1, -TAB_HEIGHT - 12)
	content.CanvasSize = UDim2.new()
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.ScrollBarThickness = 3
	content.ScrollBarImageColor3 = Theme.BONE
	content.Selectable = false -- no controle o foco vai para os botões, não para a lista
	content.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = content
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- Ligar um controle com o menu aberto troca a lista de teclas e põe o foco nele.
	Device.onChange(function()
		if screen.Enabled then
			showTab(currentTab)
		end
	end)
end

return Menu
