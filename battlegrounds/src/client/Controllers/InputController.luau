--!strict
-- Teclado e mouse, controle e toque chegam todos às mesmas ações. Com o menu aberto,
-- nenhuma ação começa.

local ContextActionService = game:GetService("ContextActionService")

local CombatController = require(script.Parent.CombatController)
local LockOnController = require(script.Parent.LockOnController)
local Menu = require(script.Parent.Menu)
local MovementController = require(script.Parent.MovementController)
local TouchHud = require(script.Parent.TouchHud)

local InputController = {}

type Binding = {
	name: string,
	inputs: { Enum.KeyCode | Enum.UserInputType },
	began: () -> (),
	ended: () -> (),
}

local function nothing() end

local bindings: { Binding } = {
	{
		name = "Basic",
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
		inputs = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB },
		began = CombatController.dash,
		ended = nothing,
	},
	{
		name = "Flight",
		inputs = { Enum.KeyCode.V, Enum.KeyCode.DPadDown },
		began = CombatController.toggleFlight,
		ended = nothing,
	},
	-- Os dois abaixo só têm efeito em voo. Os botões deles na tela são do FlightHud,
	-- que os cria ao decolar e destrói ao pousar.
	{
		name = "Descend",
		inputs = { Enum.KeyCode.LeftControl, Enum.KeyCode.C, Enum.KeyCode.ButtonL3 },
		began = function()
			MovementController.setDescending(true)
		end,
		ended = function()
			MovementController.setDescending(false)
		end,
	},
	{
		name = "LockOn",
		inputs = { Enum.KeyCode.T, Enum.KeyCode.ButtonR3 },
		began = LockOnController.toggle,
		ended = nothing,
	},
	{
		name = "Ultimate",
		inputs = { Enum.KeyCode.G, Enum.KeyCode.DPadUp },
		began = CombatController.ultimate,
		ended = nothing,
	},
}

-- Slots 1 a 4: as normais ou, durante a Ultimate, as quatro dela.
local slotInputs: { { Enum.KeyCode } } = {
	{ Enum.KeyCode.One, Enum.KeyCode.ButtonX },
	{ Enum.KeyCode.Two, Enum.KeyCode.ButtonY },
	{ Enum.KeyCode.Three, Enum.KeyCode.ButtonL1 },
	{ Enum.KeyCode.Four, Enum.KeyCode.ButtonR1 },
}
for slot, inputs in slotInputs do
	table.insert(bindings, {
		name = `Ability{slot}`,
		inputs = inputs :: any,
		began = function()
			CombatController.ability(slot)
		end,
		ended = nothing,
	})
end

local function bindMenu()
	ContextActionService:BindAction("Menu", function(_, state: Enum.UserInputState, input: InputObject?)
		if state == Enum.UserInputState.Begin then
			if not Menu.isOpen() then
				Menu.open()
				return Enum.ContextActionResult.Sink -- senão o mesmo toque já anda no menu
			elseif not input or input.KeyCode ~= Enum.KeyCode.DPadRight then
				Menu.close() -- com ele aberto, o direcional anda entre os botões
			end
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M, Enum.KeyCode.DPadRight)
end

function InputController.start()
	local handlers: { [string]: TouchHud.Handler } = {}
	for _, binding in bindings do
		local function began()
			if not Menu.isOpen() then
				binding.began()
			end
		end
		handlers[binding.name] = { began = began, ended = binding.ended }
		ContextActionService:BindAction(binding.name, function(_, state: Enum.UserInputState, input: InputObject?)
			if state == Enum.UserInputState.Begin then
				if Menu.isOpen() and input and input.KeyCode == Enum.KeyCode.ButtonB then
					Menu.close()
				else
					began()
				end
			elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				binding.ended()
			end
			-- R3 também muda o zoom da câmera padrão: em voo ele é só do Lock-on.
			local isTaken = binding.name == "LockOn" and LockOnController.isAvailable()
			return if isTaken then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
		end, false, table.unpack(binding.inputs))
	end
	bindMenu()
	TouchHud.start(handlers)
	Menu.start(function()
		for _, binding in bindings do
			binding.ended()
		end
	end)
end

return InputController
