--!strict
-- Efeitos das habilidades, montados só com geometria e Beams: nenhuma textura
-- ou malha externa. Tudo sai de reservas reaproveitadas, e o laço por quadro só
-- existe enquanto há efeito na tela.
--
-- Quem chama é o EffectsController, pelos marcadores (cues) de cada golpe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage.Shared.Types)
local Aim = require(ReplicatedStorage.Shared.Combat.Aim)

export type Context = {
	model: Model,
	root: BasePart,
	attack: Types.AttackSpec?,
	color: Color3,
	quality: number, -- 1 a 3
	alive: () -> boolean, -- falso quando o golpe foi interrompido
}

type Effect = {
	elapsed: number,
	duration: number,
	step: (alpha: number, elapsed: number, dt: number) -> (),
	finish: () -> (),
	alive: (() -> boolean)?,
}
type Ribbon = { beam: Beam, a0: Attachment, a1: Attachment }

local AbilityEffects = {}

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local ARC = 4 / 3 -- alça de Bézier que faz um semicírculo
local LIMBS = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local MAX_RIBBONS = 90
local MAX_PARTS = 70
local RESERVED_PARTS = 16 -- só para raio, carga e dragão: um golpe nunca fica invisível

-- Transparências prontas em 33 degraus: criar uma por faixa e por quadro geraria
-- lixo sem parar.
local VEIL_STEPS = 32
local veils: { NumberSequence } = {}
for step = 0, VEIL_STEPS do
	veils[step + 1] = NumberSequence.new(step / VEIL_STEPS)
end

local function veil(transparency: number): NumberSequence
	return veils[math.floor(math.clamp(transparency, 0, 1) * VEIL_STEPS + 0.5) + 1]
end

local stage: Part -- fica na origem: attachment local = posição no mundo
local ribbonPool: { Ribbon } = {}
local partPool: { Part } = {}
local ribbonCount, partCount = 0, 0
local effects: { Effect } = {}
local connection: RBXScriptConnection? = nil
local auras: { [Model]: { Instance } } = {}

local wallParams = RaycastParams.new()
wallParams.CollisionGroup = "Fighters"

-------------------------------------------------------------------------------
-- Reservas
-------------------------------------------------------------------------------

-- Acima do teto devolve nil: numa briga cheia some enfeite, não FPS.
local function takeRibbon(color: Color3, width0: number, width1: number): Ribbon?
	local ribbon = table.remove(ribbonPool)
	if not ribbon then
		if ribbonCount >= MAX_RIBBONS then
			return nil
		end
		ribbonCount += 1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent = stage
		a1.Parent = stage
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Segments = 14
		beam.Parent = stage
		ribbon = { beam = beam, a0 = a0, a1 = a1 }
	end
	local result = ribbon :: Ribbon
	result.beam.Color = ColorSequence.new(color)
	result.beam.Width0 = width0
	result.beam.Width1 = width1
	result.beam.CurveSize0 = 0
	result.beam.CurveSize1 = 0
	result.beam.Transparency = veil(0)
	result.beam.Enabled = true
	return result
end

local function giveRibbon(ribbon: Ribbon?)
	if ribbon then
		ribbon.beam.Enabled = false
		table.insert(ribbonPool, ribbon)
	end
end

local function takePart(shape: Enum.PartType, color: Color3, isExtra: boolean?): Part?
	if isExtra and partCount - #partPool >= MAX_PARTS - RESERVED_PARTS then
		return nil
	end
	local part = table.remove(partPool)
	if not part then
		if partCount >= MAX_PARTS then
			return nil
		end
		partCount += 1
		part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
	end
	local result = part :: Part
	result.Shape = shape
	result.Color = color
	result.Transparency = 0
	result.Parent = Workspace.CurrentCamera
	return result
end

local function givePart(part: Part?)
	if part then
		part.Parent = nil
		table.insert(partPool, part)
	end
end

local function onFrame(dt: number)
	for index = #effects, 1, -1 do
		local effect = effects[index]
		effect.elapsed += dt
		local alive = effect.alive
		if effect.elapsed >= effect.duration or (alive and not alive()) then
			effects[index] = effects[#effects]
			effects[#effects] = nil
			effect.finish()
		else
			effect.step(effect.elapsed / effect.duration, effect.elapsed, dt)
		end
	end
	if #effects == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function run(
	duration: number,
	step: (number, number, number) -> (),
	finish: () -> (),
	alive: (() -> boolean)?
)
	table.insert(effects, { elapsed = 0, duration = duration, step = step, finish = finish, alive = alive })
	step(0, 0, 0)
	if not connection then
		connection = RunService.PreRender:Connect(onFrame)
	end
end

-------------------------------------------------------------------------------
-- Peças básicas
-------------------------------------------------------------------------------

local function place(ribbon: Ribbon, from: Vector3, to: Vector3, tangent0: Vector3, tangent1: Vector3, handle: number)
	-- O eixo X do attachment é a tangente da curva.
	local function frame(position: Vector3, tangent: Vector3): CFrame
		local other = if math.abs(tangent.Y) > 0.9 then Vector3.xAxis else UP
		local z = tangent:Cross(other).Unit
		return CFrame.fromMatrix(position, tangent, z:Cross(tangent), z)
	end
	ribbon.a0.CFrame = frame(from, tangent0)
	ribbon.a1.CFrame = frame(to, tangent1)
	ribbon.beam.CurveSize0 = handle
	ribbon.beam.CurveSize1 = handle
end

local function setRing(halves: { Ribbon }, center: Vector3, u: Vector3, v: Vector3, radius: number)
	for index, half in halves do
		local side = if index == 1 then v else -v
		place(half, center - u * radius, center + u * radius, side, -side, radius * ARC)
	end
end

local function easeOut(x: number): number
	return 1 - (1 - x) ^ 3
end

-- Anel que se expande (ou recolhe) no plano perpendicular a "normal".
local function ring(center: Vector3, normal: Vector3, from: number, to: number, width: number, color: Color3, duration: number)
	local first, second = takeRibbon(color, width, width), takeRibbon(color, width, width)
	if not first or not second then
		giveRibbon(first)
		giveRibbon(second)
		return
	end
	local halves = { first, second }
	local u = normal:Cross(if math.abs(normal.Y) > 0.9 then Vector3.xAxis else UP).Unit
	local v = normal:Cross(u).Unit
	run(duration, function(alpha)
		setRing(halves, center, u, v, from + (to - from) * easeOut(alpha))
		for _, half in halves do
			half.beam.Width0 = width * (1 - alpha)
			half.beam.Width1 = width * (1 - alpha)
			half.beam.Transparency = veil(alpha * alpha)
		end
	end, function()
		giveRibbon(first)
		giveRibbon(second)
	end)
end

-- Riscos retos que nascem num ponto e correm numa direção.
local function streaks(count: number, color: Color3, duration: number, path: (index: number) -> (Vector3, Vector3))
	for index = 1, count do
		local streak = takeRibbon(if index % 3 == 0 then WHITE else color, 0.05, 0.42)
		if not streak then
			return
		end
		local origin, travel = path(index)
		local direction = travel.Unit
		run(duration * (0.75 + 0.5 * math.random()), function(alpha)
			local head = origin + travel * easeOut(alpha)
			local tail = origin + travel * easeOut(math.max(0, alpha - 0.28))
			place(streak, tail, head, direction, direction, 0)
			streak.beam.Transparency = veil(alpha * alpha)
		end, function()
			giveRibbon(streak)
		end)
	end
end

local function randomAround(radius: number): Vector3
	local angle = math.random() * math.pi * 2
	return Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

-- Cópia luminosa do corpo na pose exata em que ele estava.
local function afterimage(context: Context, duration: number, opacity: number)
	if context.quality < 2 then
		return
	end
	local copies: { Part } = {}
	for _, name in LIMBS do
		local limb = context.model:FindFirstChild(name)
		local copy = if limb then takePart(Enum.PartType.Block, context.color, true) else nil
		if limb and copy then
			copy.Size = (limb :: BasePart).Size * 0.98
			copy.CFrame = (limb :: BasePart).CFrame
			table.insert(copies, copy)
		end
	end
	run(duration, function(alpha)
		for _, copy in copies do
			copy.Transparency = 1 - opacity * (1 - alpha)
		end
	end, function()
		for _, copy in copies do
			givePart(copy)
		end
	end)
end

-- A mesma mira da hitbox: o raio desenhado é o raio que acerta.
local function aimOf(root: BasePart): Vector3
	local model = root.Parent
	return Aim.direction(root.CFrame, model ~= nil and model:GetAttribute("Flying") == true)
end

-- Ponto entre as mãos estendidas.
local function handsOf(root: BasePart): Vector3
	return root.Position + aimOf(root) * 2.4 + UP * 0.4
end

local function feetOf(root: BasePart): Vector3
	return root.Position - UP * 2.8
end

-------------------------------------------------------------------------------
-- Energia sendo reunida
-------------------------------------------------------------------------------

local function charge(context: Context, scale: number)
	local attack = context.attack
	if not attack then
		return
	end
	local root = context.root
	local duration = attack.hits[1].at
	-- Núcleo facetado girando, com arcos que se fecham sobre ele.
	local core = takePart(Enum.PartType.Block, WHITE)
	local arcs: { Ribbon } = {}
	for _ = 1, context.quality + 1 do
		local arc = takeRibbon(context.color, 0.14 * scale, 0.5 * scale)
		if arc then
			table.insert(arcs, arc)
		end
	end
	run(duration, function(alpha, elapsed)
		local center = handsOf(root) - aimOf(root) * 0.6
		if core then
			local size = (0.25 + 0.95 * alpha) * scale * (0.9 + 0.1 * math.sin(elapsed * 60))
			core.Size = Vector3.one * size
			core.CFrame = CFrame.new(center) * CFrame.Angles(elapsed * 9, elapsed * 13, elapsed * 7)
		end
		for index, arc in arcs do
			local spin = elapsed * (7 + index) + index * 2.1
			local radius = ((1 - (elapsed * 2.6 + index / #arcs) % 1) * 3.2 + 0.3) * scale
			local tilt = CFrame.Angles(index * 1.1, spin, index * 0.7)
			local u, v = tilt.XVector, tilt.ZVector
			place(arc, center - u * radius, center + u * radius, v, -v, radius * ARC)
			arc.beam.Transparency = veil(1 - alpha * 0.9)
		end
	end, function()
		givePart(core)
		for _, arc in arcs do
			giveRibbon(arc)
		end
	end, context.alive)

	-- O chão responde: anéis correm para dentro.
	for pulse = 0, if scale > 1 then 2 else 0 do
		task.delay(pulse * 0.2, function()
			if context.alive() then
				ring(feetOf(root), UP, 9 * scale, 1.5, 0.35, context.color, 0.32)
			end
		end)
	end
end

-------------------------------------------------------------------------------
-- Feixe contínuo
-------------------------------------------------------------------------------

local function wave(context: Context)
	local attack = context.attack
	if not attack then
		return
	end
	local root = context.root
	local first, last = attack.hits[1], attack.hits[#attack.hits]
	local reach, width = first.size.Z, first.size.X
	local duration = last.at + last.active - first.at + 0.14
	local burstAt = last.at - first.at

	local core, shell = takePart(Enum.PartType.Cylinder, WHITE), takePart(Enum.PartType.Cylinder, context.color)
	local strands: { Ribbon } = {}
	for _ = 1, (context.quality - 1) * 2 do
		local strand = takeRibbon(context.color, width * 0.10, width * 0.22)
		if strand then
			table.insert(strands, strand)
		end
	end
	local nextRing = 0
	run(duration, function(_, elapsed)
		local direction = aimOf(root)
		local origin = handsOf(root)
		local hit = Workspace:Raycast(origin, direction * reach, wallParams)
		local limit = if hit then (hit.Position - origin).Magnitude else reach
		local length = math.max(1, math.min(limit, elapsed * 340))
		-- Engrossa no estouro final e afina ao sumir.
		local swell = if elapsed >= burstAt then 1.45 else 1
		local fade = math.clamp((duration - elapsed) / 0.14, 0, 1)
		local flicker = 0.92 + 0.08 * math.sin(elapsed * 85)
		local diameter = width * swell * fade * flicker
		local middle = CFrame.lookAlong(origin + direction * length / 2, direction) * CFrame.Angles(0, math.pi / 2, 0)
		if core then
			core.Size = Vector3.new(length, diameter * 0.42, diameter * 0.42)
			core.CFrame = middle
		end
		if shell then
			shell.Size = Vector3.new(length * 0.995, diameter * 0.86, diameter * 0.86)
			shell.CFrame = middle
			shell.Transparency = 0.55
		end
		local right = direction:Cross(UP).Unit
		local above = right:Cross(direction)
		for index, strand in strands do
			local angle = elapsed * 24 + index * math.pi * 2 / #strands
			local side = right * math.cos(angle) + above * math.sin(angle)
			local tangent0 = (direction + side * 0.55).Unit
			local tangent1 = (direction - side * 0.55).Unit
			place(strand, origin + side * diameter * 0.25, origin + direction * length, tangent0, tangent1, length * 0.4)
			strand.beam.Transparency = veil(1 - 0.7 * fade)
		end
		if elapsed >= nextRing and fade == 1 then
			nextRing = elapsed + (if context.quality == 3 then 0.07 else 0.14)
			ring(origin + direction * math.random() * length * 0.8, direction, diameter * 0.5, diameter * 0.95, 0.3, WHITE, 0.2)
			ring(origin + direction * length, direction, diameter * 0.4, diameter * 1.5, 0.6, context.color, 0.24)
		end
	end, function()
		givePart(core)
		givePart(shell)
		for _, strand in strands do
			giveRibbon(strand)
		end
	end, context.alive)

	ring(handsOf(root), aimOf(root), width * 0.3, width * 1.3, 0.8, WHITE, 0.22)
	ring(feetOf(root), UP, 1, width * 1.8, 0.5, context.color, 0.35)
end

local function waveBurst(context: Context)
	local attack = context.attack
	if not attack then
		return
	end
	local first = attack.hits[1]
	local direction = aimOf(context.root)
	local origin = handsOf(context.root)
	local across = direction:Cross(UP).Unit
	local width = first.size.X
	for step = 1, 3 do
		ring(origin + direction * first.size.Z * step / 3.4, direction, width * 0.5, width * (1.1 + step * 0.35), 0.9, WHITE, 0.3)
	end
	streaks(4 * context.quality, context.color, 0.34, function()
		local side = CFrame.fromAxisAngle(direction, math.random() * math.pi * 2) * across
		return origin + side * width * 0.4, direction * (first.size.Z * 0.6) + side * width * 0.9
	end)
end

-------------------------------------------------------------------------------
-- Dragão
-------------------------------------------------------------------------------

local NODES = 13
local SPACING = 1.75

local function dragon(context: Context)
	local root = context.root
	local bones: { Ribbon } = {}
	for index = 1, NODES - 1 do
		local thickness = 2.5 * (1 - (index - 1) / NODES)
		local bone = takeRibbon(if index % 2 == 0 then WHITE else context.color, thickness, thickness * 0.92)
		if not bone then
			break
		end
		table.insert(bones, bone)
	end
	local skull = takePart(Enum.PartType.Block, WHITE)
	local snout = takePart(Enum.PartType.Wedge, context.color)
	local jaw = takePart(Enum.PartType.Wedge, context.color)
	local hornL, hornR = takePart(Enum.PartType.Wedge, WHITE), takePart(Enum.PartType.Wedge, WHITE)
	local whiskerL, whiskerR = takeRibbon(WHITE, 0.22, 0.02), takeRibbon(WHITE, 0.22, 0.02)

	local start = root.Position - aimOf(root) * 3
	local trail: { Vector3 } = { start } -- do mais novo para o mais antigo
	local heading = aimOf(root)
	local riseAt = 0.42 -- o corpo acompanha a investida e sobe com o gancho
	local duration = 0.95

	-- Peças da cabeça e onde cada uma encaixa; só a mandíbula se mexe.
	type Piece = { part: Part, rest: CFrame }
	local pieces: { Piece } = {}
	local function attach(part: Part?, size: Vector3, rest: CFrame)
		if part then
			part.Size = size
			table.insert(pieces, { part = part, rest = rest })
		end
	end
	attach(skull, Vector3.new(2.1, 1.5, 2), CFrame.new(0, 0.1, 0))
	attach(snout, Vector3.new(1.5, 0.9, 2.2), CFrame.new(0, 0.25, -1.9) * CFrame.Angles(0.1, 0, 0))
	attach(jaw, Vector3.new(1.3, 0.6, 1.9), CFrame.new(0, -0.55, -1.5))
	attach(hornL, Vector3.new(0.3, 0.5, 2.2), CFrame.new(-0.7, 1.1, 1.3) * CFrame.Angles(-0.5, 0.25, 0))
	attach(hornR, Vector3.new(0.3, 0.5, 2.2), CFrame.new(0.7, 1.1, 1.3) * CFrame.Angles(-0.5, -0.25, 0))
	local nodes: { Vector3 } = {}

	local function placeWhisker(whisker: Ribbon?, side: number, frame: CFrame, elapsed: number, fade: number)
		if whisker then
			local base = frame * Vector3.new(side * 0.8, 0, -2.6)
			local tip = frame * Vector3.new(side * 2.6, 0.6 + 0.6 * math.sin(elapsed * 14 + side), 2.4)
			place(whisker, base, tip, frame.RightVector * side, -heading, 1.6)
			whisker.beam.Transparency = veil(1 - fade)
		end
	end

	run(duration, function(_, elapsed, dt)
		local forward = aimOf(root)
		local right = forward:Cross(UP).Unit
		local spin = elapsed * 17
		local head: Vector3
		if elapsed < riseAt then
			local radius = 2.1
			head = root.Position + forward * 4.5 + (right * math.cos(spin) + UP * math.sin(spin)) * radius
		else
			local climb = elapsed - riseAt
			head = trail[1] + (UP * 52 + forward * 20 + right * math.cos(climb * 13) * 22) * dt
		end
		local previous = trail[1]
		if (head - previous).Magnitude > 0.05 then
			heading = (head - previous).Unit
			table.insert(trail, 1, head)
			if #trail > 60 then
				trail[#trail] = nil
			end
		end

		-- Vértebras a distâncias iguais ao longo do caminho já percorrido.
		local fade = math.clamp((duration - elapsed) / 0.25, 0, 1)
		table.clear(nodes)
		nodes[1] = trail[1]
		local walked, target = 0, SPACING
		for index = 2, #trail do
			local a, b = trail[index - 1], trail[index]
			local span = (b - a).Magnitude
			while #nodes < NODES and span > 1e-3 and walked + span >= target do
				table.insert(nodes, a + (b - a) * ((target - walked) / span))
				target += SPACING
			end
			walked += span
		end
		for index, bone in bones do
			local a, b = nodes[index], nodes[index + 1]
			bone.beam.Enabled = b ~= nil
			if a and b then
				local before, after = nodes[index - 1] or a, nodes[index + 2] or b
				place(bone, a, b, (b - before).Unit, (after - a).Unit, SPACING / 3)
				bone.beam.Transparency = veil(1 - 0.92 * fade)
			end
		end

		local frame = CFrame.lookAlong(head, heading, if math.abs(heading.Y) > 0.95 then right else UP)
		local open = 0.35 + 0.15 * math.sin(elapsed * 30)
		for _, piece in pieces do
			local rest = piece.rest
			if piece.part == jaw then
				rest *= CFrame.Angles(-open, 0, math.pi)
			end
			piece.part.CFrame = frame * rest
			piece.part.Transparency = 1 - fade
		end
		placeWhisker(whiskerL, -1, frame, elapsed, fade)
		placeWhisker(whiskerR, 1, frame, elapsed, fade)
	end, function()
		for _, bone in bones do
			giveRibbon(bone)
		end
		for _, piece in pieces do
			givePart(piece.part)
		end
		giveRibbon(whiskerL)
		giveRibbon(whiskerR)
	end, context.alive)
	ring(root.Position, aimOf(root), 1, 7, 1, WHITE, 0.3)
end

-------------------------------------------------------------------------------
-- Marcadores
-------------------------------------------------------------------------------

local CUES: { [string]: (Context) -> () } = {
	-- Arranque: riscos de velocidade e o corpo que fica para trás.
	Burst = function(context)
		local root = context.root
		local back = -aimOf(root)
		afterimage(context, 0.22, 0.55)
		streaks(3 * context.quality, context.color, 0.26, function()
			local origin = root.Position + randomAround(1.6) + UP * (math.random() * 4 - 2)
			return origin, back * (7 + math.random() * 4)
		end)
	end,

	Gather = function(context)
		ring(feetOf(context.root), UP, 6, 1, 0.4, context.color, 0.16)
	end,

	-- Coluna que sobe com quem foi lançado.
	Rise = function(context)
		local base = feetOf(context.root) + aimOf(context.root) * 2.5
		ring(base, UP, 1, 7, 0.9, WHITE, 0.3)
		ring(base + UP * 4, UP, 0.6, 3.6, 0.6, context.color, 0.36)
		streaks(4 * context.quality, context.color, 0.4, function()
			return base + randomAround(1 + math.random() * 1.6), UP * (11 + math.random() * 8)
		end)
	end,

	Vanish = function(context)
		afterimage(context, 0.34, 0.75)
		ring(context.root.Position, UP, 3.4, 0.4, 0.5, WHITE, 0.14)
	end,

	-- Postura de contra-ataque: um aro calmo e o corpo levemente desdobrado.
	Stance = function(context)
		ring(feetOf(context.root), UP, 1, 5.5, 0.3, WHITE, 0.5)
		for index = 0, 3 do
			task.delay(index * 0.15, function()
				if context.alive() then
					afterimage(context, 0.3, 0.32)
				end
			end)
		end
	end,

	Charge = function(context)
		charge(context, 1)
	end,
	GreatCharge = function(context)
		charge(context, 1.8)
	end,
	Beam = wave,
	GreatBeam = wave,
	BeamBurst = waveBurst,
	GreatBeamBurst = waveBurst,
	Dragon = dragon,
}

-- Decolagem: um anel que se abre sob os pés e riscos curtos para baixo.
function AbilityEffects.takeOff(context: Context)
	local feet = feetOf(context.root)
	ring(feet, UP, 1, 6.5, 0.5, context.color, 0.3)
	streaks(2 * context.quality, WHITE, 0.24, function()
		return feet + randomAround(1.4), -UP * (4 + math.random() * 3)
	end)
end

function AbilityEffects.has(cue: string): boolean
	return CUES[cue] ~= nil
end

function AbilityEffects.play(cue: string, context: Context)
	CUES[cue](context)
end

-- Chegada do teletransporte: um risco liga os dois pontos.
function AbilityEffects.blink(context: Context, from: Vector3, to: Vector3)
	local travel = to - from
	if travel.Magnitude > 1 then
		streaks(2 + context.quality, context.color, 0.2, function(index)
			return from + UP * (index * 0.9 - 2.4), travel
		end)
	end
	ring(to, UP, 0.4, 4, 0.5, context.color, 0.2)
end

function AbilityEffects.counter(context: Context, attacker: BasePart)
	local toward = attacker.Position - context.root.Position
	local normal = if toward.Magnitude > 0.1 then toward.Unit else UP
	afterimage(context, 0.45, 0.8)
	ring(context.root.Position + normal * 1.5, normal, 0.5, 6, 1, WHITE, 0.26)
	ring(context.root.Position + normal * 1.5, normal, 0.3, 3.6, 0.6, context.color, 0.34)
end

-------------------------------------------------------------------------------
-- Ultimate
-------------------------------------------------------------------------------

function AbilityEffects.awaken(context: Context)
	local base = feetOf(context.root)
	ring(base, UP, 10, 1, 0.5, context.color, 0.36)
	task.delay(0.38, function()
		if not context.root.Parent then
			return
		end
		local center = feetOf(context.root)
		ring(center, UP, 1, 18, 1.6, WHITE, 0.5)
		ring(center + UP * 2.5, UP, 1, 11, 0.9, context.color, 0.55)
		afterimage(context, 0.6, 0.8)
		streaks(7 * context.quality, context.color, 0.6, function()
			return center + randomAround(1.5 + math.random() * 4), UP * (14 + math.random() * 14)
		end)
	end)
end

local function removeAura(model: Model)
	for _, instance in auras[model] or {} do
		instance:Destroy()
	end
	auras[model] = nil
end

function AbilityEffects.setAura(context: Context, active: boolean)
	local model = context.model
	removeAura(model)
	local torso = model:FindFirstChild("Torso")
	if not active or not torso then
		return
	end
	local flame = Instance.new("ParticleEmitter")
	flame.Name = "AuraFlame"
	flame.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	flame.Rate = 9 * context.quality
	flame.Lifetime = NumberRange.new(0.45, 0.8)
	flame.Speed = NumberRange.new(3.5, 7)
	flame.EmissionDirection = Enum.NormalId.Top
	flame.SpreadAngle = Vector2.new(12, 12)
	flame.Orientation = Enum.ParticleOrientation.VelocityParallel
	flame.Squash = NumberSequence.new(1.8)
	flame.LightEmission = 1
	flame.LockedToPart = true
	flame.Color = ColorSequence.new(WHITE, context.color)
	flame.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.3, 1.5),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	flame.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	flame.Parent = torso
	local parts: { Instance } = { flame }
	if context.quality >= 2 then
		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color = context.color
		light.Brightness = 1.6
		light.Range = 13
		light.Shadows = false
		light.Parent = torso
		table.insert(parts, light)
	end
	auras[model] = parts
end

function AbilityEffects.forget(model: Model)
	removeAura(model)
end

function AbilityEffects.start()
	stage = Instance.new("Part")
	stage.Name = "AbilityStage"
	stage.Anchored = true
	stage.CanCollide = false
	stage.CanQuery = false
	stage.CanTouch = false
	stage.Transparency = 1
	stage.Size = Vector3.one * 0.1
	stage.CFrame = CFrame.identity
	stage.Parent = Workspace.CurrentCamera
end

-- Usado nos testes: nada pode ficar preso depois que os efeitos acabam.
function AbilityEffects.usage(): (number, number, number)
	return #effects, ribbonCount - #ribbonPool, partCount - #partPool
end

return AbilityEffects
