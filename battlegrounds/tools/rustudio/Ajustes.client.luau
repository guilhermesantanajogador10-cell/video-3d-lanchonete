--!strict
-- Só na versão para o Rustudio (ver tools/rustudio-build.luau), nunca no jogo.
--
-- Medido no Rustudio 0.11.4 para Android: o corpo do jogador atravessa as peças que
-- vêm do servidor e fica em pé sobre peças criadas neste lado. Por isso cada peça
-- fixa do cenário ganha aqui uma cópia invisível. Também há um botão para encher a
-- barra da Ultimate, porque o celular não tem a tecla K.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Network.Net)

local COPY = "CopiaLocal"

local function copySolid(item: Instance)
	if not item:IsA("BasePart") or not item.Anchored or not item.CanCollide or item.Name == COPY then
		return
	end
	local copy: BasePart
	if item:IsA("Part") then -- inclui o SpawnLocation, que não precisa ser repetido
		local part = Instance.new("Part")
		part.Shape = item.Shape
		copy = part
	else
		copy = item:Clone()
		copy:ClearAllChildren()
	end
	copy.Name = COPY
	copy.Anchored = true
	copy.Size = item.Size
	copy.CFrame = item.CFrame
	copy.Color = item.Color
	copy.Material = item.Material
	copy.Transparency = 1
	copy.CastShadow = false
	copy.Parent = Workspace
	-- A mesma peça pode sair e voltar: ao voltar ela ganha outra cópia e outra conexão.
	local connection: RBXScriptConnection
	connection = item.AncestryChanged:Connect(function()
		if not item:IsDescendantOf(Workspace) then
			connection:Disconnect()
			copy:Destroy()
		end
	end)
end

Workspace.DescendantAdded:Connect(copySolid)
for _, item in Workspace:GetDescendants() do
	copySolid(item)
end

local screen = Instance.new("ScreenGui")
screen.Name = "AjustesRustudio"
screen.ResetOnSpawn = false
local fill = Instance.new("TextButton")
fill.Name = "EncherBarra"
fill.Text = "Encher Ultimate"
fill.Position = UDim2.fromOffset(12, 60) -- o menu aberto passa por cima
fill.Size = UDim2.fromOffset(130, 34)
fill.BackgroundColor3 = Color3.fromRGB(38, 104, 196)
fill.TextColor3 = Color3.new(1, 1, 1)
fill.Font = Enum.Font.GothamBold
fill.TextSize = 14
fill.Parent = screen
screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
fill.Activated:Connect(function()
	Net.get("Dev"):FireServer("FillMeter")
end)
