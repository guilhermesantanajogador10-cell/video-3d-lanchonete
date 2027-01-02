--!strict
-- Marcadores do Príncipe Orgulhoso e da Fúria Incontrolável. As peças (faixas, sólidos,
-- luz) e as reservas são as de AbilityEffects, que entrega tudo em "Tools".
--
-- Posição, tamanho e tempo saem dos acertos do próprio golpe: o que se vê na tela é o
-- que fere.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local Hitbox = require(Shared.Combat.Hitbox)

export type Context = {
	model: Model,
	root: BasePart,
	attack: Types.AttackSpec?,
	startedAt: number?, -- início do golpe, no relógio do servidor
	color: Color3,
	quality: number, -- 1 a 3
	alive: () -> boolean, -- falso quando o golpe foi interrompido
}
export type Ribbon = { beam: Beam, a0: Attachment, a1: Attachment }
export type Tools = {
	takeRibbon: (Color3, number, number, boolean?) -> Ribbon?,
	giveRibbon: (Ribbon?) -> (),
	takePart: (Enum.PartType, Color3, boolean?) -> Part?,
	givePart: (Part?) -> (),
	run: (number, (number, number, number) -> (), () -> (), (() -> boolean)?) -> (),
	glow: (Context, number, number, number, () -> Vector3, (() -> boolean)?) -> (),
	place: (Ribbon, Vector3, Vector3, Vector3, Vector3, number) -> (),
	veil: (number, boolean?) -> NumberSequence,
	ring: (Vector3, Vector3, number, number, number, Color3, number, boolean?) -> (),
	streaks: (number, Color3, number, (number) -> (Vector3, Vector3), number?, boolean?) -> (),
	waveBurst: (Context) -> (),
	breakGround: (Context, Vector3) -> (),
	aimOf: (BasePart) -> Vector3,
	handsOf: (BasePart) -> Vector3,
	feetOf: (BasePart) -> Vector3,
	randomAround: (number) -> Vector3,
	pathTo: (BasePart, Vector3, number, number) -> Vector3,
	isFlying: (BasePart) -> boolean,
	flashesOn: () -> boolean,
	wallParams: RaycastParams,
}

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local FLOOR_ABOVE, FLOOR_BELOW = 12, 14 -- onde procurar o piso da coluna, a partir do corpo
local CAMERA_ROOM = 9 -- coluna mais perto que isto da câmera taparia a tela
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- o cilindro do Roblox nasce deitado

local function easeOut(x: number): number
	return 1 - (1 - x) ^ 3
end

return function(cues: { [string]: (Context) -> () }, tools: Tools)
	local run, ring, streaks, glow = tools.run, tools.ring, tools.streaks, tools.glow
	local takePart, givePart = tools.takePart, tools.givePart

	-- O mesmo referencial da hitbox.
	local function frameOf(root: BasePart): CFrame
		return CFrame.lookAlong(root.Position, tools.aimOf(root))
	end

	local function groundBelow(point: Vector3): Vector3
		local hit = Workspace:Raycast(point, -UP * 14, tools.wallParams)
		return if hit then hit.Position + UP * 0.15 else point - UP * 2.8
	end

	-- Piso no centro do acerto, que em ladeira fica acima ou abaixo de quem bate. Sem piso
	-- por perto (em voo), a base da caixa. O segundo valor é até onde a caixa sobe.
	local function spotOf(root: BasePart, hit: Types.HitSpec): (Vector3, number)
		local center = Hitbox.frameOf(root.CFrame, hit, tools.isFlying(root)).Position
		local from = Vector3.new(center.X, root.Position.Y + FLOOR_ABOVE, center.Z)
		local floor = Workspace:Raycast(from, -UP * (FLOOR_ABOVE + FLOOR_BELOW), tools.wallParams)
		local spot = if floor then floor.Position + UP * 0.15 else center - UP * hit.size.Y / 2
		return spot, math.max(4, center.Y + hit.size.Y / 2 - spot.Y)
	end

	-- Caminho de um tiro a partir de "from"; nunca nulo, porque os riscos têm direção.
	local function shotFrom(root: BasePart, from: Vector3, hit: Types.HitSpec): Vector3
		local path = tools.pathTo(root, from, hit.size.Z, hit.size.Y / 2) - from
		return if path.Magnitude > 1 then path else tools.aimOf(root)
	end

	-- Miolo das bolas. Branco é clarão: quem o desligou vê a cor do personagem, translúcida.
	local function coreOf(context: Context): (Part?, number)
		local isBright = tools.flashesOn()
		return takePart(Enum.PartType.Ball, if isBright then WHITE else context.color), if isBright then 0 else 0.5
	end

	-- Bola de energia que cresce e some, com miolo claro.
	local function burst(context: Context, where: Vector3, radius: number, duration: number)
		local shell = takePart(Enum.PartType.Ball, context.color)
		local core, dim = coreOf(context)
		run(duration, function(alpha)
			local grown = easeOut(alpha)
			if shell then
				shell.Size = Vector3.one * 2 * (radius * 0.2 + radius * 0.8 * grown)
				shell.CFrame = CFrame.new(where)
				shell.Transparency = 0.45 + 0.55 * alpha
			end
			if core then
				core.Size = Vector3.one * math.max(0.1, radius * 0.7 * (1 - alpha))
				core.CFrame = CFrame.new(where)
				core.Transparency = math.max(dim, 0.2 + 0.8 * alpha)
			end
		end, function()
			givePart(shell)
			givePart(core)
		end)
	end

	-- Coluna de energia em pé sobre "base", que sobe depressa e afina.
	local function column(context: Context, base: Vector3, width: number, height: number, duration: number, isExtra: boolean)
		local shell = takePart(Enum.PartType.Cylinder, context.color, isExtra)
		local core = if shell then takePart(Enum.PartType.Cylinder, WHITE, isExtra) else nil
		run(duration, function(alpha)
			local tall = math.max(0.1, height * math.min(1, alpha * 4))
			local thick = width * (1 - alpha * alpha)
			local frame = CFrame.new(base + UP * tall / 2) * UPRIGHT
			if shell then
				shell.Size = Vector3.new(tall, math.max(0.1, thick), math.max(0.1, thick))
				shell.CFrame = frame
				shell.Transparency = 0.5 + 0.5 * alpha
			end
			if core then
				core.Size = Vector3.new(tall * 0.98, math.max(0.1, thick * 0.42), math.max(0.1, thick * 0.42))
				core.CFrame = frame
				core.Transparency = alpha * alpha
			end
		end, function()
			givePart(shell)
			givePart(core)
		end)
	end

	-- Chama each(índice, acerto) no instante de cada acerto de first a last.
	local function onHits(context: Context, first: number, last: number, each: (number, Types.HitSpec) -> ())
		local attack = context.attack
		if not attack then
			return
		end
		local hits = attack.hits
		local nextHit = first
		run(hits[last].at - hits[first].at + 0.05, function(_, elapsed)
			while nextHit <= last and elapsed >= hits[nextHit].at - hits[first].at do
				each(nextHit, hits[nextHit])
				nextHit += 1
			end
		end, function() end, context.alive)
	end

	-- Projétil: uma esfera no centro dos acertos "1 a count", que são o caminho dela.
	local function orb(context: Context, count: number, hold: number, finish: (Vector3) -> ())
		local attack = context.attack
		if not attack then
			return
		end
		local root, hits = context.root, attack.hits
		local width, tall = hits[1].size.X, hits[1].size.Y / 2
		local duration = hits[count].at + hits[count].active - hits[1].at + hold
		local shell = takePart(Enum.PartType.Ball, context.color)
		local core, dim = coreOf(context)
		local tails: { Ribbon } = {}
		for _ = 1, context.quality do
			local tail = tools.takeRibbon(context.color, 0, width * 0.5, true)
			if tail then
				table.insert(tails, tail)
			end
		end
		-- No meio de cada janela a esfera está no centro do trecho; no resto, anda em
		-- linha reta. Medido a partir do corpo, como a caixa.
		local function along(time: number): number
			local index = 1
			while index < count - 1 and time > hits[index + 1].at + hits[index + 1].active / 2 do
				index += 1
			end
			local a, b = hits[index], hits[index + 1]
			local since = math.min(time, hits[count].at + hits[count].active) - a.at - a.active / 2
			return -a.offset.Z + (a.offset.Z - b.offset.Z) * since / (b.at - a.at)
		end
		local where = tools.handsOf(root)
		local nextRing = 0
		run(duration, function(_, elapsed)
			local direction = tools.aimOf(root)
			local origin = tools.handsOf(root)
			local distance = along(hits[1].at + elapsed) - (origin - root.Position):Dot(direction)
			where = tools.pathTo(root, origin, math.max(0, distance), tall)
			local path = where - origin
			distance = path.Magnitude
			if distance > 0.5 then
				direction = path.Unit
			end
			local size = width * 0.8 * math.min(1, 0.6 + elapsed * 6) * (0.95 + 0.05 * math.sin(elapsed * 40))
			if shell then
				shell.Size = Vector3.one * size
				shell.CFrame = CFrame.new(where)
				shell.Transparency = 0.4
			end
			if core then
				core.Size = Vector3.one * size * 0.62
				core.CFrame = CFrame.new(where)
				core.Transparency = dim
			end
			local across = direction:Cross(UP).Unit
			for index, tail in tails do
				local side = CFrame.fromAxisAngle(direction, elapsed * 16 + index * math.pi * 2 / #tails) * across
				local length = math.min(distance, width * 1.6)
				tools.place(tail, where - direction * length + side * size * 0.3, where, direction, direction, 0)
				tail.beam.Transparency = tools.veil(0.35)
			end
			if elapsed >= nextRing then
				nextRing = elapsed + (if context.quality == 3 then 0.06 else 0.12)
				ring(where, direction, size * 0.4, size * 0.85, 0.4, WHITE, 0.2)
			end
		end, function()
			givePart(shell)
			givePart(core)
			for _, tail in tails do
				tools.giveRibbon(tail)
			end
			if context.alive() then
				finish(where)
			end
		end, context.alive)
		glow(context, 12 + width, 3, duration, function()
			return where
		end, context.alive)
		ring(tools.handsOf(root), tools.aimOf(root), width * 0.2, width, 0.8, WHITE, 0.2)
	end

	-- Pancada no chão do tamanho do acerto: rachaduras de luz, onda rasa e pedaços do piso.
	local function crash(context: Context, isGreat: boolean)
		local attack = context.attack
		if not attack then
			return
		end
		local hit = attack.hits[#attack.hits]
		local radius = hit.size.X / 2
		local center = groundBelow((frameOf(context.root) * CFrame.new(0, 1, hit.offset.Z)).Position)
		tools.breakGround(context, center + UP * 2)
		ring(center, UP, 1, radius, if isGreat then 1.6 else 0.9, context.color, 0.4)
		streaks((if isGreat then 6 else 4) * context.quality, context.color, 0.42, function()
			return center, tools.randomAround(radius * (0.7 + 0.3 * math.random()))
		end, 0.5)
		glow(context, radius * 2, 3.5, 0.28, function()
			return center + UP * 2
		end)
		if isGreat then
			burst(context, center, radius * 0.6, 0.34)
			ring(center + UP * 2.5, UP, 1, radius * 0.7, 0.9, WHITE, 0.34)
			streaks(4 * context.quality, context.color, 0.5, function()
				return center + tools.randomAround(radius * 0.5), UP * (10 + math.random() * 9)
			end)
		end
	end

	-- Explosão em volta do corpo. O alcance do último acerto é o anel no chão; a bola é
	-- menor, senão engoliria a câmera, que fica a uns 12 studs.
	local function nova(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		local radius = attack.hits[#attack.hits].size.X / 2
		local center = context.root.Position
		local ball = math.min(radius * 0.4, 6.5)
		burst(context, center, ball, 0.34)
		ring(groundBelow(center), UP, 2, radius * 1.1, 1.8, WHITE, 0.45)
		ring(center, Vector3.new(0.5, 1, 0.2).Unit, 2, ball * 1.5, 1, context.color, 0.4)
		ring(center, Vector3.new(-0.6, 1, -0.4).Unit, 2, ball * 1.5, 1, context.color, 0.45)
		streaks(7 * context.quality, context.color, 0.42, function()
			local way = (tools.randomAround(1) + UP * (math.random() * 1.4 - 0.3)).Unit
			return center + way * 2, way * radius * 0.9
		end, 0.6)
		tools.breakGround(context, center)
		glow(context, radius * 1.6, 5, 0.4, function()
			return center
		end)
	end

	-- Energia que corre para dentro do corpo até o primeiro acerto.
	local function implode(context: Context)
		local attack, startedAt = context.attack, context.startedAt
		if not attack or not startedAt then
			return
		end
		local root = context.root
		local reach = attack.hits[1].size.X / 2
		local duration = math.max(0.05, startedAt + attack.hits[1].at - Workspace:GetServerTimeNow())
		local husk = takePart(Enum.PartType.Ball, context.color)
		local nextPulse = 0
		run(duration, function(alpha, elapsed)
			if husk then
				husk.Size = Vector3.one * (7 - 3.4 * alpha + 0.3 * math.sin(elapsed * 50))
				husk.CFrame = CFrame.new(root.Position)
				husk.Transparency = 0.94 - 0.34 * alpha
			end
			if elapsed >= nextPulse then
				nextPulse = elapsed + 0.16
				ring(tools.feetOf(root), UP, reach, 1.5, 0.5, context.color, 0.3)
				streaks(2 * context.quality, context.color, 0.24, function()
					local from = tools.randomAround(reach * (0.5 + 0.5 * math.random())) + UP * (math.random() * 7 - 2.5)
					return root.Position + from, from * -0.8
				end, 0.26)
			end
		end, function()
			givePart(husk)
		end, context.alive)
		glow(context, 14, 2.4, duration, function()
			return root.Position
		end, context.alive)
	end

	---------------------------------------------------------------- Príncipe Orgulhoso

	-- Rajada: um risco por acerto, saindo de uma mão e da outra. Branco, que pisca, só no
	-- último.
	cues.Volley = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		onHits(context, 1, #attack.hits, function(index, hit)
			local frame = frameOf(context.root)
			local direction = frame.LookVector
			local isLast = index == #attack.hits
			local side = if isLast then 0 elseif index % 2 == 1 then 1.1 else -1.1
			local muzzle = (frame * CFrame.new(side, 0.5, -2.2)).Position
			local travel = shotFrom(context.root, muzzle, hit)
			local function path(): (Vector3, Vector3)
				return muzzle, travel
			end
			streaks(1, context.color, 0.17, path, if isLast then 2.2 else 1.2, true)
			if isLast then
				streaks(1, WHITE, 0.17, path, 1, true)
			end
			ring(muzzle, direction, 0.3, if isLast then 2.6 else 1.5, 0.4, if isLast then WHITE else context.color, 0.14)
			if context.quality > 1 then
				ring(muzzle + travel, direction, 0.3, if isLast then 3.4 else 1.8, 0.5, context.color, 0.18)
			end
		end)
	end

	cues.Shell = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		orb(context, #attack.hits, 0, function(where)
			burst(context, where, 5, 0.26)
			ring(where, tools.aimOf(context.root), 1, 8, 1, WHITE, 0.28)
			streaks(3 * context.quality, context.color, 0.26, function()
				return where, (tools.randomAround(1) + UP * (math.random() * 1.6 - 0.6)).Unit * 8
			end)
		end)
	end

	-- Sentença: o lugar fica marcado no chão enquanto um fio de luz engrossa no alto.
	cues.Verdict = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		local root = context.root
		local first, last = attack.hits[1], attack.hits[#attack.hits]
		local thread = tools.takeRibbon(context.color, 0.2, 0.2)
		local nextPulse = 0
		run(last.at - first.at + 0.04, function(alpha, elapsed)
			local spot, tall = spotOf(root, first)
			if thread then
				thread.beam.Width0 = 0.2 + 1.6 * alpha
				thread.beam.Width1 = 0.2 + 3.4 * alpha
				thread.beam.Transparency = tools.veil(0.75 - 0.45 * alpha)
				tools.place(thread, spot, spot + UP * tall, UP, UP, 0)
			end
			if elapsed >= nextPulse then
				nextPulse = elapsed + 0.12
				ring(spot, UP, first.size.X / 2, first.size.X / 2 - 2.5, 0.6, context.color, 0.2)
			end
		end, function()
			tools.giveRibbon(thread)
		end, context.alive)
	end

	cues.Pillar = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		local hit = attack.hits[#attack.hits]
		local spot, tall = spotOf(context.root, hit)
		column(context, spot, hit.size.X * 0.85, tall, 0.45, false)
		ring(spot, UP, 2, hit.size.X * 0.85, 1.5, WHITE, 0.4)
		ring(spot + UP * 6, UP, hit.size.X * 0.4, hit.size.X * 0.65, 0.8, context.color, 0.35)
		ring(spot + UP * 13, UP, hit.size.X * 0.4, hit.size.X * 0.55, 0.6, context.color, 0.4)
		tools.breakGround(context, spot + UP * 2)
		glow(context, 26, 5, 0.4, function()
			return spot + UP * 4
		end)
	end

	cues.Implode = implode
	cues.Nova = nova

	cues.Sphere = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		-- Chega, para e espera a ordem de explodir.
		local hits = attack.hits
		local arrived = hits[#hits - 1]
		orb(context, #hits - 1, hits[#hits].at - arrived.at - arrived.active, function() end)
	end

	-- A explosão corre pelo caminho inteiro e termina maior, onde a esfera parou.
	cues.SphereBurst = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		local hit = attack.hits[#attack.hits]
		local origin = tools.handsOf(context.root)
		local path = tools.pathTo(context.root, origin, hit.size.Z * 0.85, hit.size.Y / 2) - origin
		for step = 1, 3 do
			local where = origin + path * step / 3
			burst(context, where, hit.size.X * (0.25 + step * 0.08), 0.3 + step * 0.05)
			ring(where, UP, 2, hit.size.X * (0.3 + step * 0.1), 1.2, WHITE, 0.4)
		end
		local core = origin + path
		streaks(6 * context.quality, context.color, 0.42, function()
			return core, (tools.randomAround(1) + UP * (math.random() * 1.6 - 0.4)).Unit * hit.size.X * 0.7
		end, 0.6)
		tools.breakGround(context, core)
		glow(context, 32, 5, 0.4, function()
			return core
		end)
	end

	------------------------------------------------------------- Fúria Incontrolável

	-- A mão fecha: um aro que aperta e lascas que espirram.
	cues.Squeeze = function(context: Context)
		local point = tools.handsOf(context.root) + UP * 0.4
		ring(point, tools.aimOf(context.root), 3.4, 0.6, 0.7, context.color, 0.16)
		streaks(2 * context.quality, context.color, 0.18, function()
			return point, (tools.randomAround(1) + UP * (math.random() * 1.4 - 0.5)).Unit * 4
		end)
	end

	cues.Crash = function(context: Context)
		crash(context, false)
	end
	cues.GreatCrash = function(context: Context)
		crash(context, true)
	end

	-- Descarga em cone: uma frente só, que avança e abre enquanto os acertos se repetem.
	cues.Blast = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		local hits = attack.hits
		local width = hits[1].size.X
		local origin, path = tools.handsOf(context.root), Vector3.zero
		onHits(context, 1, #hits - 1, function(_, hit)
			origin = tools.handsOf(context.root)
			path = shotFrom(context.root, origin, hit)
			local direction = path.Unit
			ring(origin + path * 0.4, direction, width * 0.2, width * 0.5, 0.9, context.color, 0.2)
			local across = direction:Cross(UP).Unit
			streaks(2 * context.quality + 1, context.color, 0.2, function()
				local side = CFrame.fromAxisAngle(direction, math.random() * math.pi * 2) * across
				return origin, path * 0.9 + side * width * 0.5
			end, 0.8)
		end)
		local front = takePart(Enum.PartType.Ball, context.color)
		run(hits[#hits].at - hits[1].at, function(alpha)
			if front then
				front.Size = Vector3.one * width * (0.25 + 0.7 * alpha)
				front.CFrame = CFrame.new(origin + path * 0.85 * easeOut(alpha))
				front.Transparency = 0.35 + 0.65 * alpha * alpha
			end
		end, function()
			givePart(front)
		end, context.alive)
		glow(context, 20, 3, 0.4, function()
			return tools.handsOf(context.root) + tools.aimOf(context.root) * 4
		end, context.alive)
	end
	cues.BlastBurst = tools.waveBurst

	-- Rugido: uma casca de ar por acerto, a partir da cabeça.
	cues.Roar = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		onHits(context, 1, #attack.hits, function(index, hit)
			local mouth = context.root.Position + UP * 1.6
			local radius = hit.size.X / 2
			ring(mouth, UP, 1.5, radius, 1.4, if index == 1 then context.color else WHITE, 0.4, true)
			ring(mouth, Vector3.new(0.7, 1, 0).Unit, 1.5, radius * 0.7, 0.8, context.color, 0.36)
			ring(mouth, Vector3.new(-0.7, 1, 0).Unit, 1.5, radius * 0.7, 0.8, context.color, 0.36)
			ring(groundBelow(mouth), UP, 2, radius, 0.7, context.color, 0.42)
			streaks(3 * context.quality, WHITE, 0.28, function()
				local way = (tools.randomAround(1) + UP * (math.random() * 0.8 - 0.3)).Unit
				return mouth + way * 2, way * radius * 0.8
			end, 0.3)
		end)
	end

	-- O chão em volta estoura em colunas, um grupo por acerto.
	cues.Eruption = function(context: Context)
		local attack = context.attack
		if not attack then
			return
		end
		onHits(context, 1, #attack.hits - 1, function(_, hit)
			local center = context.root.Position
			local radius = hit.size.X / 2
			ring(groundBelow(center), UP, 2, radius, 1, context.color, 0.4)
			for _ = 1, context.quality + 1 do
				local spot = center + tools.randomAround(radius * (0.3 + 0.65 * math.random()))
				local camera = Workspace.CurrentCamera
				local away = if camera then (camera.CFrame.Position - spot) * Vector3.new(1, 0, 1) else Vector3.zero
				if not camera or away.Magnitude > CAMERA_ROOM then
					column(context, groundBelow(spot), 2.6 + math.random() * 1.6, 9 + math.random() * 7, 0.46, true)
				end
			end
		end)
		local shown = attack.hits[#attack.hits].at - attack.hits[1].at
		glow(context, 30, 3.5, shown, function()
			return context.root.Position
		end, context.alive)
	end
end
