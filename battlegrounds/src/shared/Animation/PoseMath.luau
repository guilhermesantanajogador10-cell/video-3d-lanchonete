--!strict
-- Amostragem e mistura de poses. Uma pose são 21 números num vetor reutilizado,
-- então animar um lutador não gera lixo de tabela por quadro.
--
-- Canais: rotação da raiz (1-3), posição da raiz (4-6) e rotação de cabeça,
-- braço direito, braço esquerdo, perna direita e perna esquerda (7-21).
-- As rotações dos membros são escritas no espaço do PERSONAGEM, não do tronco:
-- um soco reto é sempre {90, 0, 0}, por mais que o tronco gire.
--   +X leva o membro para a frente; Z abre para os lados; Y torce.

export type Pose = { number }
export type Triple = { number }
export type NamedPose = {
	Root: Triple?,
	Position: Triple?,
	Neck: Triple?,
	RightArm: Triple?,
	LeftArm: Triple?,
	RightLeg: Triple?,
	LeftLeg: Triple?,
}
export type Ease = "Linear" | "Out" | "In" | "InOut" | "Snap"
export type Key = { time: number, ease: Ease, pose: Pose }
export type Clip = { length: number, loop: boolean, keys: { Key } }

local PoseMath = {}

PoseMath.CHANNELS = 21
local ORDER = { "Root", "Position", "Neck", "RightArm", "LeftArm", "RightLeg", "LeftLeg" }

function PoseMath.newPose(): Pose
	return table.create(PoseMath.CHANNELS, 0)
end

function PoseMath.compile(named: NamedPose, base: Pose?): Pose
	local pose = if base then table.clone(base) else PoseMath.newPose()
	for index, name in ORDER do
		local triple = (named :: any)[name] :: Triple?
		if triple then
			local at = (index - 1) * 3
			pose[at + 1], pose[at + 2], pose[at + 3] = triple[1], triple[2], triple[3]
		end
	end
	return pose
end

local function ease(kind: Ease, x: number): number
	if kind == "Out" then
		return 1 - (1 - x) ^ 3
	elseif kind == "In" then
		return x * x * x
	elseif kind == "InOut" then
		return x * x * (3 - 2 * x)
	elseif kind == "Snap" then
		return 1 - (1 - x) ^ 5
	end
	return x
end

function PoseMath.sample(clip: Clip, time: number, out: Pose)
	local keys = clip.keys
	local t = if clip.loop then time % clip.length else math.clamp(time, 0, clip.length)
	local nextIndex = #keys
	for index, key in keys do
		if key.time > t then
			nextIndex = index
			break
		end
	end
	local after = keys[nextIndex]
	local before = keys[math.max(1, nextIndex - 1)]
	local span = after.time - before.time
	local alpha = if span > 0 then ease(after.ease, math.clamp((t - before.time) / span, 0, 1)) else 1
	local a, b = before.pose, after.pose
	for channel = 1, PoseMath.CHANNELS do
		out[channel] = a[channel] + (b[channel] - a[channel]) * alpha
	end
end

function PoseMath.blend(out: Pose, target: Pose, weight: number)
	for channel = 1, PoseMath.CHANNELS do
		local delta = target[channel] - out[channel]
		if channel == 2 then
			-- Giro do tronco pelo caminho curto: 332 graus e -28 são a mesma pose.
			delta -= 360 * math.round(delta / 360)
		end
		out[channel] += delta * weight
	end
end

function PoseMath.copy(from: Pose, to: Pose)
	table.move(from, 1, PoseMath.CHANNELS, 1, to)
end

function PoseMath.root(pose: Pose): CFrame
	return CFrame.new(pose[4], pose[5], pose[6])
		* CFrame.Angles(math.rad(pose[1]), math.rad(pose[2]), math.rad(pose[3]))
end

-- Rotação do membro (2 = cabeça ... 6 = perna esquerda) relativa ao tronco.
function PoseMath.limb(pose: Pose, inverseRootRotation: CFrame, joint: number): CFrame
	local at = joint * 3
	return inverseRootRotation
		* CFrame.Angles(math.rad(pose[at + 1]), math.rad(pose[at + 2]), math.rad(pose[at + 3]))
end

return PoseMath
