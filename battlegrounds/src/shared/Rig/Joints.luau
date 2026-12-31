--!strict
-- Definição das juntas do rig R6: nomes, encaixes e conversão de poses.
-- Os encaixes são os do R6 padrão, então animações feitas depois no Animation
-- Editor do Studio continuam compatíveis com este rig.

export type JointSpec = {
	name: string,
	part0: string,
	part1: string,
	c0: CFrame,
	c1: CFrame,
	socket: boolean, -- vira junta esférica no ragdoll
}

local Joints = {}

local function matrix(x: number, y: number, z: number, right: Vector3, up: Vector3, back: Vector3): CFrame
	return CFrame.fromMatrix(Vector3.new(x, y, z), right, up, back)
end

-- Eixos (colunas da matriz) usados pelo R6 clássico.
local SPINE = { Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0) }
local RIGHT = { Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(1, 0, 0) }
local LEFT = { Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0) }

local function joint(
	name: string,
	part0: string,
	part1: string,
	p0: { number },
	p1: { number },
	axes: { Vector3 },
	socket: boolean
): JointSpec
	return {
		name = name,
		part0 = part0,
		part1 = part1,
		c0 = matrix(p0[1], p0[2], p0[3], axes[1], axes[2], axes[3]),
		c1 = matrix(p1[1], p1[2], p1[3], axes[1], axes[2], axes[3]),
		socket = socket,
	}
end

-- A ordem é a mesma dos canais de pose em PoseMath.
Joints.list = table.freeze({
	joint("RootJoint", "HumanoidRootPart", "Torso", { 0, 0, 0 }, { 0, 0, 0 }, SPINE, false),
	joint("Neck", "Torso", "Head", { 0, 1, 0 }, { 0, -0.5, 0 }, SPINE, false),
	joint("Right Shoulder", "Torso", "Right Arm", { 1, 0.5, 0 }, { -0.5, 0.5, 0 }, RIGHT, true),
	joint("Left Shoulder", "Torso", "Left Arm", { -1, 0.5, 0 }, { 0.5, 0.5, 0 }, LEFT, true),
	joint("Right Hip", "Torso", "Right Leg", { 1, -1, 0 }, { 0.5, 1, 0 }, RIGHT, true),
	joint("Left Hip", "Torso", "Left Leg", { -1, -1, 0 }, { -0.5, 1, 0 }, LEFT, true),
}) :: { JointSpec }

Joints.partSizes = table.freeze({
	["HumanoidRootPart"] = Vector3.new(2, 2, 1),
	["Torso"] = Vector3.new(2, 2, 1),
	["Head"] = Vector3.new(1.25, 1.25, 1.25),
	["Right Arm"] = Vector3.new(1, 2, 1),
	["Left Arm"] = Vector3.new(1, 2, 1),
	["Right Leg"] = Vector3.new(1, 2, 1),
	["Left Leg"] = Vector3.new(1, 2, 1),
}) :: { [string]: Vector3 }

-- Part1 = Part0 * C0 * Transform * C1^-1. Como C0 e C1 têm a mesma rotação R,
-- uma rotação D escrita no espaço do corpo vira Transform = R^-1 * D * R.
function Joints.toTransform(spec: JointSpec, desired: CFrame): CFrame
	local basis = spec.c0.Rotation
	return basis:Inverse() * desired * basis
end

return Joints
