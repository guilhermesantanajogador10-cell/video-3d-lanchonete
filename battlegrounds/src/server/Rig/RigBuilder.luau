--!strict
-- Constrói o rig R6 por código. Corpo provisório da Fase 1: sem catálogo, sem
-- upload e igual para jogadores e bonecos de treino.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Joints = require(ReplicatedStorage.Shared.Rig.Joints)
local Identity = require(ReplicatedStorage.Shared.Characters.Identity)

local RigBuilder = {}

local SOCKET_PREFIX = "Socket_"
local COLLIDER = "RagdollCollider"

local function makePart(name: string, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Joints.partSizes[name]
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function addSocket(motor: Motor6D, spec: Joints.JointSpec, part0: BasePart, part1: BasePart)
	-- Eixo X do attachment aponta para o membro: o cone de giro fica natural.
	local down = CFrame.Angles(0, 0, math.rad(-90))
	local a0 = Instance.new("Attachment")
	a0.Name = `{SOCKET_PREFIX}{spec.name}_0`
	a0.CFrame = CFrame.new(spec.c0.Position) * down
	a0.Parent = part0
	local a1 = Instance.new("Attachment")
	a1.Name = `{SOCKET_PREFIX}{spec.name}_1`
	a1.CFrame = CFrame.new(spec.c1.Position) * down
	a1.Parent = part1

	local socket = Instance.new("BallSocketConstraint")
	socket.Name = SOCKET_PREFIX .. spec.name
	socket.Attachment0 = a0
	socket.Attachment1 = a1
	socket.LimitsEnabled = true
	socket.UpperAngle = 80
	socket.TwistLimitsEnabled = true
	socket.TwistLowerAngle = -35
	socket.TwistUpperAngle = 35
	socket.Enabled = false
	socket.Parent = motor.Parent
end

-- O Humanoid reescreve CanCollide dos membros do R6 o tempo todo. Quem colide no
-- ragdoll é esta peça presa ao membro, que o Humanoid não conhece.
local function addCollider(limb: Part)
	local collider = Instance.new("Part")
	collider.Name = COLLIDER
	collider.Size = limb.Size * 0.8
	collider.CFrame = limb.CFrame
	collider.Transparency = 1
	collider.Massless = true
	collider.CanCollide = false
	collider.CanQuery = false
	collider.CanTouch = false
	local weld = Instance.new("Weld")
	weld.Part0 = limb
	weld.Part1 = collider
	weld.Parent = collider
	collider.Parent = limb
end

local function colorsOf(kitId: string): { [string]: Color3 }
	local palette = Identity[kitId].palette
	return {
		["HumanoidRootPart"] = palette.primary,
		["Torso"] = palette.primary,
		["Head"] = palette.skin,
		["Right Arm"] = palette.skin,
		["Left Arm"] = palette.skin,
		["Right Leg"] = palette.secondary,
		["Left Leg"] = palette.secondary,
	}
end

-- Transforma um corpo já montado no de outro personagem.
function RigBuilder.dress(model: Model, kitId: string)
	for name, color in colorsOf(kitId) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Color = color
		end
	end
	model:SetAttribute("Kit", kitId)
end

function RigBuilder.build(kitId: string): Model
	local colors = colorsOf(kitId)

	local model = Instance.new("Model")
	model.Name = "Fighter"
	local parts: { [string]: Part } = {}
	for name in Joints.partSizes do
		parts[name] = makePart(name, colors[name], model)
	end
	local root = parts["HumanoidRootPart"]
	root.Transparency = 1
	root.CanCollide = false
	parts["Head"].Shape = Enum.PartType.Ball

	root.CFrame = CFrame.new(0, 3, 0)
	for _, spec in Joints.list do
		local part0, part1 = parts[spec.part0], parts[spec.part1]
		part1.CFrame = part0.CFrame * spec.c0 * spec.c1:Inverse()
		local motor = Instance.new("Motor6D")
		motor.Name = spec.name
		motor.C0 = spec.c0
		motor.C1 = spec.c1
		motor.Part0 = part0
		motor.Part1 = part1
		motor.Parent = part0
		if spec.socket then
			addSocket(motor, spec, part0, part1)
			addCollider(part1)
		end
	end

	local rootAttachment = Instance.new("Attachment")
	rootAttachment.Name = "RootAttachment"
	rootAttachment.Parent = root

	-- Pontos de rastro nas mãos e nos pés, usados pelos efeitos de golpe.
	for _, limb in { "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		for index, y in { -0.35, -1 } do
			local attachment = Instance.new("Attachment")
			attachment.Name = `Trail{index - 1}`
			attachment.Position = Vector3.new(0, y, 0)
			attachment.Parent = parts[limb]
		end
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	humanoid.UseJumpPower = true
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid.HealthDisplayDistance = 80
	humanoid.NameDisplayDistance = 80
	humanoid.Parent = model

	model.PrimaryPart = root
	-- O modelo entra e sai do streaming inteiro: nunca sobra metade de um lutador.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Kit", kitId)
	return model
end

export type RagdollRig = {
	motors: { Motor6D },
	sockets: { BallSocketConstraint },
	limbs: { BasePart },
	colliders: { BasePart },
}

-- Localiza uma vez as peças do ragdoll; ligar e desligar vira só um laço curto.
function RigBuilder.ragdollRig(model: Model): RagdollRig
	local rig: RagdollRig = { motors = {}, sockets = {}, limbs = {}, colliders = {} }
	for _, spec in Joints.list do
		if spec.socket then
			local part0 = model:FindFirstChild(spec.part0) :: BasePart
			table.insert(rig.motors, part0:FindFirstChild(spec.name) :: Motor6D)
			table.insert(rig.sockets, part0:FindFirstChild(SOCKET_PREFIX .. spec.name) :: BallSocketConstraint)
			local limb = model:FindFirstChild(spec.part1) :: BasePart
			table.insert(rig.limbs, limb)
			table.insert(rig.colliders, limb:FindFirstChild(COLLIDER) :: BasePart)
		end
	end
	return rig
end

return RigBuilder
