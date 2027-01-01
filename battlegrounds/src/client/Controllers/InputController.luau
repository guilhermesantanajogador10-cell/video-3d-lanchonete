--!strict
-- Teclado e mouse, controle e toque. Os botões de golpe, defesa, dash e voo são
-- criados aqui; os das habilidades ficam no AbilityHud. A HUD personalizável é da
-- Fase 5.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Screen = require(script.Parent.Parent.Screen)
local TouchButton = require(script.Parent.Parent.TouchButton)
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

local function addButtons()
	if not UserInputService.TouchEnabled then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "ActionHud"
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local placed: { [TextButton]: Binding } = {}
	for _, binding in bindings do
		if binding.small then
			local button = TouchButton.new(binding.name, binding.title, binding.small, screen)
			TouchButton.hold(button, binding.began, function()
				if binding.ended then
					binding.ended()
				end
			end)
			placed[button] = binding
		end
	end
	local function place()
		local small = Screen.isSmall()
		for button, binding in placed do
			button.Position = (if small then binding.small else binding.large) :: UDim2
		end
	end
	place()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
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
		end, false, table.unpack(binding.inputs))
	end
	addButtons()
	AbilityHud.start({ ability = CombatController.ability, ultimate = CombatController.ultimate })
end

return InputController
