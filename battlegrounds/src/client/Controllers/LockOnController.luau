--!strict
-- Lock-on: escolhe um adversário, gira a câmera até ele com suavidade e diz ao
-- movimento para onde o corpo olha. Só existe durante o voo. É todo local: o
-- servidor não sabe do alvo, e nenhum golpe persegue ninguém por causa dele.
--
-- A câmera padrão do Roblox parte da direção em que a câmera está. Por isso dá
-- para girá-la logo depois dela: no quadro seguinte ela continua dali, e soltar
-- o alvo não provoca salto.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalFighter = require(script.Parent.Parent.LocalFighter)
local FlightHud = require(script.Parent.FlightHud)

local LockOnController = {}

local SELECT_RANGE = 140
local RELEASE_RANGE = 180 -- folga: na beirada do alcance o alvo não pisca
local STEP_NAME = "LockOnCamera"
local RESPONSE = 7 -- por segundo; maior = câmera mais presa ao alvo
local MAX_TURN = math.rad(260) -- por segundo
local TILT_DOWN = math.rad(8) -- o alvo aparece acima do próprio personagem
local MAX_PITCH = math.rad(60)
local STEADY_DISTANCE = 4 -- colado no alvo a direção oscila: a câmera espera

local flying = false
local target: Model? = nil

local function rootOf(model: Model): BasePart?
	return model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function isAlive(model: Model): boolean
	return model:IsDescendantOf(Workspace) and model:GetAttribute("State") ~= "Dead"
end

-- Prefere quem está no centro da tela; entre parecidos, o mais perto.
local function findTarget(body: LocalFighter.Body, look: Vector3): Model?
	local best: Model?, bestScore = nil, math.huge
	for _, item in CollectionService:GetTagged("Fighter") do
		local model = item :: Model
		local root = rootOf(model)
		if root and model ~= body.model and isAlive(model) then
			local offset = root.Position - body.root.Position
			local distance = offset.Magnitude
			if distance <= SELECT_RANGE and distance > 1e-3 then
				local score = (distance + 10) * (1 + 3 * (1 - offset.Unit:Dot(look)))
				if score < bestScore then
					best, bestScore = model, score
				end
			end
		end
	end
	return best
end

-- Raiz do alvo, ou nil se ele deixou de valer.
local function currentRoot(): BasePart?
	local body, model = LocalFighter.get(), target
	local root = model and isAlive(model) and rootOf(model) or nil
	if body and root and (root.Position - body.root.Position).Magnitude <= RELEASE_RANGE then
		return root
	end
	return nil
end

local function release()
	if target then
		target = nil
		RunService:UnbindFromRenderStep(STEP_NAME)
		FlightHud.mark(nil)
	end
end

-- Diferença entre dois ângulos pelo caminho curto.
local function gap(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

local function updateCamera(dt: number)
	local root = currentRoot()
	local camera = Workspace.CurrentCamera
	if not root then
		release()
		return
	elseif not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local focus = camera.Focus.Position
	local offset = root.Position - focus
	local flat = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
	local look = camera.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local pitch = math.asin(math.clamp(look.Y, -1, 1))
	local turnYaw = gap(yaw, math.atan2(-offset.X, -offset.Z))
	local turnPitch = math.clamp(math.atan2(offset.Y, flat) - TILT_DOWN, -MAX_PITCH, MAX_PITCH) - pitch
	-- O limite vale para o giro total: em diagonal não pode ser mais rápido.
	local share = 1 - math.exp(-RESPONSE * dt)
	local total = math.sqrt(turnYaw * turnYaw + turnPitch * turnPitch)
	if total > 0 then
		share = math.min(share, MAX_TURN * dt / total)
	end
	-- Volta a girar aos poucos quando o alvo se afasta.
	share *= math.clamp((flat - STEADY_DISTANCE) / STEADY_DISTANCE, 0, 1)
	yaw += turnYaw * share
	pitch += turnPitch * share
	local distance = (camera.CFrame.Position - focus).Magnitude
	camera.CFrame = CFrame.new(focus)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(pitch, 0, 0)
		* CFrame.new(0, 0, distance)
end

function LockOnController.toggle()
	local body, camera = LocalFighter.get(), Workspace.CurrentCamera
	if target then
		release()
	elseif flying and body and camera then
		local model = findTarget(body, camera.CFrame.LookVector)
		if model then
			target = model
			FlightHud.mark(rootOf(model))
			RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, updateCamera)
		end
	end
end

function LockOnController.targetPosition(): Vector3?
	local root = currentRoot()
	return if root then root.Position else nil
end

-- O Lock-on só pode ser usado agora?
function LockOnController.isAvailable(): boolean
	return flying
end

function LockOnController.setFlying(active: boolean, descend: (held: boolean) -> ())
	flying = active
	if active then
		FlightHud.show({ lock = LockOnController.toggle, descend = descend })
	else
		release()
		FlightHud.hide()
	end
end

return LockOnController
