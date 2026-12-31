--!strict
-- Tremor de câmera ajustável. Usa Humanoid.CameraOffset em vez de mexer no
-- CFrame da câmera: o controle padrão parte do CFrame anterior, e girá-lo aqui
-- faria a mira derivar a cada golpe.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalFighter = require(script.Parent.Parent.LocalFighter)

local CameraController = {}

local DECAY = 2.6 -- por segundo
local AMPLITUDE = 0.75 -- studs no máximo
local FREQUENCY = 17

local player = Players.LocalPlayer
local trauma = 0
local connection: RBXScriptConnection? = nil

local function setOffset(offset: Vector3)
	local body = LocalFighter.get()
	if body then
		body.humanoid.CameraOffset = offset
	end
end

-- LocalPlayer:SetAttribute("ShakeScale", 0..1); 0 desliga por completo.
local function scale(): number
	return math.clamp((player:GetAttribute("ShakeScale") :: number?) or 1, 0, 1)
end

local function update(dt: number)
	trauma = math.max(0, trauma - DECAY * dt)
	if trauma == 0 then
		-- Sem tremor não fica nada rodando por quadro.
		if connection then
			connection:Disconnect()
			connection = nil
		end
		setOffset(Vector3.zero)
		return
	end
	local power = trauma * trauma * AMPLITUDE * scale()
	local t = os.clock() * FREQUENCY
	setOffset(Vector3.new(math.noise(t, 0), math.noise(0, t), math.noise(t, t)) * 2 * power)
end

function CameraController.shake(amount: number)
	trauma = math.min(1, trauma + amount)
	if not connection then
		connection = RunService.PreRender:Connect(update)
	end
end

return CameraController
