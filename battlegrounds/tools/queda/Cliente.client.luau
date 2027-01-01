--!strict
-- Lado do celular do diagnóstico da queda (ver Servidor.server.luau): mostra o
-- resultado na tela e aplica os testes que só existem neste lado.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local screen = Instance.new("ScreenGui")
screen.Name = "Diagnostico"
screen.ResetOnSpawn = false
screen.DisplayOrder = 100
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0.5)
label.Position = UDim2.fromScale(0.45, 0.52)
label.Size = UDim2.fromScale(0.72, 0.62)
label.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
label.BackgroundTransparency = 0.1
label.TextColor3 = Color3.new(1, 1, 1)
label.Font = Enum.Font.SourceSansBold
label.TextScaled = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.Parent = screen
screen.Parent = player:WaitForChild("PlayerGui")

local function show()
	label.Text = (Workspace:GetAttribute("Diagnostico") :: string?) or "Preparando..."
end
Workspace:GetAttributeChangedSignal("Diagnostico"):Connect(show)
show()

local copies: { BasePart } = {}
local function copyFloor(active: boolean)
	for _, part in copies do
		part:Destroy()
	end
	table.clear(copies)
	local arena = Workspace:FindFirstChild("TestArena")
	if not active or not arena then
		return
	end
	for _, name in { "Ground", "Ring", "Spawn" } do
		local original = arena:FindFirstChild(name)
		if original and original:IsA("BasePart") then
			local copy = Instance.new("Part")
			copy.Name = "ChaoLocal"
			copy.Anchored = true
			copy.Size = original.Size
			copy.CFrame = original.CFrame
			copy.Transparency = 1
			copy.Parent = Workspace
			table.insert(copies, copy)
		end
	end
end

-- Sem a marca "Fighter" neste lado, o jogo para de animar este corpo.
local function stopAnimating(character: Model)
	local deadline = os.clock() + 2
	while os.clock() < deadline and character.Parent do
		if CollectionService:HasTag(character, "Fighter") then
			CollectionService:RemoveTag(character, "Fighter")
			return
		end
		task.wait()
	end
end

player:GetAttributeChangedSignal("Diagnostico"):Connect(function()
	copyFloor(player:GetAttribute("Diagnostico") == "chaoLocal")
end)
player.CharacterAdded:Connect(function(character)
	if player:GetAttribute("Diagnostico") == "semAnimacao" then
		stopAnimating(character)
	end
end)
