--!strict
-- Teclado e mouse, controle e toque. Os botões de toque aqui são os nativos do
-- ContextActionService; a HUD própria e personalizável é da Fase 5.

local ContextActionService = game:GetService("ContextActionService")

local CombatController = require(script.Parent.CombatController)

local InputController = {}

type Binding = {
	name: string,
	title: string,
	position: UDim2?, -- nil: sem botão de toque
	inputs: { Enum.KeyCode | Enum.UserInputType },
	began: () -> (),
	ended: (() -> ())?,
}

local bindings: { Binding } = {
	{
		name = "Basic",
		title = "Golpe",
		position = UDim2.new(1, -150, 1, -90),
		inputs = { Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2 },
		began = function()
			CombatController.setBasicHeld(true)
		end,
		ended = function()
			CombatController.setBasicHeld(false)
		end,
	},
	{
		name = "Block",
		title = "Defesa",
		position = UDim2.new(1, -215, 1, -60),
		inputs = { Enum.KeyCode.F, Enum.KeyCode.ButtonL2 },
		began = function()
			CombatController.setBlockHeld(true)
		end,
		ended = function()
			CombatController.setBlockHeld(false)
		end,
	},
	{
		name = "Dash",
		title = "Dash",
		position = UDim2.new(1, -150, 1, -155),
		inputs = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB },
		began = CombatController.dash,
		ended = nil,
	},
	{
		name = "Ultimate",
		title = "Ultimate",
		position = nil,
		inputs = { Enum.KeyCode.G, Enum.KeyCode.DPadUp },
		began = CombatController.ultimate,
		ended = nil,
	},
}

-- Slots 1 a 4 já ligados; passam a responder quando o kit tiver habilidades.
local slotInputs: { { Enum.KeyCode } } = {
	{ Enum.KeyCode.One, Enum.KeyCode.ButtonX },
	{ Enum.KeyCode.Two, Enum.KeyCode.ButtonY },
	{ Enum.KeyCode.Three, Enum.KeyCode.ButtonL1 },
	{ Enum.KeyCode.Four, Enum.KeyCode.ButtonR1 },
}
for slot, inputs in slotInputs do
	table.insert(bindings, {
		name = `Ability{slot}`,
		title = tostring(slot),
		position = nil,
		inputs = inputs :: any,
		began = function()
			CombatController.ability(slot)
		end,
		ended = nil,
	})
end

function InputController.start()
	for _, binding in bindings do
		ContextActionService:BindAction(binding.name, function(_, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				binding.began()
			elseif binding.ended and (state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel) then
				binding.ended()
			end
			return Enum.ContextActionResult.Pass
		end, binding.position ~= nil, table.unpack(binding.inputs))
		if binding.position then
			ContextActionService:SetTitle(binding.name, binding.title)
			ContextActionService:SetPosition(binding.name, binding.position)
		end
	end
end

return InputController
