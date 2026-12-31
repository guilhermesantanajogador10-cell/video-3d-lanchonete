--!strict
-- Movimento do próprio lutador: velocidade por estado, dash e investida.
-- Responde aos eventos da previsão local, então reage no mesmo quadro do toque.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Types = require(ReplicatedStorage.Shared.Types)
local Mover = require(ReplicatedStorage.Shared.Movement.Mover)
local LocalFighter = require(script.Parent.Parent.LocalFighter)

local MovementController = {}

local STOP_DISTANCE = 3.6
local INPUT_DEADZONE = 0.15

local walkSpeed = Config.WalkSpeed
local jumpPower = Config.JumpPower

local function flatUnit(v: Vector3): Vector3?
	local flat = Vector3.new(v.X, 0, v.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else nil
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
	local side = move:Dot(look:Cross(Vector3.yAxis))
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
	local facing = flatUnit(root.CFrame.LookVector) or -Vector3.zAxis
	local travel = facing
	if direction ~= "Front" then
		-- Lateral e traseiro mantêm o corpo voltado para onde a câmera olha.
		facing = flatUnit(camera.CFrame.LookVector) or facing
		local right = facing:Cross(Vector3.yAxis)
		travel = if direction == "Back" then -facing elseif direction == "Right" then right else -right
	elseif body.humanoid.MoveDirection.Magnitude >= INPUT_DEADZONE then
		facing = flatUnit(body.humanoid.MoveDirection) or facing
		travel = facing
	end
	root.CFrame = CFrame.lookAlong(root.Position, facing)

	local spec = Config.Dash[direction]
	Mover.play(body.mover, {
		direction = travel,
		speed = spec.speed,
		exitSpeed = spec.exitSpeed,
		duration = spec.duration,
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
		direction = flatUnit(body.root.CFrame.LookVector) or -Vector3.zAxis,
		speed = motion.speed,
		exitSpeed = motion.speed,
		duration = motion.duration,
		lift = if motion.lift ~= 0 then motion.lift else nil,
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
	end
end

function MovementController.stop()
	local body = LocalFighter.get()
	if body then
		Mover.stop(body.mover)
	end
end

function MovementController.applyState(state: Types.FighterState, canTurn: boolean)
	local body = LocalFighter.get()
	if not body then
		return
	end
	local humanoid = body.humanoid
	walkSpeed = Config.WalkSpeed * Config.StateSpeed[state]
	jumpPower = if state == "Free" then Config.JumpPower else Config.LockedJumpPower
	humanoid.WalkSpeed = walkSpeed
	humanoid.JumpPower = jumpPower
	humanoid.AutoRotate = state == "Free" or state == "Blocking" or (state == "Attacking" and canTurn)
	if state ~= "Dashing" and state ~= "Attacking" then
		Mover.stop(body.mover)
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
