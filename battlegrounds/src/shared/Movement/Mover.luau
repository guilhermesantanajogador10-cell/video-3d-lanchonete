--!strict
-- Deslocamentos curtos e controlados (dash, investida, empurrão) e a sustentação
-- do voo. Roda em quem simula a física do personagem: o cliente no próprio
-- lutador, o servidor em quem está sob custódia. Um movimento por vez; o novo
-- substitui, e quando ele acaba o corpo volta a pairar, se estiver voando.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

export type Drive = {
	direction: Vector3, -- unitário; horizontal no chão
	speed: number,
	exitSpeed: number,
	duration: number,
	lift: number?, -- nil deixa a gravidade agir (ou, em voo, mantém a altura)
	shouldStop: (() -> boolean)?,
	maxHeight: number?, -- a partir daqui o movimento só segue na horizontal ou para baixo
	stages: number?, -- velocidade em degraus: menos tráfego quando o servidor move
}

export type Mover = {
	root: BasePart,
	constraint: LinearVelocity,
	align: AlignOrientation,
	connection: RBXScriptConnection?,
	hovering: Vector3?, -- velocidade de voo; nil: a gravidade age
	drivesHeight: boolean, -- o movimento atual controla também a altura
}

local FORCE = 1e6
-- No chão a velocidade horizontal é imposta. Contra uma pedra inclinada ela viraria
-- subida, e o servidor desfaz subidas acima de ServerConfig.Movement.MaxRiseSpeed.
local MAX_CLIMB = 55 -- studs/s
local RAMP_REACH = 4
local KNEE = Vector3.new(0, -1.5, 0)
local WALKABLE = 0.7 -- altura da normal: acima disto é ladeira, abaixo é pedra
local STRAIGHT = 0.003 -- abaixo disto é parede reta, que já para o corpo sozinha

local rampParams = RaycastParams.new()
rampParams.CollisionGroup = "Fighters"

local Mover = {}

-- A velocidade que a subida à frente permite: pedra para o corpo, ladeira só o freia.
-- Parar também na ladeira prenderia a investida mais rápida no próprio terreno.
local function limitClimb(root: BasePart, direction: Vector3, speed: number): number
	local hit = Workspace:Raycast(root.Position + KNEE, direction * RAMP_REACH, rampParams)
	if not hit or hit.Normal.Y < STRAIGHT then
		return speed
	end
	local climb = -speed * direction:Dot(hit.Normal) / hit.Normal.Y
	if climb <= MAX_CLIMB then
		return speed
	end
	return if hit.Normal.Y < WALKABLE then 0 else speed * MAX_CLIMB / climb
end

function Mover.new(root: BasePart, attachment: Attachment, name: string): Mover
	local constraint = Instance.new("LinearVelocity")
	constraint.Name = name
	constraint.Attachment0 = attachment
	constraint.RelativeTo = Enum.ActuatorRelativeTo.World
	constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	constraint.ForceLimitsEnabled = true
	constraint.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	constraint.Enabled = false
	constraint.Parent = root

	-- Voando, o Humanoid não segura o corpo em pé: isto segura.
	local align = Instance.new("AlignOrientation")
	align.Name = `{name}Align`
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxTorque = FORCE
	align.Responsiveness = 40
	align.Enabled = false
	align.Parent = root
	return {
		root = root,
		constraint = constraint,
		align = align,
		connection = nil,
		hovering = nil,
		drivesHeight = false,
	}
end

local function setForces(mover: Mover)
	local holdsHeight = mover.drivesHeight or mover.hovering ~= nil
	mover.constraint.MaxAxesForce = Vector3.new(FORCE, if holdsHeight then FORCE else 0, FORCE)
end

function Mover.stop(mover: Mover)
	if mover.connection then
		mover.connection:Disconnect()
		mover.connection = nil
	end
	mover.drivesHeight = false
	local velocity = mover.hovering
	if velocity then
		setForces(mover)
		mover.constraint.VectorVelocity = velocity
	end
	mover.constraint.Enabled = velocity ~= nil
end

function Mover.isPlaying(mover: Mover): boolean
	return mover.connection ~= nil
end

-- Sustenta o corpo no ar com esta velocidade e orientação; nil devolve o corpo à
-- gravidade. Um dash ou investida em curso termina antes.
function Mover.hover(mover: Mover, velocity: Vector3?, facing: CFrame?)
	mover.hovering = velocity
	if velocity and facing then
		mover.align.CFrame = facing
	end
	mover.align.Enabled = velocity ~= nil and facing ~= nil
	if mover.connection then
		setForces(mover)
	else
		Mover.stop(mover)
	end
end

function Mover.play(mover: Mover, drive: Drive)
	Mover.stop(mover)
	local constraint = mover.constraint
	local lift = drive.lift
	mover.drivesHeight = lift ~= nil
	setForces(mover)

	local elapsed = 0
	local stages = drive.stages
	local function apply()
		local alpha = math.clamp(elapsed / drive.duration, 0, 1)
		if stages then
			alpha = math.floor(alpha * stages) / stages
		end
		local speed = drive.speed + (drive.exitSpeed - drive.speed) * alpha
		if drive.shouldStop and drive.shouldStop() then
			speed = 0
		elseif not lift and not mover.hovering then
			speed = limitClimb(mover.root, drive.direction, speed)
		end
		local velocity = drive.direction * speed + Vector3.new(0, lift or 0, 0)
		if drive.maxHeight and velocity.Y > 0 and mover.root.Position.Y >= drive.maxHeight then
			velocity = Vector3.new(velocity.X, 0, velocity.Z)
		end
		constraint.VectorVelocity = velocity
	end
	apply()
	constraint.Enabled = true
	mover.connection = RunService.PreSimulation:Connect(function(dt)
		elapsed += dt
		if elapsed >= drive.duration then
			Mover.stop(mover)
		else
			apply()
		end
	end)
end

function Mover.destroy(mover: Mover)
	mover.hovering = nil
	Mover.stop(mover)
	mover.constraint:Destroy()
	mover.align:Destroy()
end

return Mover
