--!strict
-- Botão redondo de toque usado pelos botões provisórios. Visual final: Fase 5.

local UserInputService = game:GetService("UserInputService")

local TouchButton = {}

TouchButton.SIZE = 55
TouchButton.IDLE = Color3.fromRGB(20, 24, 34)

function TouchButton.new(name: string, text: string, position: UDim2, parent: Instance): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = text
	button.Size = UDim2.fromOffset(TouchButton.SIZE, TouchButton.SIZE)
	button.Position = position
	button.BackgroundColor3 = TouchButton.IDLE
	button.BackgroundTransparency = 0.35
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 13
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	return button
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
