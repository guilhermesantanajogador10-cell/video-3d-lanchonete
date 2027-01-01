--!nocheck
-- Gera efeitos.html: quadros das habilidades rodando no simulador, com as peças e
-- os Beams reais desenhados em perspectiva. Serve para revisar forma, tamanho e
-- excesso fora do Studio. NÃO mostra partículas, luzes, rastros nem brilho.
-- Uso, na pasta do projeto:  lune run tools/effect-sheet [saida.html]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local harness = require("../tests/harness")
local Engine = require("../tests/engine")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local shared, load = harness.load("src/shared")
local Joints = load(shared.Rig.Joints)
local UP = Vector3.new(0, 1, 0)
local WIDTH, HEIGHT, LENS = 300, 220, 260
local LIGHT = Vector3.new(0.35, 0.8, 0.45).Unit

local function look(from, to)
	local back = (from - to).Unit
	local right = UP:Cross(back).Unit
	return CFrame.fromMatrix(from, right, back:Cross(right), back)
end

local function box(x, y, z) return Vector3.new(x, y, z) / 2 end
local BLOCK = {
	{ box(1, 1, 1), box(1, -1, 1), box(1, -1, -1), box(1, 1, -1) }, { box(-1, 1, -1), box(-1, -1, -1), box(-1, -1, 1), box(-1, 1, 1) },
	{ box(-1, 1, 1), box(1, 1, 1), box(1, 1, -1), box(-1, 1, -1) }, { box(-1, -1, -1), box(1, -1, -1), box(1, -1, 1), box(-1, -1, 1) },
	{ box(1, 1, 1), box(-1, 1, 1), box(-1, -1, 1), box(1, -1, 1) }, { box(-1, 1, -1), box(1, 1, -1), box(1, -1, -1), box(-1, -1, -1) },
}
-- Rampa do Roblox: alta atrás (+Z), zero na frente.
local WEDGE = {
	{ box(-1, -1, -1), box(1, -1, -1), box(1, -1, 1), box(-1, -1, 1) }, { box(1, 1, 1), box(-1, 1, 1), box(-1, -1, 1), box(1, -1, 1) },
	{ box(-1, 1, 1), box(1, 1, 1), box(1, -1, -1), box(-1, -1, -1) }, { box(1, 1, 1), box(1, -1, 1), box(1, -1, -1) },
	{ box(-1, 1, 1), box(-1, -1, -1), box(-1, -1, 1) },
}
local CYLINDER = {}
for side = 0, 11 do
	local a, b = side * math.pi / 6, (side + 1) * math.pi / 6
	local function at(x, angle) return Vector3.new(x / 2, math.cos(angle) / 2, math.sin(angle) / 2) end
	table.insert(CYLINDER, { at(-1, a), at(1, a), at(1, b), at(-1, b) })
end
local BALL = {}
for side = 0, 9 do
	for level = 0, 5 do
		local function at(a, b)
			local turn, tilt = a * math.pi / 5, b * math.pi / 6
			return Vector3.new(math.sin(tilt) * math.cos(turn), math.cos(tilt), math.sin(tilt) * math.sin(turn)) / 2
		end
		table.insert(BALL, if level == 0
			then { at(side, 0), at(side, 1), at(side + 1, 1) }
			elseif level == 5 then { at(side, 6), at(side + 1, 5), at(side, 5) }
			else { at(side, level), at(side, level + 1), at(side + 1, level + 1), at(side + 1, level) })
	end
end

local function rgb(color, shade)
	return string.format("rgb(%d,%d,%d)", color.R * 255 * shade, color.G * 255 * shade, color.B * 255 * shade)
end

local function draw(engine, camera)
	local inverse = camera:Inverse()
	local shapes = {}
	local function add(points, color, opacity, extra)
		local corners, depth = {}, 0
		for _, point in points do
			local p = inverse * point
			if p.Z > -0.6 then
				return
			end
			depth += p.Z / #points
			table.insert(corners, string.format("%.1f,%.1f", WIDTH / 2 + p.X * LENS / -p.Z, HEIGHT / 2 - p.Y * LENS / -p.Z))
		end
		table.insert(shapes, { depth = depth, svg = `<polygon points="{table.concat(corners, " ")}" fill="{color}" fill-opacity="{string.format("%.2f", opacity)}" {extra or ""}/>` })
	end
	for _, item in engine.workspace:GetDescendants() do
		if item:IsA("Part") and (item.Transparency or 0) < 0.98 then
			local neon = item.Material == roblox.Enum.Material.Neon
			local shape = item.Shape
			local faces = if shape == roblox.Enum.PartType.Cylinder then CYLINDER elseif shape == roblox.Enum.PartType.Wedge then WEDGE elseif shape == roblox.Enum.PartType.Ball then BALL else BLOCK
			for _, face in faces do
				local points = {}
				for index, corner in face do
					points[index] = item.CFrame * (corner * item.Size)
				end
				local normal = (points[2] - points[1]):Cross(points[3] - points[1])
				normal = if normal.Magnitude > 1e-6 then normal.Unit else UP
				local center = (points[1] + points[3]) / 2
				if normal:Dot(center - item.CFrame.Position) < 0 then
					normal = -normal
				end
				if normal:Dot(camera.Position - center) > 0 then
					local color = item.Color or roblox.Color3.fromRGB(150, 150, 160)
					add(points, rgb(color, if neon then 1 else 0.5 + 0.5 * math.max(0, normal:Dot(LIGHT))), 1 - (item.Transparency or 0), if neon then 'style="mix-blend-mode:screen"' else 'stroke="#0b0d12" stroke-width=".5"')
				end
			end
		elseif item.ClassName == "Beam" and item.Enabled then
			local keys = item.Transparency.Keypoints
			local function opacityAt(x)
				for index = 2, #keys do
					local before, after = keys[index - 1], keys[index]
					if x <= after.Time then
						local share = (x - before.Time) / (after.Time - before.Time)
						return 1 - before.Value - (after.Value - before.Value) * share
					end
				end
				return 1 - keys[#keys].Value
			end
			local a, b = item.Attachment0.CFrame, item.Attachment1.CFrame
			local p0, p3 = a.Position, b.Position
			local p1, p2 = p0 + a.XVector * item.CurveSize0, p3 - b.XVector * item.CurveSize1
			local color = rgb(item.Color.Keypoints[1].Value, 1)
			local left, right
			for step = 0, 14 do
				local x = step / 14
				local y = 1 - x
				local opacity = opacityAt(x)
				local point = p0 * y ^ 3 + p1 * (3 * y * y * x) + p2 * (3 * y * x * x) + p3 * x ^ 3
				local slope = (p1 - p0) * (y * y) + (p2 - p1) * (2 * y * x) + (p3 - p2) * (x * x)
				local across = slope:Cross(camera.Position - point)
				if across.Magnitude > 1e-6 and opacity > 0.02 then
					across = across.Unit * (item.Width0 * y + item.Width1 * x) / 2
					if left then
						add({ left, right, point - across, point + across }, color, opacity, 'style="mix-blend-mode:screen"')
					end
					left, right = point + across, point - across
				end
			end
		end
	end
	table.sort(shapes, function(p, q) return p.depth < q.depth end)
	local out = {}
	for index = -10, 10 do -- chão em grade de 4 studs
		for _, line in { { Vector3.new(index * 4, 0, -40), Vector3.new(index * 4, 0, 40) }, { Vector3.new(-40, 0, index * 4), Vector3.new(40, 0, index * 4) } } do
			local last
			for step = 0, 20 do
				local p = inverse * (line[1]:Lerp(line[2], step / 20))
				local here = if p.Z < -0.6 then { WIDTH / 2 + p.X * LENS / -p.Z, HEIGHT / 2 - p.Y * LENS / -p.Z } else nil
				if here and last then
					table.insert(out, string.format('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#39435a" stroke-width=".6"/>', last[1], last[2], here[1], here[2]))
				end
				last = here
			end
		end
	end
	for _, shape in shapes do
		table.insert(out, shape.svg)
	end
	return table.concat(out)
end

-- O simulador só move a raiz; aqui o resto do corpo segue as juntas animadas.
local function followJoints(engine)
	for _, model in engine.workspace:GetChildren() do
		for _, spec in Joints.list do
			local part0, part1 = model:FindFirstChild(spec.part0), model:FindFirstChild(spec.part1)
			local motor = part0 and part0:FindFirstChild(spec.name)
			if motor and part1 then
				part1.CFrame = part0.CFrame * spec.c0 * motor.Transform * spec.c1:Inverse()
			end
		end
	end
end

local rows = {}
local function scene(name, options)
	local engine = Engine.new({ saved = { character = options.kit } })
	engine.start()
	local follow = function() followJoints(engine) end
	engine.run(1, follow)
	local registry = engine.server.require(engine.serverTree.FighterRegistry)
	local service = engine.server.require(engine.serverTree.Systems.CombatService)
	local guard = engine.server.require(engine.serverTree.Systems.MovementGuard)
	local me = registry.fromPlayer(engine.player)
	local target
	for _, record in registry.all() do
		if record.model.Name:find("Parado", 1, true) then
			target = record
		end
	end
	local function tap(action)
		engine.press(action, true)
		engine.press(action, false)
	end
	engine.setBody(me.root, CFrame.new(0, 3, 0))
	guard.rebase(me)
	target.root.CFrame = CFrame.new(0, 3, -(options.distance or 5)) * CFrame.Angles(0, math.pi, 0)
	if options.ultimate then
		service.fillMeter(me)
		engine.run(0.2, follow)
		tap("Ultimate")
		engine.run(1.6, follow)
	end
	engine.run(0.2, follow)
	options.act({ engine = engine, me = me, target = target, tap = tap, service = service, run = function(seconds) engine.run(seconds, follow) end })
	local cells, mine, passed = {}, {}, 0
	for _, time in options.shots do
		engine.run(time - passed, follow)
		passed = time
		local focus = me.root.Position + (options.focus or Vector3.new(0, 0, -3))
		local function cell(camera)
			return `<figure><svg viewBox="0 0 {WIDTH} {HEIGHT}">{draw(engine, camera)}</svg><figcaption>{string.format("%.2fs", time)}</figcaption></figure>`
		end
		table.insert(cells, cell(look(focus + (options.from or Vector3.new(15, 6, 9)), focus)))
		if options.kit then -- de trás, como quem joga vê
			local head = me.root.Position + Vector3.new(0, 1.5, 0)
			table.insert(mine, cell(look(head + Vector3.new(0, 4, 12), head)))
		end
	end
	table.insert(rows, `<section><h2>{name}</h2>{table.concat(cells)}</section>`)
	if options.kit then
		table.insert(rows, `<section><h2>visão de quem joga</h2>{table.concat(mine)}</section>`)
	end
end

local function use(slot) return function(s) s.tap(`Ability{slot}`) end end
local FAR = Vector3.new(30, 12, 14)
scene("Impact Rush", { act = use(1), shots = { 0.05, 0.12, 0.2, 0.33, 0.78 } })
scene("Rising Strike", { act = use(2), shots = { 0.08, 0.22, 0.27, 0.36, 0.5 } })
scene("Phantom Step", { act = use(3), distance = 14, focus = Vector3.new(0, 0, 0), from = Vector3.new(20, 8, 6), shots = { 0.11, 0.17, 0.22, 0.3, 0.36 } })
scene("Blue Burst", { act = use(4), distance = 20, focus = Vector3.new(0, 0, -14), from = FAR, shots = { 0.2, 0.4, 0.52, 0.75, 0.92 } })
scene("Dragon Impact", { act = use(1), ultimate = true, distance = 16, from = Vector3.new(17, 5, 2), focus = Vector3.new(0, 3, -2), shots = { 0.2, 0.4, 0.52, 0.66, 0.84 } })
scene("Divine Counter", { act = use(2), ultimate = true, shots = { 0.1, 0.25, 0.4, 0.6, 0.9 } })
scene("Limitless Rush", { act = use(3), ultimate = true, shots = { 0.06, 0.3, 0.7, 1.28, 1.4 } })
scene("Supreme Wave", { act = use(4), ultimate = true, distance = 26, focus = Vector3.new(0, 0, -18), from = Vector3.new(40, 16, 18), shots = { 0.3, 0.6, 0.85, 1.4, 1.7 } })
scene("Instinto Divino", { act = function(s)
	s.service.fillMeter(s.me)
	s.run(0.2)
	s.tap("Ultimate")
end, distance = 40, focus = Vector3.new(0, 1, 0), from = Vector3.new(14, 5, -14), shots = { 0.15, 0.36, 0.45, 0.6, 1.6 } })
local function impact(reaction)
	return function(s)
		s.engine.as("client", function()
			s.engine.client.require(s.engine.clientTree.Controllers.EffectsController).impact(s.me.model, s.target.model, nil, reaction, false)
		end)
	end
end
scene("Golpe forte", { act = impact("Knockdown"), shots = { 0.02, 0.05, 0.1, 0.15, 0.2 } })
scene("Downslam", { act = impact("Slam"), shots = { 0.03, 0.1, 0.2, 0.35, 0.6 } })
scene("Voo rápido", { act = function(s)
	s.tap("Flight")
	s.run(0.5)
	s.me.humanoid.MoveDirection = Vector3.new(0, 0, -1)
	s.run(0.8)
end, distance = 60, focus = Vector3.new(0, 1, 0), from = Vector3.new(4, 4, 15), shots = { 0.05, 0.1, 0.2, 0.3, 0.4 } })

local PRINCE, FURY = "ProudPrince", "UntamedFury"
local WIDE = Vector3.new(34, 14, 20)
scene("Royal Assault", { kit = PRINCE, act = use(1), shots = { 0.08, 0.18, 0.34, 0.5, 0.69 } })
scene("Bullet Storm", { kit = PRINCE, act = use(2), distance = 20, focus = Vector3.new(0, 0, -12), from = FAR, shots = { 0.15, 0.27, 0.45, 0.72, 0.9 } })
scene("Crushing Drop", { kit = PRINCE, act = use(3), distance = 7, shots = { 0.1, 0.25, 0.38, 0.46, 0.6 } })
scene("Purple Cannon", { kit = PRINCE, act = use(4), distance = 34, focus = Vector3.new(0, 0, -18), from = WIDE, shots = { 0.3, 0.5, 0.58, 0.66, 0.78 } })
scene("Final Judgment", { kit = PRINCE, act = use(1), ultimate = true, distance = 15, focus = Vector3.new(0, 4, -8), from = FAR, shots = { 0.3, 0.5, 0.74, 0.84, 1.0 } })
scene("Royal Explosion", { kit = PRINCE, act = use(2), ultimate = true, distance = 9, focus = Vector3.new(0, 1, 0), from = Vector3.new(24, 10, 14), shots = { 0.2, 0.45, 0.56, 0.68, 0.85 } })
scene("Destruction Sphere", { kit = PRINCE, act = use(3), ultimate = true, distance = 36, focus = Vector3.new(0, 2, -24), from = Vector3.new(50, 20, 24), shots = { 0.6, 0.85, 1.15, 1.44, 1.6 } })
scene("Ultimate Flash", { kit = PRINCE, act = use(4), ultimate = true, distance = 30, focus = Vector3.new(0, 0, -18), from = Vector3.new(40, 16, 18), shots = { 0.5, 0.8, 0.95, 1.4, 1.65 } })
scene("Savage Grip", { kit = FURY, act = use(1), shots = { 0.1, 0.22, 0.45, 0.64, 0.88 } })
scene("Wild Rush", { kit = FURY, act = use(2), distance = 18, focus = Vector3.new(0, 0, 0), shots = { 0.12, 0.25, 0.4, 0.66, 0.74 } })
scene("Ground Breaker", { kit = FURY, act = use(3), distance = 7, shots = { 0.2, 0.4, 0.49, 0.6, 0.8 } })
scene("Emerald Burst", { kit = FURY, act = use(4), distance = 18, focus = Vector3.new(0, 0, -12), from = FAR, shots = { 0.25, 0.43, 0.56, 0.68, 0.84 } })
scene("Primal Rampage", { kit = FURY, act = use(1), ultimate = true, distance = 7, shots = { 0.08, 0.21, 0.39, 1.28, 1.37 } })
scene("Giant Crusher", { kit = FURY, act = use(2), ultimate = true, distance = 9, shots = { 0.15, 0.36, 0.56, 0.66, 0.85 } })
scene("Omega Roar", { kit = FURY, act = use(3), ultimate = true, distance = 9, focus = Vector3.new(0, 1, 0), from = Vector3.new(24, 10, 14), shots = { 0.2, 0.42, 0.55, 0.65, 0.8 } })
scene("Emerald Catastrophe", { kit = FURY, act = use(4), ultimate = true, distance = 12, focus = Vector3.new(0, 3, 0), from = WIDE, shots = { 0.5, 0.85, 1.2, 1.82, 2.0 } })

fs.writeFile(process.args[1] or "efeitos.html", [[<!doctype html><meta charset="utf-8"><title>Efeitos</title><style>
body{margin:12px;background:#151922;color:#dfe5ef;font:13px system-ui}
section{display:flex;align-items:center;border-top:1px solid #2a3040}
h2{width:90px;font-size:14px;margin:0}figure{margin:3px;width:300px}svg{width:300px;display:block;background:#1d2330;isolation:isolate}
figcaption{text-align:center;color:#8d97aa}</style>]] .. table.concat(rows))
