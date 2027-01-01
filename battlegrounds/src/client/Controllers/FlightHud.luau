--!strict
-- Botões que só existem durante o voo: Lock-on, em qualquer aparelho, e Descer,
-- no toque. Eles são criados ao decolar e DESTRUÍDOS ao pousar, não escondidos.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Device = require(script.Parent.Parent.Device)
local Theme = require(script.Parent.Parent.Theme)
local TouchButton = require(script.Parent.Parent.TouchButton)
local TouchLayout = require(script.Parent.Parent.TouchLayout)

export type Actions = { lock: () -> (), descend: (held: boolean) -> () }

local FlightHud = {}

local ACTIVE = Theme.DANGER
local LOCK_KEYS = { Keyboard = "T", Gamepad = "R3", Touch = "" }

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local touchGui: ScreenGui? = nil -- só o Descer: some se o jogador passar para um controle
local lockFace: TouchButton.Face? = nil
local lockKey = ""
local locked: BasePart? = nil
local marker: BillboardGui? = nil
local released: RBXScriptConnection? = nil

-- O aparelho pode mudar no meio do voo.
local function placeLock()
	local lock = lockFace
	if not lock then
		return
	end
	local kind = Device.kind()
	lockKey = LOCK_KEYS[kind]
	if kind == "Touch" then
		TouchLayout.track("LockOn", lock)
	else
		TouchLayout.untrack("LockOn")
		TouchButton.resize(lock, 1)
		lock.button.Position = UDim2.new(0.5, 0, 1, -166) -- acima da vida
	end
	FlightHud.mark(locked)
end

function FlightHud.show(actions: Actions)
	if gui then
		return
	end
	local screen = TouchLayout.screen("FlightHud", false)
	gui = screen

	local lock = TouchButton.new("LockOn", "Lock-on", screen)
	lock.button.Activated:Connect(function()
		actions.lock()
	end)
	lockFace = lock
	placeLock()

	if UserInputService.TouchEnabled then
		local touchScreen = TouchLayout.screen("FlightTouch", true)
		touchGui = touchScreen
		local descend = TouchButton.new("Descend", "Descer", touchScreen)
		TouchLayout.track("Descend", descend)
		released = TouchButton.hold(descend.button, function()
			actions.descend(true)
		end, function()
			actions.descend(false)
		end)
	end
end

-- Losango sobre quem está travado; nil tira a marca.
function FlightHud.mark(target: BasePart?)
	locked = target
	if marker then
		marker:Destroy()
		marker = nil
	end
	local lock = lockFace
	if not lock then
		return
	end
	lock.title.Text = if target then "Soltar" else "Lock-on"
	TouchButton.tint(lock, if target then ACTIVE else Theme.BONE)
	TouchButton.show(lock, if target then 1 else nil, target ~= nil, lockKey)
	if target then
		local board = Instance.new("BillboardGui")
		board.Name = "LockMarker"
		board.Adornee = target
		board.AlwaysOnTop = true
		board.Size = UDim2.fromOffset(30, 30)
		local diamond = Instance.new("Frame")
		diamond.AnchorPoint = Vector2.new(0.5, 0.5)
		diamond.Position = UDim2.fromScale(0.5, 0.5)
		diamond.Size = UDim2.fromOffset(19, 19)
		diamond.Rotation = 45
		diamond.BackgroundTransparency = 1
		diamond.Parent = board
		local stroke = Instance.new("UIStroke")
		stroke.Color = ACTIVE
		stroke.Thickness = 2.5
		stroke.Parent = diamond
		board.ResetOnSpawn = false
		board.Parent = player:WaitForChild("PlayerGui")
		marker = board
	end
end

function FlightHud.hide()
	FlightHud.mark(nil)
	if released then
		released:Disconnect()
		released = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
		lockFace = nil
		TouchLayout.untrack("LockOn")
		TouchLayout.untrack("Descend")
	end
	if touchGui then
		touchGui:Destroy()
		touchGui = nil
	end
end

-- Uma ligação só, para todos os voos.
Device.onChange(placeLock)

return FlightHud
