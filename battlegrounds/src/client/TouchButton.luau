--!strict
-- Botão redondo de toque. A recarga aparece como um nível que sobe dentro dele.

local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

-- O texto fica em rótulos próprios: o gradiente do nível pintaria o texto do botão.
export type Face = {
	button: TextButton,
	title: TextLabel,
	time: TextLabel,
	stroke: UIStroke,
	gradient: UIGradient,
}

local TouchButton = {}

TouchButton.SIZE = 55

local WHITE = Color3.new(1, 1, 1)
local TITLE_SIZE, TIME_SIZE = 14, 17
local REST, LIT = 0.65, 0 -- transparência do contorno

function TouchButton.new(name: string, text: string, parent: Instance): Face
	local button = Theme.button(name, "", TITLE_SIZE, parent)
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.BackgroundColor3 = Theme.INK
	button.BackgroundTransparency = 0.3
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Transparency = REST
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Enabled = false
	gradient.Parent = button

	local title = Theme.label("Title", text, TITLE_SIZE, button)
	title.Size = UDim2.fromScale(1, 1)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.LineHeight = 0.9
	local time = Theme.label("Time", "", TIME_SIZE, button)
	time.Size = UDim2.fromScale(1, 0.3)
	time.Position = UDim2.fromScale(0, 0.64)
	time.TextXAlignment = Enum.TextXAlignment.Center

	local face: Face = { button = button, title = title, time = time, stroke = stroke, gradient = gradient }
	TouchButton.resize(face, 1)
	TouchButton.tint(face, Theme.BONE)
	return face
end

function TouchButton.resize(face: Face, scale: number)
	local size = TouchButton.SIZE * scale
	face.button.Size = UDim2.fromOffset(size, size)
	face.title.TextSize = TITLE_SIZE * scale
	face.time.TextSize = TIME_SIZE * scale
end

-- Cor do nível e do contorno.
function TouchButton.tint(face: Face, color: Color3)
	local filled = Theme.INK:Lerp(color, 0.5)
	face.gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.INK),
		ColorSequenceKeypoint.new(0.499, Theme.INK),
		ColorSequenceKeypoint.new(0.501, filled),
		ColorSequenceKeypoint.new(1, filled),
	})
	face.stroke.Color = color
end

-- share: quanto do botão está cheio, de 0 a 1; nil deixa liso.
function TouchButton.show(face: Face, share: number?, isLit: boolean, time: string)
	face.gradient.Enabled = share ~= nil
	face.button.BackgroundColor3 = if share then WHITE else Theme.INK
	if share then
		face.gradient.Offset = Vector2.new(0, 0.5 - share)
	end
	face.stroke.Transparency = if isLit then LIT else REST
	face.time.Text = time
	face.title.Position = UDim2.fromScale(0, if time == "" then 0 else -0.13)
	-- Enchendo: o nome apaga e o número fala mais alto.
	face.title.TextTransparency = if share and not isLit then 0.45 else 0
end

-- Só o começo de um toque conta: um dedo que já estava na tela e desliza para cima
-- do botão não o aciona.
function TouchButton.isPress(input: InputObject): boolean
	return input.UserInputState == Enum.UserInputState.Begin
		and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1)
end

-- Botão que conta enquanto está pressionado. Quem chama desconecta o que volta daqui
-- ao destruir o botão.
function TouchButton.hold(button: TextButton, began: () -> (), ended: () -> ()): RBXScriptConnection
	local held: InputObject? = nil
	button.InputBegan:Connect(function(input)
		if TouchButton.isPress(input) and not held then
			held = input
			began()
		end
	end)
	-- O dedo pode deslizar para fora antes de levantar, e aí o botão não avisa.
	return UserInputService.InputEnded:Connect(function(input)
		if held and (input == held or input.UserInputType == Enum.UserInputType.MouseButton1) then
			held = nil
			ended()
		end
	end)
end

return TouchButton
