--!nocheck
-- Fase 6: o arquivo do mapa contra o que o combate, o voo e o celular exigem dele. As
-- medidas são geométricas, com a forma exata de cada peça; como fica na tela e quantos
-- quadros por segundo dá, só o Roblox diz.
return function(shared, load, t, Engine, serverConfig, world)
	local Config = load(shared.Config.Combat)
	local limits = serverConfig().Movement
	local map = world.map()
	local CRATER = Vector3.new(0, -10, -193)
	local CEILING = Config.Flight.Ceiling
	local PLAYABLE = 282 -- raio, a partir da cratera; dali em diante é o sopé das montanhas

	local parts, solids = {}, {}
	-- Quase toda reta daqui é vertical: a grade guarda, por quadrado do chão, as peças cuja
	-- caixa passa por ele.
	local CELL = 16
	local grid = {}
	local function cellKey(x, z)
		return math.floor(x / CELL) * 4096 + math.floor(z / CELL)
	end
	local function store(solid, frame)
		local _, _, _, xx, xy, xz, _, _, _, zx, zy, zz = frame:GetComponents()
		local half, center = solid.half, solid.position
		local wide = math.abs(xx) * half.X + math.abs(xy) * half.Y + math.abs(xz) * half.Z + 0.01
		local deep = math.abs(zx) * half.X + math.abs(zy) * half.Y + math.abs(zz) * half.Z + 0.01
		for column = math.floor((center.X - wide) / CELL), math.floor((center.X + wide) / CELL) do
			for row = math.floor((center.Z - deep) / CELL), math.floor((center.Z + deep) / CELL) do
				local key = column * 4096 + row
				grid[key] = grid[key] or {}
				table.insert(grid[key], solid)
			end
		end
	end
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			if item.CanCollide then
				-- Os campos são lidos uma vez só: cada leitura de Instance é cara no Lune.
				local frame, size = item.CFrame, item.Size
				table.insert(solids, {
					part = item,
					group = item.Parent.Name,
					inverse = frame:Inverse(),
					position = frame.Position,
					half = size / 2,
					reach = size.Magnitude / 2,
					shape = if item.ClassName == "WedgePart" then "Wedge"
						elseif item:IsA("Part") and item.Shape == Enum.PartType.Cylinder then "Cylinder"
						else "Block",
				})
				store(solids[#solids], frame)
			end
		end
	end

	-- Trecho da reta dentro da peça, em studs a partir da origem. "unit" é unitário.
	local function span(solid, origin, unit)
		local from = solid.inverse * origin
		local way = (solid.inverse - solid.inverse.Position) * unit
		local half = solid.half
		local low, high = -math.huge, math.huge
		local function keep(distance, slope) -- distance + slope * t <= 0
			if math.abs(slope) < 1e-9 then
				if distance > 0 then
					high = -math.huge
				end
			elseif slope > 0 then
				high = math.min(high, -distance / slope)
			else
				low = math.max(low, -distance / slope)
			end
		end
		keep(from.X - half.X, way.X)
		keep(-from.X - half.X, -way.X)
		if solid.shape == "Cylinder" then -- o comprimento é o eixo X
			local a = way.Y * way.Y + way.Z * way.Z
			local b = from.Y * way.Y + from.Z * way.Z
			local c = from.Y * from.Y + from.Z * from.Z - half.Y * half.Y
			if a < 1e-9 then
				if c > 0 then
					return nil
				end
			else
				local root = b * b - a * c
				if root < 0 then
					return nil
				end
				low = math.max(low, (-b - math.sqrt(root)) / a)
				high = math.min(high, (-b + math.sqrt(root)) / a)
			end
		else
			keep(from.Y - half.Y, way.Y)
			keep(-from.Y - half.Y, -way.Y)
			keep(from.Z - half.Z, way.Z)
			keep(-from.Z - half.Z, -way.Z)
			if solid.shape == "Wedge" then -- a face inclinada sobe em direção a +Z
				keep(from.Y / half.Y - from.Z / half.Z, way.Y / half.Y - way.Z / half.Z)
			end
		end
		return if low < high then low else nil, high
	end

	local function near(solid, origin, unit, length)
		local offset = solid.position - origin
		local along = math.clamp(offset:Dot(unit), 0, length)
		return (offset - unit * along).Magnitude <= solid.reach
	end

	-- Primeira peça que a reta encontra. "group" limita a busca.
	local function cast(origin, direction, group)
		local length, unit = direction.Magnitude, direction.Unit
		local best, found = length, nil
		local isVertical = direction.X == 0 and direction.Z == 0
		for _, solid in if isVertical then grid[cellKey(origin.X, origin.Z)] or {} else solids do
			if (not group or solid.group == group) and near(solid, origin, unit, length) then
				local low, high = span(solid, origin, unit)
				if low and high > 0 and math.max(low, 0) < best then
					best, found = math.max(low, 0), solid
				end
			end
		end
		return found, found and origin + unit * best
	end

	local function floorAt(x, z, from)
		local solid, point = cast(Vector3.new(x, from or 60, z), Vector3.new(0, -140, 0))
		return if point then point.Y else nil, solid
	end

	-- Peças que tocam um cilindro em pé: medido por retas verticais no centro e na borda.
	local function column(x, z, radius, bottom, top, ignore)
		for step = 0, 8 do
			local angle = step / 8 * math.pi * 2
			local spread = if step == 8 then 0 else radius
			local origin = Vector3.new(x + math.cos(angle) * spread, top, z + math.sin(angle) * spread)
			local solid = cast(origin, Vector3.new(0, bottom - top, 0))
			if solid and not (ignore and ignore(solid)) then
				return solid
			end
		end
		return nil
	end

	local function groupParts(name)
		return map:FindFirstChild(name):GetChildren()
	end

	print("Mapa: o arquivo")

	t.test("o arquivo é o que o gerador produz agora", function()
		local expected = {}
		for _, item in world.layout() do
			expected[item.group] = expected[item.group] or {}
			table.insert(expected[item.group], item)
		end
		local REBUILD = 'rode "lune run tools/map/build"'
		for _, group in map:GetChildren() do
			t.truthy(expected[group.Name], `grupo {group.Name}: {REBUILD}`)
		end
		for group, list in expected do
			local made = groupParts(group)
			t.equal(#made, #list, `peças em {group}: {REBUILD}`)
			for index, item in list do
				local part = made[index]
				local label = `{group}.{item.name} nº {index}: {REBUILD}`
				t.equal(part.Name, item.name, label)
				t.truthy((part.Size - item.size).Magnitude < 0.001, label)
				-- Com folga: o arquivo guarda os números com menos casas.
				local wanted = { item.frame:GetComponents() }
				for axis, value in { part.CFrame:GetComponents() } do
					t.near(value, wanted[axis], 0.001, label)
				end
			end
		end
	end)

	t.test("só há peças simples, presas e sem evento de toque", function()
		local allowed = { Part = true, WedgePart = true, SpawnLocation = true } -- TrussPart viraria voo
		for _, part in parts do
			local name = `{part.Parent.Name}.{part.Name}`
			t.truthy(allowed[part.ClassName], `{name}: {part.ClassName}`)
			t.equal(part.Anchored, true, `{name} preso`)
			t.equal(part.CanTouch, false, `{name} CanTouch`)
			t.equal(part.CanQuery, part.CanCollide, `{name}: raio e corpo têm de concordar`)
			for _, axis in { "X", "Y", "Z" } do
				t.truthy(part.Size[axis] >= 0.05 and part.Size[axis] <= 2048, `{name}: tamanho {part.Size}`)
			end
		end
	end)

	t.test("o mapa cabe no orçamento de peças do celular", function()
		local shadows = 0
		for _, part in parts do
			shadows += if part.CastShadow then 1 else 0
		end
		t.truthy(#parts <= 2400, `{#parts} peças`)
		t.truthy(#solids <= 1750, `{#solids} com colisão`)
		t.truthy(shadows <= 850, `{shadows} com sombra`)
	end)

	t.test("o que segura o corpo nunca sai da memória", function()
		for _, name in { "Terreno", "Arena", "Treino", "Limite", "Montanhas" } do
			local group = map:FindFirstChild(name)
			t.equal(group.ClassName, "Model", name)
			t.equal(group.ModelStreamingMode, Enum.ModelStreamingMode.Persistent, name)
		end
	end)

	t.test("enfeite não atrapalha: sem colisão, sem sombra e com etiqueta", function()
		local details = groupParts("Detalhes")
		t.truthy(#details > 100, `{#details} enfeites`)
		for _, part in details do
			t.equal(part.CanCollide, false)
			t.equal(part.CastShadow, false)
			t.truthy(part:HasTag("MapDetail"))
		end
	end)

	print("Mapa: chão e limites")

	t.test("não há buraco no chão, e ele é sempre de um grupo permanente", function()
		local permanent = { Terreno = true, Arena = true, Treino = true, Montanhas = true }
		for x = -PLAYABLE, PLAYABLE, 9 do
			for z = -PLAYABLE, PLAYABLE, 9 do
				if x * x + z * z <= PLAYABLE * PLAYABLE then
					local origin = Vector3.new(x + CRATER.X + 0.37, 200, z + CRATER.Z + 0.41)
					local found = nil
					for group in permanent do
						local _, point = cast(origin, Vector3.new(0, -240, 0), group)
						found = if point and (not found or point.Y > found) then point.Y else found
					end
					t.truthy(found and found > -12, `buraco em {origin.X}, {origin.Z}`)
				end
			end
		end
	end)

	t.test("nenhuma ladeira faz um dash parecer trapaça", function()
		local fastest = 0
		for _, dash in Config.Dash do
			fastest = math.max(fastest, dash.speed)
		end
		for x = -270, 270, 12 do
			for z = -270, 270, 12 do
				if x * x + z * z <= 270 * 270 then
					local origin = Vector3.new(x + 0.3, 60, z + CRATER.Z + 0.3)
					local _, here = cast(origin, Vector3.new(0, -140, 0), "Terreno")
					for _, step in { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1) } do
						local _, there = cast(origin + step, Vector3.new(0, -140, 0), "Terreno")
						if here and there then
							local rise = math.abs(there.Y - here.Y) * fastest
							t.truthy(rise <= limits.MaxRiseSpeed, `sobe {rise} studs/s em {origin.X}, {origin.Z}`)
						end
					end
				end
			end
		end
	end)

	t.test("a parede invisível fecha o mapa até acima do teto de voo", function()
		for turn = 0, 71 do
			local angle = (turn + 0.5) / 72 * math.pi * 2
			local unit = Vector3.new(math.sin(angle), 0, math.cos(angle))
			for _, height in { 12, 60, 120, CEILING, CEILING + 20 } do
				local origin = Vector3.new(CRATER.X, height, CRATER.Z)
				local wall, point = cast(origin, unit * 330, "Limite")
				t.truthy(wall, `aberto a {math.deg(angle)}° e {height} de altura`)
				local radius = ((point - origin) * Vector3.new(1, 0, 1)).Magnitude
				t.truthy(radius > PLAYABLE and radius < 300, `parede no raio {radius}`)
			end
		end
		for _, wall in groupParts("Limite") do
			t.equal(wall.Transparency, 1)
			t.equal(wall.CastShadow, false)
		end
	end)

	print("Mapa: lugares")

	t.test("há de onde nascer, com chão firme e nada em cima", function()
		local spawns = {}
		for _, part in parts do
			if part.ClassName == "SpawnLocation" then
				table.insert(spawns, part)
			end
		end
		t.equal(#spawns, 5)
		for _, spawn in spawns do
			t.equal(spawn.Neutral, true)
			t.equal(spawn.Duration, 0)
			t.truthy(spawn.CFrame.LookVector.Z < -0.99, "olha para a cratera")
			local position = spawn.CFrame.Position -- o Lune não calcula Position
			local top = position.Y + spawn.Size.Y / 2
			local blocked = column(position.X, position.Z, 3, top + 0.1, top + 16)
			t.truthy(not blocked, blocked and `{blocked.part.Name} sobre a chegada`)
		end
	end)

	t.test("ninguém nasce antes de o chão chegar; sem o aviso, nasce do mesmo jeito", function()
		for delay, expected in { [0] = 0.1, [2] = 2, [false] = 4 } do
			local engine = Engine.new({ mapDelay = delay })
			local began, born = engine.now, nil
			engine.start()
			engine.run(6, function()
				born = born or (engine.player.Character and engine.now)
			end)
			t.truthy(born, `atraso {delay}: não nasceu`)
			if expected > 0.5 then -- antes disso o próprio start já andou meio segundo
				t.near(born - began, expected, 0.2, `atraso {delay}`)
			end
		end
	end)

	t.test("quem sai antes de o chão chegar não nasce nem fica guardado", function()
		local engine = Engine.new({ mapDelay = 2 })
		engine.start()
		local player = engine.player
		player.Parent = nil
		engine.players.PlayerRemoving:Fire(player)
		engine.run(6)
		t.equal(player.Character, nil)
	end)

	t.test("da chegada até o centro da arena dá para ir andando", function()
		-- Em x = 0 a reta cairia exatamente na emenda entre dois triângulos.
		local lane = 0.05
		local previous = floorAt(lane, 45)
		for z = 44.5, CRATER.Z, -0.5 do
			local height = floorAt(lane, z)
			t.truthy(height, `sem chão em z {z}`)
			t.truthy(height - previous <= 1.6, `degrau de {height - previous} na ida, em z {z}`)
			t.truthy(previous - height <= 1.6, `degrau de {previous - height} na volta, em z {z}`)
			previous = height
		end
		t.near(previous, -9.4, 0.05)
	end)

	t.test("os bonecos nascem na área de treino, soltos e perto do chão", function()
		local engine = Engine.new()
		engine.start()
		local count = 0
		for _, model in engine.workspace:GetChildren() do
			local title = model.Name:match("^Boneco %((.+)%)$")
			if title then
				count += 1
				local home = model.HumanoidRootPart.Position
				local height, floor = floorAt(home.X, home.Z, 50)
				t.equal(floor.group, "Treino", title)
				t.near(height, 0.6, 0.05, title)
				local blocked = column(home.X, home.Z, 3, height + 0.1, 40)
				t.truthy(not blocked, blocked and `{title}: {blocked.part.Name} no caminho`)
			end
		end
		t.equal(count, 4)
	end)

	t.test("nada de fora invade o piso de treino", function()
		for x = -64, 48, 4 do
			for z = -58, 2, 4 do
				local solid, point = cast(Vector3.new(x + 0.3, 24, z + 0.3), Vector3.new(0, -26, 0))
				t.truthy(solid, `sem piso em {x}, {z}`)
				t.equal(solid.group, "Treino", `em {x}, {z}, altura {point.Y}`)
			end
		end
	end)

	t.test("a arena é aberta: nada em pé no piso e céu livre acima dela", function()
		for x = -64, 64, 8 do
			for z = -64, 64, 8 do
				if x * x + z * z <= 62 * 62 then
					local solid, point = cast(Vector3.new(x + 0.3, CEILING + 20, CRATER.Z + z + 0.3), Vector3.new(0, -CEILING - 40, 0))
					t.equal(solid.group, "Arena", `em {x}, {z}`)
					t.truthy(point.Y < -9 and point.Y > -10.1, `altura {point.Y} em {x}, {z}`)
				end
			end
		end
	end)

	t.test("as ilhas dão onde pousar abaixo do teto de voo, longe umas das outras", function()
		local tops = {}
		for _, part in groupParts("Ilhas") do
			if part.Material == Enum.Material.Grass then
				local position = part.CFrame.Position
				local spot = Vector3.new(position.X, 0, position.Z)
				tops[string.format("%.0f %.0f", spot.X, spot.Z)] = { spot = spot, part = part }
			end
		end
		local list = {}
		for _, island in tops do
			table.insert(list, island)
		end
		t.equal(#list, 8)
		for index, island in list do
			local height, floor = floorAt(island.spot.X, island.spot.Z, CEILING)
			t.equal(floor.group, "Ilhas", "topo livre")
			t.truthy(height >= 60 and height <= CEILING - 40, `altura {height}`)
			for other = index + 1, #list do
				t.truthy((list[other].spot - island.spot).Magnitude > 45, "ilhas coladas")
			end
		end
	end)

	t.test("há o que o pedido lista: montanhas, rochas, mata e arena de doze lâminas", function()
		local function count(group, name)
			local total = 0
			for _, part in groupParts(group) do
				total += if part.Name:match(name) then 1 else 0
			end
			return total
		end
		t.truthy(count("Montanhas", ".") > 300)
		t.truthy(count("Rochas", "^Rocha$") > 200)
		t.truthy(count("Arvores", "^Tronco$") >= 45, `{count("Arvores", "^Tronco$")} árvores`)
		t.equal(count("Arena", "^Lamina%d+$"), 12)
		t.equal(count("Agua", "."), 1)
	end)

	print("Mapa: qualidade gráfica")

	local function bootWithMap()
		local engine = Engine.new()
		local collection = engine.services.CollectionService
		local s = { engine = engine }
		function s.detail()
			local part = engine.make("Part")
			part.Parent = engine.workspace
			collection:AddTag(part, "MapDetail")
			return part
		end
		for _, class in { "BloomEffect", "SunRaysEffect", "ColorCorrectionEffect" } do
			s[class] = engine.make(class)
			s[class].Enabled = true
			s[class].Parent = engine.services.Lighting
		end
		s.early = s.detail()
		engine.start()
		local settings = engine.client.require(engine.clientTree.Settings)
		function s.quality(value)
			engine.as("client", function() settings.set({ [settings.QUALITY] = value }) end)
		end
		return s
	end

	t.test("na qualidade baixa os enfeites somem, até os que chegam depois", function()
		local s = bootWithMap()
		t.truthy((s.early.LocalTransparencyModifier or 0) == 0, "na média aparecem")
		s.quality(1)
		t.equal(s.early.LocalTransparencyModifier, 1)
		local late = s.detail()
		t.equal(late.LocalTransparencyModifier, 1)
		s.quality(2)
		t.equal(s.early.LocalTransparencyModifier, 0)
		t.equal(late.LocalTransparencyModifier, 0)
		t.equal(s.detail().LocalTransparencyModifier, 0)
	end)

	t.test("brilho e raios de sol só na qualidade alta; a cor do mapa fica sempre", function()
		local s = bootWithMap()
		for quality, expected in { false, false, true } do
			s.quality(quality)
			t.equal(s.BloomEffect.Enabled, expected, `brilho na {quality}`)
			t.equal(s.SunRaysEffect.Enabled, expected, `raios na {quality}`)
			t.equal(s.ColorCorrectionEffect.Enabled, true)
		end
	end)
end
