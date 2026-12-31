--!strict
-- Deslocamentos curtos e controlados (dash, investida, empurrão).
-- Roda em quem simula a física do personagem: o cliente no próprio lutador, o
-- servidor em quem está sob custódia. Um movimento por vez; o novo substitui.

local RunService = game:GetService("RunService")

export type Drive = {
	direction: Vector3, -- horizontal, unitário
	speed: number,
	exitSpeed: number,
	duration: number,
	lift: number?, -- nil deixa a gravidade agir
	shouldStop: (() -> boolean)?,
	stages: number?, -- velocidade em degraus: menos tráfego quando o servidor move
}

export type Mover = {
	root: BasePart,
	constraint: LinearVelocity,
	connection: RBXScriptConnection?,
}

local FORCE = 1e6

local Mover = {}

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
	return { root = root, constraint = constraint, connection = nil }
end

function Mover.stop(mover: Mover)
	if mover.connection then
		mover.connection:Disconnect()
		mover.connection = nil
	end
	mover.constraint.Enabled = false
end

function Mover.play(mover: Mover, drive: Drive)
	Mover.stop(mover)
	local constraint = mover.constraint
	local lift = drive.lift
	constraint.MaxAxesForce = Vector3.new(FORCE, if lift then FORCE else 0, FORCE)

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
		end
		constraint.VectorVelocity = drive.direction * speed + Vector3.new(0, lift or 0, 0)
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
	Mover.stop(mover)
	mover.constraint:Destroy()
end

return Mover
