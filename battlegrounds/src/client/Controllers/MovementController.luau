--!strict
-- Movimento do próprio lutador: velocidade por estado, dash, investida e voo.
-- Responde aos eventos da previsão local, então reage no mesmo quadro do toque.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Types = require(ReplicatedStorage.Shared.Types)
local Aim = require(ReplicatedStorage.Shared.Combat.Aim)
local Ground = require(ReplicatedStorage.Shared.Movement.Ground)
local Mover = require(ReplicatedStorage.Shared.Movement.Mover)
local LocalFighter = require(script.Parent.Parent.LocalFighter)
local LockOnController = require(script.Parent.LockOnController)

local MovementController = {}

local STOP_DISTANCE = Config.LungeStopDistance
local INPUT_DEADZONE = 0.15
local UP = Vector3.yAxis
local FLIGHT_RESPONSE = 9 -- por segundo: quão rápido o voo atinge a velocidade pedida
-- A câmera costuma ficar um pouco acima, olhando para baixo. Sem esta faixa,
-- voar "para a frente" desceria sempre até o chão.
local LEVEL_BAND = math.rad(12)
local APPROACH = 4 -- por segundo: quão cedo freia ao chegar no alvo travado
local TAKEOFF_CLEARANCE = 6 -- com o chão a menos que isto, decolar dá um impulso

local groundParams = RaycastParams.new()
groundParams.CollisionGroup = "Fighters"

local walkSpeed = Config.WalkSpeed
local jumpPower = Config.JumpPower

-- Voo
local flying = false
local inControl = true -- falso enquanto o servidor simula o corpo
local stateScale = 1
local descending = false
local attacking = false
local velocity = Vector3.zero
local facing = -Vector3.zAxis
local takeoffUntil = 0
local flightConnection: RBXScriptConnection? = nil

local function flatUnit(v: Vector3): Vector3?
	local flat = Vector3.new(v.X, 0, v.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else nil
end

function MovementController.isJumpHeld(): boolean
	local body = LocalFighter.get()
	return (body ~= nil and body.humanoid.Jump) -- botão de toque
		or UserInputService:IsKeyDown(Enum.KeyCode.Space)
		-- Com um item do menu em foco, A é de quem escolhe.
		or GuiService.SelectedObject == nil
			and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
end

-- "Para a frente" em voo: o alvo do Lock-on ou, sem ele, a direção da câmera.
local function steerLook(body: LocalFighter.Body, camera: Camera): Vector3
	local target = LockOnController.targetPosition()
	if target then
		local offset = target - body.root.Position
		local flat = Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude < 1 then
			-- Bem acima ou abaixo do alvo: mantém o rumo em vez de girar sem parar.
			flat = flatUnit(facing) or -Vector3.zAxis
		end
		return Aim.fromVector(flat + UP * offset.Y, true)
	end
	local look = camera.CFrame.LookVector
	local pitch = math.asin(math.clamp(look.Y, -1, 1))
	pitch = math.sign(pitch) * math.max(0, math.abs(pitch) - LEVEL_BAND)
	local flat = flatUnit(look) or flatUnit(facing) or -Vector3.zAxis
	return flat * math.cos(pitch) + UP * math.sin(pitch)
end

-- Direcional convertido para as três direções; zero se ele está solto.
local function steerMove(body: LocalFighter.Body, camera: Camera, steer: Vector3): Vector3
	local move = body.humanoid.MoveDirection
	local look = flatUnit(camera.CFrame.LookVector)
	if move.Magnitude < INPUT_DEADZONE or not look then
		return Vector3.zero
	end
	local forward = move:Dot(look)
	local side = move:Dot(look:Cross(UP))
	local along = steer
	local target = LockOnController.targetPosition()
	if target and forward > 0 then
		-- Vai em linha reta até o alvo, mesmo quase na vertical: a mira do corpo tem
		-- limite de inclinação, e segui-la passaria direto por cima dele.
		local offset = target - body.root.Position
		if offset.Magnitude > 1e-3 then
			along = offset.Unit
		end
		-- Freia antes de chegar, para não atravessar o alvo de um lado para o outro.
		local remaining = math.max(0, offset.Magnitude - STOP_DISTANCE)
		forward = math.min(forward, remaining * APPROACH / Config.Flight.Speed)
	end
	local right = (flatUnit(steer) or look):Cross(UP)
	return along * forward + right * side
end

-- Direção do dash a partir do direcional, relativa à câmera. Vale igual para
-- teclado, analógico e toque. Sem direção: para a frente.
function MovementController.dashDirection(): Types.DashDirection
	local body = LocalFighter.get()
	local camera = Workspace.CurrentCamera
	if not body or not camera or body.humanoid.MoveDirection.Magnitude < INPUT_DEADZONE then
		return "Front"
	end
	local look = flatUnit(camera.CFrame.LookVector)
	local move = flatUnit(body.humanoid.MoveDirection)
	if not look or not move then
		return "Front"
	end
	local forward = move:Dot(look)
	local side = move:Dot(look:Cross(UP))
	if math.abs(side) > math.abs(forward) then
		return if side > 0 then "Right" else "Left"
	end
	return if forward >= 0 then "Front" else "Back"
end

function MovementController.dash(direction: Types.DashDirection)
	local body = LocalFighter.get()
	local camera = Workspace.CurrentCamera
	if not body or not camera then
		return
	end
	local root = body.root
	local look: Vector3? = if flying then steerLook(body, camera) else flatUnit(camera.CFrame.LookVector)
	local heading: Vector3 = Aim.direction(root.CFrame, flying)
	local travel: Vector3 = heading
	if direction ~= "Front" then
		-- Lateral e traseiro mantêm o corpo voltado para onde a câmera olha.
		heading = look or heading
		local right = (flatUnit(heading) or -Vector3.zAxis):Cross(UP)
		travel = if direction == "Back" then -heading elseif direction == "Right" then right else -right
	elseif body.humanoid.MoveDirection.Magnitude >= INPUT_DEADZONE then
		local move = if flying and look then steerMove(body, camera, look) else body.humanoid.MoveDirection
		if move.Magnitude > 1e-3 then
			heading = Aim.fromVector(move, flying)
			travel = heading
		end
	end
	root.CFrame = CFrame.lookAlong(root.Position, heading)
	facing = heading

	local spec = Config.Dash[direction]
	Mover.play(body.mover, {
		direction = travel,
		speed = spec.speed,
		exitSpeed = spec.exitSpeed,
		duration = spec.duration,
		maxHeight = if flying then Config.Flight.Ceiling else nil,
	})
end

local function somethingInFront(body: LocalFighter.Body): boolean
	local origin = body.root.Position
	local look = body.root.CFrame.LookVector
	for _, model in CollectionService:GetTagged("Fighter") do
		local root = (model :: Model).PrimaryPart
		if root and model ~= body.model then
			local offset = root.Position - origin
			if offset.Magnitude < STOP_DISTANCE and offset:Dot(look) > 0 then
				return true
			end
		end
	end
	return false
end

function MovementController.lunge(motion: Types.MotionSpec)
	local body = LocalFighter.get()
	if not body then
		return
	end
	Mover.play(body.mover, {
		direction = Aim.direction(body.root.CFrame, flying),
		speed = motion.speed,
		exitSpeed = motion.speed,
		duration = motion.duration,
		lift = if motion.lift ~= 0 then motion.lift else nil,
		maxHeight = if flying then Config.Flight.Ceiling else nil,
		shouldStop = if motion.stopAtTarget
			then function()
				return somethingInFront(body)
			end
			else nil,
	})
end

-- O servidor escolheu onde o teletransporte termina; o corpo é deste cliente.
function MovementController.arrive(frame: CFrame)
	local body = LocalFighter.get()
	if body then
		Mover.stop(body.mover)
		body.root.CFrame = frame
		body.root.AssemblyLinearVelocity = Vector3.zero
		facing = frame.LookVector
		velocity = Vector3.zero
	end
end

function MovementController.stop()
	local body = LocalFighter.get()
	if body then
		Mover.stop(body.mover)
	end
end

-------------------------------------------------------------------------------
-- Voo
-------------------------------------------------------------------------------

function MovementController.setDescending(held: boolean)
	descending = held
end

-- Cada golpe em voo começa voltado para o alvo travado. Dali em diante o corpo não
-- acompanha mais o alvo: quem desvia, desviou.
function MovementController.aimAtTarget()
	local body = LocalFighter.get()
	local camera = Workspace.CurrentCamera
	if flying and body and camera and LockOnController.targetPosition() then
		facing = steerLook(body, camera)
		body.root.CFrame = CFrame.lookAlong(body.root.Position, facing)
	end
end

local function updateFacing(body: LocalFighter.Body, camera: Camera, steer: Vector3, move: Vector3)
	if not body.humanoid.AutoRotate then
		return
	elseif LockOnController.targetPosition() then
		if not attacking then
			facing = steer
		end
	elseif move.Magnitude > 1e-3 then
		facing = Aim.fromVector(move, true)
	else
		-- Parado, o corpo mantém o rumo e a câmera ainda mira para cima e para baixo.
		local flat = flatUnit(facing) or -Vector3.zAxis
		local ahead = flat:Dot(flatUnit(camera.CFrame.LookVector) or flat)
		facing = Aim.fromVector(flat + UP * math.tan(math.asin(steer.Y)) * ahead, true)
	end
end

local function fly(dt: number)
	local body = LocalFighter.get()
	local camera = Workspace.CurrentCamera
	if not body or not camera or not inControl then
		return
	end
	-- O estado Physics não aplica força nem sai sozinho; quem voa é o Mover. Ao
	-- devolver o corpo, o servidor pode ter deixado outro estado.
	if body.humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		body.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end

	local steer = steerLook(body, camera)
	local move = steerMove(body, camera, steer)
	updateFacing(body, camera, steer, move)

	local climb = (if MovementController.isJumpHeld() then 1 else 0) - (if descending then 1 else 0)
	local wanted = move + UP * climb
	if wanted.Magnitude > 1 then
		wanted = wanted.Unit
	end
	local goal = wanted * Config.Flight.Speed * stateScale
	velocity = velocity:Lerp(goal, 1 - math.exp(-FLIGHT_RESPONSE * dt))

	local vertical = velocity.Y
	if Workspace:GetServerTimeNow() < takeoffUntil then
		vertical = math.max(vertical, Config.Flight.TakeoffSpeed)
	end
	-- Freia antes do teto em vez de bater nele, e desce quem foi parar acima.
	vertical = math.min(vertical, (Config.Flight.Ceiling - body.root.Position.Y) * 4)
	Mover.hover(
		body.mover,
		Vector3.new(velocity.X, vertical, velocity.Z),
		CFrame.lookAlong(Vector3.zero, facing)
	)
end

local function leaveAir(body: LocalFighter.Body)
	Mover.hover(body.mover, nil)
	if not inControl then
		return
	end
	-- Em pé e sem o embalo do voo: inclinado, o Humanoid tombaria; rápido demais,
	-- o servidor veria uma queda impossível.
	local root = body.root
	root.CFrame = CFrame.lookAlong(root.Position, flatUnit(facing) or -Vector3.zAxis)
	local current = root.AssemblyLinearVelocity
	local flat = Vector3.new(current.X, 0, current.Z)
	if flat.Magnitude > Config.WalkSpeed then
		flat = flat.Unit * Config.WalkSpeed
	end
	root.AssemblyLinearVelocity = flat + UP * math.min(current.Y, 0)
	root.AssemblyAngularVelocity = Vector3.zero
	body.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
end

function MovementController.setFlying(active: boolean)
	local body = LocalFighter.get()
	flying = active
	descending = false
	if flightConnection then
		flightConnection:Disconnect()
		flightConnection = nil
	end
	if not body then
		return
	elseif active then
		velocity = body.root.AssemblyLinearVelocity
		if velocity.Magnitude > Config.Flight.Speed then
			velocity = velocity.Unit * Config.Flight.Speed
		end
		facing = Aim.direction(body.root.CFrame, false)
		-- Caindo perto do chão, o embalo da queda o tocaria e o voo acabaria na hora.
		local reach = TAKEOFF_CLEARANCE + math.max(0, -velocity.Y) / FLIGHT_RESPONSE
		local below = Workspace:Raycast(body.root.Position, UP * -reach, groundParams)
		if below or not Ground.isAirborne(body.root) then
			velocity = Vector3.new(velocity.X, 0, velocity.Z)
			takeoffUntil = Workspace:GetServerTimeNow() + Config.Flight.TakeoffTime
		else
			takeoffUntil = 0
		end
		flightConnection = RunService.PreSimulation:Connect(fly)
	else
		leaveAir(body)
	end
end

function MovementController.applyState(state: Types.FighterState, canTurn: boolean)
	local body = LocalFighter.get()
	if not body then
		return
	end
	local humanoid = body.humanoid
	stateScale = Config.StateSpeed[state]
	walkSpeed = Config.WalkSpeed * stateScale
	jumpPower = if state == "Free" then Config.JumpPower else Config.LockedJumpPower
	humanoid.WalkSpeed = walkSpeed
	humanoid.JumpPower = jumpPower
	humanoid.AutoRotate = state == "Free" or state == "Blocking" or (state == "Attacking" and canTurn)
	if state ~= "Dashing" and state ~= "Attacking" then
		Mover.stop(body.mover)
	end

	attacking = state == "Attacking"
	inControl = state == "Free" or state == "Blocking" or state == "Attacking" or state == "Dashing"
	if inControl and not flying and humanoid:GetState() == Enum.HumanoidStateType.Physics then
		-- Derrubado em pleno voo: o Humanoid ficou em Physics e não andaria mais.
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	elseif flying and not inControl then
		-- O servidor assumiu o corpo, e é ele quem o sustenta no ar.
		Mover.hover(body.mover, nil)
		velocity = Vector3.zero
		facing = Aim.direction(body.root.CFrame, false)
	end
end

-- O servidor escreve essas propriedades ao tomar e devolver o controle. O valor
-- chega atrasado e pode cair em cima de uma ação já prevista: vale a previsão.
function MovementController.start()
	LocalFighter.onSpawn(function(body)
		local humanoid = body.humanoid
		humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
			if humanoid.WalkSpeed ~= walkSpeed then
				humanoid.WalkSpeed = walkSpeed
			end
		end)
		humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
			-- Propriedade de 32 bits: 0,01 volta um pouco diferente.
			if math.abs(humanoid.JumpPower - jumpPower) > 1e-3 then
				humanoid.JumpPower = jumpPower
			end
		end)
	end)
end

return MovementController
