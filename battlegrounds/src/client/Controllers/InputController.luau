--!strict
-- Teclado e mouse, controle e toque. Golpe, defesa, dash e voo usam os botões de
-- toque nativos do ContextActionService; os das habilidades ficam no AbilityHud. A
-- HUD própria e personalizável é da Fase 5.

local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local Screen = require(script.Parent.Parent.Screen)
local AbilityHud = require(script.Parent.AbilityHud)
local CombatController = require(script.Parent.CombatController)
local LockOnController = require(script.Parent.LockOnController)
local MovementController = require(script.Parent.MovementController)

local InputController = {}

type Binding = {
	name: string,
	title: string,
	small: UDim2?, -- posição do botão em telas pequenas; nil: sem botão de toque
	large: UDim2?, -- e em tablets, onde o pulo nativo é maior e fica mais alto
	inputs: { Enum.KeyCode | Enum.UserInputType },
	began: () -> (),
	ended: (() -> ())?,
}

local bindings: { Binding } = {
	{
		name = "Basic",
		title = "Golpe",
		small = UDim2.new(1, -150, 1, -90),
		large = UDim2.new(1, -240, 1, -150),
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
		small = UDim2.new(1, -215, 1, -60),
		large = UDim2.new(1, -310, 1, -115),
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
		small = UDim2.new(1, -150, 1, -155),
		large = UDim2.new(1, -240, 1, -220),
		inputs = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB },
		began = CombatController.dash,
		ended = nil,
	},
	{
		name = "Flight",
		title = "Voar",
		small = UDim2.new(1, -215, 1, -125),
		large = UDim2.new(1, -310, 1, -185),
		inputs = { Enum.KeyCode.V, Enum.KeyCode.DPadDown },
		began = CombatController.toggleFlight,
		ended = nil,
	},
	-- Os dois abaixo só têm efeito em voo. Os botões deles na tela são do FlightHud,
	-- que os cria ao decolar e destrói ao pousar.
	{
		name = "Descend",
		title = "Descer",
		small = nil,
		large = nil,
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
		title = "Lock-on",
		small = nil,
		large = nil,
		inputs = { Enum.KeyCode.T, Enum.KeyCode.ButtonR3 },
		began = LockOnController.toggle,
		ended = nil,
	},
	{
		name = "Ultimate",
		title = "Ultimate",
		small = nil,
		large = nil,
		inputs = { Enum.KeyCode.G, Enum.KeyCode.DPadUp },
		began = CombatController.ultimate,
		ended = nil,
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
		title = tostring(slot),
		small = nil,
		large = nil,
		inputs = inputs :: any,
		began = function()
			CombatController.ability(slot)
		end,
		ended = nil,
	})
end

local function placeButtons()
	local small = Screen.isSmall()
	for _, binding in bindings do
		local position = if small then binding.small else binding.large
		if position then
			ContextActionService:SetPosition(binding.name, position)
		end
	end
end

function InputController.start()
	for _, binding in bindings do
		ContextActionService:BindAction(binding.name, function(_, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				binding.began()
			elseif binding.ended and (state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel) then
				binding.ended()
			end
			-- R3 também muda o zoom da câmera padrão: em voo ele é só do Lock-on.
			local isTaken = binding.name == "LockOn" and LockOnController.isAvailable()
			return if isTaken then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
		end, binding.small ~= nil, table.unpack(binding.inputs))
		if binding.small then
			ContextActionService:SetTitle(binding.name, binding.title)
		end
	end
	placeButtons()
	AbilityHud.start({ ability = CombatController.ability, ultimate = CombatController.ultimate })
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(placeButtons)
	end
end

return InputController
