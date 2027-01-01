--!strict
-- Aparência da interface: tinta, osso e uma cor só, a da energia do personagem. A marca
-- é a lâmina inclinada, usada na barra de Ultimate e no que está selecionado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Identity = require(ReplicatedStorage.Shared.Characters.Identity)

local Theme = {}

Theme.INK = Color3.fromRGB(14, 15, 19)
Theme.BONE = Color3.fromRGB(236, 230, 218)
Theme.DANGER = Color3.fromRGB(232, 74, 52)
Theme.WOUND = Color3.fromRGB(240, 166, 60) -- dano recém-tomado
Theme.FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
Theme.SLANT = 20 -- graus

function Theme.energy(kitId: string): Color3
	local identity = Identity[kitId]
	return if identity then identity.palette.energy else Theme.BONE
end

local function dress(item: any, name: string, text: string, size: number, parent: Instance)
	item.Name = name
	item.Text = text
	item.TextSize = size
	item.FontFace = Theme.FONT
	item.TextColor3 = Theme.BONE
	item.BorderSizePixel = 0
	item.Parent = parent
end

function Theme.label(name: string, text: string, size: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	dress(label, name, text, size, parent)
	return label
end

function Theme.button(name: string, text: string, size: number, parent: Instance): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = Theme.BONE
	button.BackgroundTransparency = 0.9
	dress(button, name, text, size, parent)
	return button
end

function Theme.block(name: string, color: Color3, transparency: number, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

-- Lâmina inclinada. "position" é o centro dela.
function Theme.slat(name: string, color: Color3, size: UDim2, position: UDim2, parent: Instance): Frame
	local slat = Theme.block(name, color, 0, parent)
	slat.AnchorPoint = Vector2.new(0.5, 0.5)
	slat.Size = size
	slat.Position = position
	slat.Rotation = Theme.SLANT
	return slat
end

function Theme.screen(name: string, order: number): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.DisplayOrder = order
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return screen
end

return Theme
