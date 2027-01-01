--!strict
-- Com o que o jogador está jogando agora. Pode mudar no meio da partida, por exemplo
-- ao ligar um controle no celular.

local UserInputService = game:GetService("UserInputService")

export type Kind = "Touch" | "Gamepad" | "Keyboard"

local Device = {}

function Device.kind(): Kind
	local touch = UserInputService.TouchEnabled
	-- Só toque: nenhuma outra resposta serve, ou os botões sumiriam.
	if touch and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled then
		return "Touch"
	end
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput.Name
	end)
	if not ok then
		return if touch then "Touch" elseif UserInputService.KeyboardEnabled then "Keyboard" else "Gamepad"
	elseif preferred == "Touch" then
		return "Touch"
	end
	return if preferred == "KeyboardAndMouse" then "Keyboard" else "Gamepad"
end

function Device.isTouch(): boolean
	return Device.kind() == "Touch"
end

-- Chama na hora e a cada troca.
function Device.onChange(listener: () -> ())
	local last = Device.kind()
	listener()
	local function check()
		local kind = Device.kind()
		if kind ~= last then
			last = kind
			listener()
		end
	end
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput" :: any):Connect(check)
	end)
	-- Se o sinal acima não vier ao desligar o controle, o celular ficaria sem botões.
	UserInputService.GamepadDisconnected:Connect(check)
	UserInputService.LastInputTypeChanged:Connect(check)
end

return Device
