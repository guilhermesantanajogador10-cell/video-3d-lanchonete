--!strict
-- Só na versão para o Rustudio (ver tools/rustudio-build.luau), nunca no jogo.
--
-- Medido no Rustudio 0.11.4 para Android: o corpo do jogador atravessa as peças que
-- vêm do servidor e fica em pé sobre peças criadas neste lado. Por isso cada peça
-- fixa do cenário ganha aqui uma cópia invisível. Também há um botão para encher a
-- barra da Ultimate, porque o celular não tem a tecla K, uma câmera de reserva e uma
-- linha de medidas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Network.Net)
local LockOnController = require(script.Parent:WaitForChild("Client").Controllers.LockOnController)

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
local readout = Instance.new("TextLabel")
readout.Name = "Medidas"
readout.Position = UDim2.fromOffset(12, 98)
readout.Size = UDim2.fromOffset(230, 16)
readout.BackgroundTransparency = 1
readout.TextColor3 = Color3.new(1, 1, 1)
readout.TextStrokeTransparency = 0.4
readout.TextXAlignment = Enum.TextXAlignment.Left
readout.Font = Enum.Font.Gotham
readout.TextSize = 12
readout.Parent = screen
screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
fill.Activated:Connect(function()
	Net.get("Dev"):FireServer("FillMeter")
end)

-- Câmera de reserva. Um jogador relatou que arrastar o dedo não girava a câmera. Se ela
-- não acompanha o dedo por TRIAL pixels, este giro assume; se acompanha, nada muda.
local TRIAL = 120 -- pixels para os lados, somando arrastos curtos
local MIN_TURN = math.rad(12) -- a câmera padrão gira bem mais; andar de lado, bem menos
local TURN = math.rad(0.35) -- por pixel
local MAX_PITCH = math.rad(75)

local drag: InputObject? = nil
local dragAt = Vector2.zero
local pending = Vector2.zero
local dragged, turned = 0, 0
local isAssisting = false
local yaw, pitch = 0, 0
local freeTouches, heldTouches = 0, 0
local frames, elapsed = 0, 0

local function pointOf(input: InputObject): Vector2
	return Vector2.new(input.Position.X, input.Position.Y)
end

-- O dedo está em cima de um botão ou de um painel visível (menu, editor de botões)?
-- "processed" não serve para decidir: se algo invisível estiver segurando os toques, é
-- justamente ele que vem ligado.
local function isOnControl(point: Vector2): boolean
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if gui then
		for _, object in gui:GetGuiObjectsAtPosition(point.X, point.Y) do
			local layer = object:FindFirstAncestorWhichIsA("LayerCollector")
			local isPanel = object.Active and object.BackgroundTransparency < 1
			if layer and layer.Enabled and object.Visible and (isPanel or object:IsA("GuiButton")) then
				return true
			end
		end
	end
	return false
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Touch then
		return
	elseif processed then
		heldTouches += 1
	else
		freeTouches += 1
	end
	local camera = Workspace.CurrentCamera
	local point = pointOf(input)
	-- A parte esquerda da tela é do direcional.
	if camera and point.X > camera.ViewportSize.X * 0.4 and not isOnControl(point) then
		-- Dois dedos são a pinça do zoom, e com ela a câmera padrão também não gira.
		drag, dragAt = if drag then nil else input, point
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input == drag then
		local point = pointOf(input)
		pending += point - dragAt
		dragAt = point
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == drag then
		drag = nil
	end
end)

local function gap(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

RunService:BindToRenderStep("CameraReserva", Enum.RenderPriority.Camera.Value + 2, function(dt)
	frames += 1
	elapsed += dt
	if elapsed >= 0.5 then
		readout.Text = string.format(
			"FPS %d  toques %d/%d  câmera %s",
			math.round(frames / elapsed),
			freeTouches,
			heldTouches,
			if isAssisting then "reserva" else "normal"
		)
		frames, elapsed = 0, 0
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local look = camera.CFrame.LookVector
	local seenYaw, seenPitch = math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
	if camera.CameraType ~= Enum.CameraType.Custom or LockOnController.targetPosition() then
		-- Aqui quem gira é uma cena ou o Lock-on; quando acabar, continua dali.
		yaw, pitch = seenYaw, seenPitch
		pending = Vector2.zero
		dragged, turned = 0, 0
		return
	elseif not isAssisting then
		-- Só conta o giro para o lado que o dedo pediu.
		if drag then
			dragged += math.abs(pending.X)
			if pending.X ~= 0 then
				turned -= math.sign(pending.X) * gap(yaw, seenYaw)
			end
		end
		yaw, pitch = seenYaw, seenPitch
		pending = Vector2.zero
		if dragged >= TRIAL then
			isAssisting = turned < MIN_TURN
			dragged, turned = 0, 0
		end
		return
	end
	yaw -= pending.X * TURN
	pitch = math.clamp(pitch - pending.Y * TURN, -MAX_PITCH, MAX_PITCH)
	pending = Vector2.zero
	local focus = camera.Focus.Position
	local distance = (camera.CFrame.Position - focus).Magnitude
	camera.CFrame = CFrame.new(focus)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(pitch, 0, 0)
		* CFrame.new(0, 0, distance)
end)
