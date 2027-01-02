--!strict
-- Efeitos de tela do próprio jogador: impact frame, zoom de impacto e de
-- velocidade, e a cinemática da transformação. Nada aqui tira o controle do
-- jogador nem gira a câmera. O laço por quadro só existe enquanto há efeito.
--
-- Atributos do LocalPlayer: ImpactFrames = false desliga todos os clarões; ShakeScale
-- (0 a 1) também vale para o zoom.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ScreenEffects = {}

-- Intervalo mínimo entre clarões. Piscar mais que três vezes por segundo pode fazer
-- mal a quem tem epilepsia fotossensível, e isto vale também para o clarão no corpo.
local FRAME_GAP = 0.5
local FRAME_HARD = 0.05 -- preto e branco duro
local FRAME_SOFT = 0.11 -- volta ao normal
local SPEED_ZOOM = 9 -- graus
local PUNCH_RETURN = 9 -- por segundo

local GATHER = 0.38 -- mesmo instante em que a animação abre os braços
local CINEMATIC = 1.15
local BAR_HEIGHT = 0.11
local BAR_TIME = 0.14

local player = Players.LocalPlayer
local tint: ColorCorrectionEffect
local bars: ScreenGui
local top: Frame, bottom: Frame

local connection: RBXScriptConnection? = nil
local baseFov = 70
local punch = 0
local speed, speedGoal = 0, 0
local frameAge = math.huge
local frameColor = Color3.new(1, 1, 1)
local bodyFlashAt = -math.huge
local sceneAge: number? = nil
local sceneZoom = 0
local hasOpened = false

local function motionScale(): number
	return math.clamp((player:GetAttribute("ShakeScale") :: number?) or 1, 0, 1)
end

local function setTint(saturation: number, contrast: number, brightness: number, color: Color3)
	tint.Enabled = true
	tint.Saturation = saturation
	tint.Contrast = contrast
	tint.Brightness = brightness
	tint.TintColor = color
end

local function closeScene()
	sceneAge = nil
	bars.Enabled = false
end

-- Devolve o zoom da cena neste instante.
local function updateScene(age: number): number
	local shown = math.clamp(math.min(age, CINEMATIC - age) / BAR_TIME, 0, 1)
	top.Size = UDim2.fromScale(1, BAR_HEIGHT * shown)
	bottom.Size = UDim2.fromScale(1, BAR_HEIGHT * shown)
	if age < GATHER then
		local pull = 1 - (1 - age / GATHER) ^ 3
		setTint(-0.55 * pull, 0.15 * pull, -0.1 * pull, Color3.new(1, 1, 1))
		return -16 * pull
	elseif not hasOpened then
		hasOpened = true
		punch = 20
		if frameAge >= FRAME_GAP then
			frameAge = 0
		end
	end
	return 0
end

local function update(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	tint.Enabled = false
	sceneZoom = 0
	if sceneAge then
		local age = sceneAge + dt
		sceneAge = age
		if age >= CINEMATIC then
			closeScene()
		else
			sceneZoom = updateScene(age)
		end
	end

	frameAge += dt
	if player:GetAttribute("ImpactFrames") ~= false then
		if frameAge < FRAME_HARD then
			setTint(-1, 1.1, 0.12, Color3.new(1, 1, 1))
		elseif frameAge < FRAME_SOFT then
			setTint(-0.5, 0.35, 0.04, frameColor)
		end
	end

	punch *= math.exp(-PUNCH_RETURN * dt)
	speed += (speedGoal - speed) * (1 - math.exp(-5 * dt))
	if math.abs(punch) < 0.05 then
		punch = 0
	end
	if speedGoal == 0 and speed < 0.01 then
		speed = 0
	end
	camera.FieldOfView = math.clamp(baseFov + (sceneZoom + punch + speed * SPEED_ZOOM) * motionScale(), 30, 110)

	-- Aqui a cor e o campo de visão já voltaram ao normal. O laço também mede o intervalo
	-- entre clarões, então só para depois dele.
	if punch == 0 and speed == 0 and not sceneAge and frameAge >= FRAME_GAP then
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
end

local function wake()
	local camera = Workspace.CurrentCamera
	if not connection and camera then
		baseFov = camera.FieldOfView
		connection = RunService.PreRender:Connect(update)
	end
end

-- Clarão curto em preto e branco no acerto forte.
function ScreenEffects.impactFrame(color: Color3)
	if frameAge >= FRAME_GAP then
		frameAge = 0
		frameColor = color
		wake()
	end
end

-- O jogador aceita clarões?
function ScreenEffects.flashesOn(): boolean
	return player:GetAttribute("ImpactFrames") ~= false
end

-- O clarão no corpo atingido pode acender agora? Se puder, conta como aceso.
function ScreenEffects.allowsFlash(): boolean
	local now = os.clock()
	if not ScreenEffects.flashesOn() or now - bodyFlashAt < FRAME_GAP or frameAge < FRAME_GAP then
		return false
	end
	bodyFlashAt = now
	return true
end

-- Zoom instantâneo que volta sozinho. Negativo aproxima.
function ScreenEffects.punch(degrees: number)
	punch = math.clamp(punch + degrees, -14, 20)
	wake()
end

-- 0 a 1: quanto o campo de visão abre com a velocidade do voo.
function ScreenEffects.setSpeed(amount: number)
	speedGoal = amount
	if amount > 0 then
		wake()
	end
end

-- Faixas, aproximação e abertura. O jogador continua no controle, e qualquer ação
-- dele encerra a cena.
function ScreenEffects.cinematic(color: Color3)
	sceneAge = 0
	hasOpened = false
	frameColor = color
	bars.Enabled = true
	wake()
end

function ScreenEffects.endCinematic()
	if sceneAge then
		closeScene()
		punch += sceneZoom -- o zoom volta aos poucos, sem salto
		sceneZoom = 0
	end
end

function ScreenEffects.start()
	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "ImpactFrame"
	tint.Enabled = false
	tint.Parent = Workspace.CurrentCamera

	bars = Instance.new("ScreenGui")
	bars.Name = "Cinematic"
	bars.ResetOnSpawn = false
	bars.ScreenInsets = Enum.ScreenInsets.None -- até as bordas, mesmo com recorte de câmera
	bars.ClipToDeviceSafeArea = false
	bars.DisplayOrder = -10 -- atrás dos botões: eles continuam visíveis e usáveis
	bars.Enabled = false
	local function bar(anchorY: number): Frame
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0, anchorY)
		frame.Position = UDim2.fromScale(0, anchorY)
		frame.Size = UDim2.fromScale(1, 0)
		frame.BackgroundColor3 = Color3.new(0, 0, 0)
		frame.BorderSizePixel = 0
		frame.Parent = bars
		return frame
	end
	top, bottom = bar(0), bar(1)
	bars.Parent = player:WaitForChild("PlayerGui")
end

return ScreenEffects
