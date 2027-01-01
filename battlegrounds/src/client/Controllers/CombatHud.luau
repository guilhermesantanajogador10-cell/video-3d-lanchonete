--!strict
-- Vida e Ultimate em todos os aparelhos. No computador e no console, também a linha das
-- quatro habilidades com a tecla de cada uma; no toque elas estão nos próprios botões.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Identity = require(ReplicatedStorage.Shared.Characters.Identity)
local Device = require(script.Parent.Parent.Device)
local FighterView = require(script.Parent.Parent.FighterView)
local Theme = require(script.Parent.Parent.Theme)

local CombatHud = {}

local WIDTH = 320
local PADDING = 10
local MIN_FIT = 0.4 -- em tela estreita com o menu aberto, a HUD encolhe até aqui
local SLATS = 12
local SLAT_STEP = 13
local LOW_HEALTH = 0.3
local GHOST_SPEED = 0.45 -- da barra inteira por segundo
local COLUMN = 138
local KEYS = {
	Keyboard = { "1", "2", "3", "4", "G" },
	Gamepad = { "X", "Y", "L1", "R1", "Direcional ↑" },
	Touch = { "", "", "", "", "" },
}

type Column = { key: TextLabel, name: TextLabel, time: TextLabel, fill: Frame }

local screen: ScreenGui
local plate: Frame -- fundo da vida
local nameLabel: TextLabel
local healthLabel: TextLabel
local healthFill: Frame
local ghost: Frame
local slats: { Frame } = {}
local ultimateLabel: TextLabel
local row: Frame
local columns: { Column } = {}
local keys = KEYS.Touch
local ghostShare = 1
local shift = 0
local free = math.huge -- largura livre para a HUD

local function full(frame: GuiObject, share: number)
	frame.Size = UDim2.fromScale(share, 1)
end

-- Placa escura com folga: o céu do mapa é claro e apagaria o texto.
local function buildPlate(name: string, width: number, height: number): (Frame, Frame)
	local outer = Theme.block(`{name}Plate`, Theme.INK, 0.45, screen)
	outer.Size = UDim2.fromOffset(width + PADDING * 2, height + PADDING)
	local fit = Instance.new("UIScale")
	fit.Name = "Fit"
	fit.Parent = outer
	local inner = Theme.block(name, Theme.INK, 1, outer)
	inner.Position = UDim2.fromOffset(PADDING, PADDING / 2)
	inner.Size = UDim2.fromOffset(width, height)
	return outer, inner
end

local function buildVitals()
	local vitals
	plate, vitals = buildPlate("Vitals", WIDTH, 50)
	nameLabel = Theme.label("Character", "", 15, vitals)
	nameLabel.Size = UDim2.fromOffset(WIDTH - 50, 18)
	healthLabel = Theme.label("HealthPoints", "", 18, vitals)
	healthLabel.AnchorPoint = Vector2.new(1, 0)
	healthLabel.Position = UDim2.fromScale(1, 0)
	healthLabel.Size = UDim2.fromOffset(50, 18)
	healthLabel.TextXAlignment = Enum.TextXAlignment.Right

	local track = Theme.block("Health", Theme.INK, 0.35, vitals)
	track.Position = UDim2.fromOffset(0, 20)
	track.Size = UDim2.new(1, 0, 0, 9)
	ghost = Theme.block("Ghost", Theme.WOUND, 0, track)
	healthFill = Theme.block("Fill", Theme.BONE, 0, track)
	healthFill.ZIndex = 2

	-- As lâminas crescem para a direita: a barra sobe enquanto enche.
	for index = 1, SLATS do
		local height = 10 + 7 * index / SLATS
		slats[index] = Theme.slat(
			`Slat{index}`,
			Theme.BONE,
			UDim2.fromOffset(6, height),
			UDim2.fromOffset(SLAT_STEP * (index - 0.5), 50 - height / 2),
			vitals
		)
	end
	local used = SLAT_STEP * SLATS + 8
	ultimateLabel = Theme.label("UltimateName", "", 16, vitals)
	ultimateLabel.Position = UDim2.fromOffset(used, 33)
	ultimateLabel.Size = UDim2.fromOffset(WIDTH - used, 17)
	ultimateLabel.TextXAlignment = Enum.TextXAlignment.Right
end

local function buildRow()
	local abilities
	row, abilities = buildPlate("Abilities", COLUMN * 4 - 14, 44)
	row.AnchorPoint = Vector2.new(0.5, 1)
	for index = 1, 4 do
		local holder = Theme.block(`Ability{index}`, Theme.INK, 1, abilities)
		holder.Position = UDim2.fromOffset(COLUMN * (index - 1), 0)
		holder.Size = UDim2.new(0, COLUMN - 14, 1, 0)
		local key = Theme.label("Key", "", 13, holder)
		key.Size = UDim2.new(1, 0, 0, 16)
		key.TextTransparency = 0.35
		local time = Theme.label("Time", "", 15, holder)
		time.Size = UDim2.new(1, 0, 0, 16)
		time.TextXAlignment = Enum.TextXAlignment.Right
		local name = Theme.label("AbilityName", "", 19, holder)
		name.Position = UDim2.fromOffset(0, 15)
		name.Size = UDim2.new(1, 0, 0, 22)
		local track = Theme.block("Track", Theme.INK, 0.35, holder)
		track.Position = UDim2.new(0, 0, 1, -4)
		track.Size = UDim2.new(1, 0, 0, 3)
		columns[index] = { key = key, name = name, time = time, fill = Theme.block("Fill", Theme.BONE, 0, track) }
	end
end

local function arrange()
	local kind = Device.kind()
	local isTouch = kind == "Touch"
	keys = KEYS[kind]
	row.Visible = not isTouch
	-- No toque os dois cantos de baixo são dos polegares.
	plate.AnchorPoint = Vector2.new(0.5, if isTouch then 0 else 1)
	plate.Position = if isTouch then UDim2.new(0.5, shift, 0, 2) else UDim2.new(0.5, shift, 1, -70)
	row.Position = UDim2.new(0.5, shift, 1, -10)
	for _, outer in { plate, row } do
		local fit = outer:FindFirstChild("Fit") :: UIScale
		fit.Scale = math.clamp(free / outer.Size.X.Offset, MIN_FIT, 1)
	end
	for index, column in columns do
		column.key.Text = keys[index]
	end
end

-- Abre espaço para o menu, sem esconder a vida de quem está apanhando com ele aberto.
-- "left" é a largura ocupada à esquerda; nil esconde tudo (tela de mover botões).
function CombatHud.avoid(left: number?)
	screen.Enabled = left ~= nil
	local taken = left or 0
	local width = screen.AbsoluteSize.X - taken
	if taken / 2 ~= shift or width ~= free then
		shift, free = taken / 2, width
		arrange()
	end
end

function CombatHud.start()
	screen = Theme.screen("CombatHud", -1)
	buildVitals()
	buildRow()
	Device.onChange(arrange)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- A barra de vida do Roblox repetiria a nossa.
	local ok, message = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)
	if not ok then
		warn(`barra de vida padrão continua na tela: {message}`)
	end
end

function CombatHud.update(view: FighterView.View, dt: number)
	local energy = Theme.energy(view.kitId)
	nameLabel.Text = Identity[view.kitId].displayName
	healthLabel.Text = tostring(view.healthPoints)
	full(healthFill, view.health)
	healthFill.BackgroundColor3 = if view.health <= LOW_HEALTH then Theme.DANGER else Theme.BONE
	-- O dano recém-tomado fica à mostra e escorre até a vida atual.
	ghostShare = math.max(view.health, ghostShare - GHOST_SPEED * dt)
	full(ghost, ghostShare)

	local isLit = view.isReady or view.isUltimate
	local filled = view.meter * SLATS
	for index, slat in slats do
		local share = math.clamp(filled - index + 1, 0, 1)
		slat.BackgroundColor3 = if share > 0 then energy else Theme.INK
		slat.BackgroundTransparency = if share > 0 then 0.6 * (1 - share) else 0.5
	end
	ultimateLabel.TextColor3 = if isLit then energy else Theme.BONE
	ultimateLabel.TextTransparency = if isLit then 0 else 0.45
	if view.isUltimate then
		ultimateLabel.Text = `{view.ultimateName}  {math.ceil(view.ultimateLeft)}`
	elseif view.isReady and keys[5] ~= "" then
		ultimateLabel.Text = `{keys[5]}  {view.ultimateName}`
	else
		ultimateLabel.Text = view.ultimateName
	end

	if row.Visible then
		for index, column in columns do
			local slot = view.slots[index]
			column.name.Text = slot.name
			column.name.TextTransparency = if slot.left > 0 then 0.5 else 0
			column.name.TextColor3 = if view.isUltimate then energy else Theme.BONE
			column.time.Text = FighterView.seconds(slot.left)
			column.fill.BackgroundColor3 = energy
			full(column.fill, slot.share)
		end
	end
end

return CombatHud
