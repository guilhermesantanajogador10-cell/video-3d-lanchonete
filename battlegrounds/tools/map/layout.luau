--!nocheck
-- O desenho do mapa: a Bacia. Um impacto antigo abriu uma cratera, e tudo em volta ficou
-- inclinado para longe dela: as doze lâminas da borda, as pontas de pedra e as árvores.
-- São as mesmas doze lâminas da barra de Ultimate.
--
-- Devolve uma lista de peças. Aqui o centro é a cratera e +Z é o sul, de onde se nasce;
-- OFFSET leva tudo para o lugar final, com a área de treino perto da origem.

local roblox = require("@lune/roblox")
local Geometry = require("./geometry")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local hex, shade, flat, bump, lerp = Geometry.hex, Geometry.shade, Geometry.flat, Geometry.bump, Geometry.lerp

local OFFSET = Vector3.new(0, 0, -193)
local SECTORS = 32
local RINGS = { 64, 92, 125, 160, 200, 240, 285 } -- raios dos anéis do terreno
local ARENA_DEPTH = -10
local LIMIT = 290 -- parede invisível
local LEAN = math.rad(20)
local BAND = 12 -- altura de cada camada de rocha

local YARD = Vector3.new(-8, 0, 165)
local TERRACE = Vector3.new(0, 0, 238)
local PLATEAU = Vector3.new(0, 0, -215)
local KNOLL = Vector3.new(-150, 0, 150)
local POND = Vector3.new(141.42, 0, -141.42)

local GRASS = { hex(0x8F8B52), hex(0x868551), hex(0x9A9258) }
local OCHRE = { hex(0xB07A52), hex(0xA87049) }
local STRATA = { hex(0x9A5A48), hex(0xB8735A), hex(0xC9936B), hex(0xAB6653), hex(0xD8B48C), hex(0xBC8064) }
local BONE, PALE, INK = hex(0xE3DACA), hex(0xCDC2AE), hex(0x23262D)
local LEAVES = { hex(0x2F6E62), hex(0x3C8472), hex(0x275A55) }
local TRUNK, WATER = hex(0x4A3530), hex(0x5FA3A6)

local function polar(angle, radius)
	return Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius)
end

return function()
	local random = Geometry.random(20260)
	local parts, triangles, taken = {}, {}, {}

	local function pick(list)
		return list[math.min(#list, 1 + math.floor(random(0, #list)))]
	end

	-- options: class, shape, name, ghost (sem colisão), detail (some na qualidade baixa),
	-- shadow, transparency.
	local function add(group, size, frame, color, material, options)
		options = options or {}
		table.insert(parts, {
			group = group,
			class = options.class or "Part",
			shape = options.shape,
			name = options.name or "Peca",
			size = size,
			frame = frame + OFFSET,
			color = color,
			material = material,
			ghost = options.ghost or false,
			detail = options.detail or false,
			shadow = options.shadow or false,
			transparency = options.transparency or 0,
			text = options.text,
		})
	end

	local function disc(group, center, radius, height, color, material, options)
		options = options or {}
		options.shape = "Cylinder"
		-- O comprimento do cilindro é o eixo X. "center" é o meio da face de cima.
		local frame = CFrame.new(center - Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		add(group, Vector3.new(height, radius * 2, radius * 2), frame, color, material, options)
	end

	---------------------------------------------------------------- terreno

	local function heightAt(point, noise)
		local y = noise * 2.5
		y += 30 * bump(point, PLATEAU, 40, 115)
		y += 15 * bump(point, KNOLL, 15, 72)
		y -= 5 * bump(point, POND, 6, 38)
		y = lerp(y, 0, bump(point, YARD, 74, 108))
		-- O vértice logo à frente da chegada fica na altura do treino.
		return lerp(y, 5, bump(point, TERRACE, 26, 37))
	end

	local function surface(group, a, b, c, color, material, ghost)
		for _, wedge in Geometry.triangle(a, b, c, 6) do
			if wedge.size.Y > 0.05 and wedge.size.Z > 0.05 then
				add(group, wedge.size, wedge.frame, color, material, { class = "WedgePart", name = group, ghost = ghost })
			end
		end
	end

	local function ringPoints(radius, height, jitter)
		local points = {}
		for sector = 1, SECTORS do
			local angle = (sector - 1) / SECTORS * math.pi * 2
			local point = polar(angle, radius)
			local isFixed = bump(point, YARD, 80, 110) > 0 or bump(point, POND, 20, 50) > 0
			local spin, push = random(-1, 1) * math.rad(2.5), random(-1, 1) * 6
			if jitter and not isFixed then
				point = polar(angle + spin, radius + push)
			end
			points[sector] = point + Vector3.new(0, height(point, angle), 0)
		end
		return points
	end

	local function connect(inner, outer, paint)
		for sector = 1, SECTORS do
			local after = sector % SECTORS + 1
			local a, b, c, d = inner[sector], inner[after], outer[after], outer[sector]
			local pairs = if sector % 2 == 0 then { { a, b, c }, { a, c, d } } else { { a, b, d }, { b, c, d } }
			for _, triangle in pairs do
				paint(triangle[1], triangle[2], triangle[3])
			end
		end
	end

	local previous
	for index, radius in RINGS do
		local points = ringPoints(radius, function(point)
			if index == 1 then
				return ARENA_DEPTH
			elseif index == 2 then
				return 0
			end
			-- A borda de fora sobe um pouco, menos atrás da chegada.
			local rim = if index == #RINGS then 7 * (1 - bump(point, TERRACE, 50, 90)) else 0
			return heightAt(point, random(-1, 1)) + rim
		end, index > 2 and index < #RINGS)
		if previous then
			connect(previous, points, function(a, b, c)
				local normal = (b - a):Cross(c - a).Unit
				local isSteep = math.abs(normal.Y) < 0.95
				local isShore = flat((a + b + c) / 3 - POND).Magnitude < 60
				local isRock = index == 2 or (isSteep and not isShore)
				local color = shade(pick(if isRock then OCHRE else GRASS), random(0.96, 1.04))
				table.insert(triangles, { a, b, c })
				surface("Terreno", a, b, c, color, if isRock then "Ground" else "Grass")
			end)
		end
		previous = points
	end

	local function groundAt(x, z)
		for _, triangle in triangles do
			local y = Geometry.heightOn(triangle, x, z)
			if y then
				return y
			end
		end
		return ARENA_DEPTH
	end

	---------------------------------------------------------------- montanhas e limite

	local function strataColor(y)
		return STRATA[math.floor(y / BAND) % #STRATA + 1]
	end

	-- Nas montanhas a cor clareia com a altura, sem faixas.
	local function peakColor(y)
		if y < 75 then
			return STRATA[1]:Lerp(STRATA[3], math.clamp((y - 20) / 55, 0, 1))
		end
		return STRATA[3]:Lerp(PALE, math.clamp((y - 75) / 75, 0, 1))
	end

	local peaks = {
		{ radius = 312, low = 20, high = 46 },
		{ radius = 350, low = 66, high = 128 },
		{ radius = 405, low = 108, high = 205 },
	}
	for index, peak in peaks do
		local points = ringPoints(peak.radius, function(_, angle)
			-- Ondas longas, para haver picos e passagens; mais alto ao norte.
			local wave = 0.5 + 0.3 * math.sin(angle * 3 + index) + 0.2 * math.sin(angle * 7 + 1.3)
			local north = 0.85 - 0.15 * math.cos(angle)
			return lerp(peak.low, peak.high, math.clamp(wave + random(-0.18, 0.18), 0, 1)) * north
		end, true)
		connect(previous, points, function(a, b, c)
			local y = (a.Y + b.Y + c.Y) / 3
			-- Só a primeira fileira é alcançável.
			surface("Montanhas", a, b, c, shade(peakColor(y), random(0.94, 1.05)), "Rock", index > 1)
		end)
		previous = points
	end

	for sector = 1, SECTORS do
		local angle = (sector - 0.5) / SECTORS * math.pi * 2
		local width = 2 * (LIMIT + 6) * math.tan(math.pi / SECTORS) + 1
		add(
			"Limite",
			Vector3.new(width, 300, 6),
			CFrame.new(polar(angle, LIMIT + 3) + Vector3.new(0, 105, 0)) * CFrame.Angles(0, angle, 0),
			INK,
			"SmoothPlastic",
			{ name = "Limite", transparency = 1 }
		)
	end

	---------------------------------------------------------------- arena do impacto

	disc("Arena", Vector3.new(0, ARENA_DEPTH, 0), 66, 6, PALE, "Limestone", { name = "Piso" })
	disc("Arena", Vector3.new(0, ARENA_DEPTH + 0.12, 0), 47, 1, INK, "Slate", { name = "Aro" })
	disc("Arena", Vector3.new(0, ARENA_DEPTH + 0.24, 0), 45.4, 1, BONE, "Limestone", { name = "Piso" })
	disc("Arena", Vector3.new(0, ARENA_DEPTH + 0.48, 0), 15, 1, INK, "Slate", { name = "Aro" })
	disc("Arena", Vector3.new(0, ARENA_DEPTH + 0.6, 0), 13.4, 1, BONE, "Limestone", { name = "Centro" })
	for index = 1, 12 do
		local angle = (index - 0.5) / 12 * math.pi * 2
		add(
			"Arena",
			Vector3.new(0.9, 1, 29),
			CFrame.new(polar(angle, 30.2) + Vector3.new(0, ARENA_DEPTH - 0.14, 0)) * CFrame.Angles(0, angle, 0),
			INK,
			"Slate",
			{ name = "Raio" }
		)
		-- As doze lâminas crescem em volta da borda, como na barra de Ultimate.
		local height = 10 + index * 1.9
		local base = polar(angle, 103)
		local frame = CFrame.new(base + Vector3.new(0, groundAt(base.X, base.Z), 0))
			* CFrame.Angles(0, angle, 0)
			* CFrame.Angles(LEAN, 0, 0)
		add(
			"Arena",
			Vector3.new(8, height + 4, 3.2),
			frame * CFrame.new(0, height / 2 - 2, 0),
			BONE,
			"Limestone",
			{ name = `Lamina{index}`, shadow = true }
		)
		add(
			"Arena",
			Vector3.new(3.2, 5, 8),
			frame * CFrame.new(0, height + 2.5, 0) * CFrame.Angles(0, math.pi / 2, 0),
			BONE,
			"Limestone",
			{ class = "WedgePart", name = `Ponta{index}`, shadow = true }
		)
		add(
			"Arena",
			Vector3.new(8.3, 1.4, 3.5),
			frame * CFrame.new(0, height - 1.6, 0),
			INK,
			"Slate",
			{ name = "Faixa", ghost = true }
		)
		table.insert(taken, { base, 9 })
	end

	---------------------------------------------------------------- rochas

	-- Camada de seis lados: três caixas cruzadas.
	local function slab(group, center, radius, height, yaw, color, material, options)
		for turn = 0, 2 do
			add(
				group,
				Vector3.new(radius * 2, height - turn * 0.06, radius * 1.155),
				CFrame.new(center - Vector3.new(0, turn * 0.03, 0)) * CFrame.Angles(0, yaw + turn * math.pi / 3, 0),
				color,
				material,
				options
			)
		end
	end

	-- Formação em camadas. As camadas seguem a mesma altura em todo o mapa, como rocha de
	-- verdade, e dão onde pousar.
	local function butte(x, z, radius, height, lean)
		local base = groundAt(x, z)
		local away = Vector3.new(x, 0, z).Unit
		local top, y = base + height, base - 10
		local yaw = random(0, math.pi / 3)
		while y < top - 1 do
			local upper = (math.floor(y / BAND) + 1) * BAND
			if upper - y < 3 then
				upper += BAND
			end
			if top - upper < 3 then
				upper = top
			end
			upper = math.min(upper, top)
			local rise = math.max(0, y - base)
			local width = radius * (1 - 0.34 * rise / height) * random(0.88, 1.1)
			local center = Vector3.new(x, (y + upper) / 2, z) + away * (rise * (lean or 0.1))
			local color = shade(strataColor((y + upper) / 2), random(0.96, 1.05))
			slab("Rochas", center, width, upper - y, yaw, color, "Rock", { name = "Rocha", shadow = true })
			yaw += random(-0.12, 0.12)
			y = upper
		end
		table.insert(taken, { Vector3.new(x, 0, z), radius * 1.3 })
	end

	-- Pontas de pedra inclinadas para longe da cratera.
	local function shards(x, z, count, tallest)
		for index = 1, count do
			local spot = Vector3.new(x + random(-7, 7), 0, z + random(-7, 7))
			local height = tallest * (1 - (index - 1) * 0.22)
			local width = random(3.5, 5.5)
			local frame = CFrame.new(spot + Vector3.new(0, groundAt(spot.X, spot.Z), 0))
				* CFrame.Angles(0, math.atan2(spot.X, spot.Z) + random(-0.25, 0.25), 0)
				* CFrame.Angles(LEAN, 0, 0)
			local color = shade(STRATA[1], random(0.8, 1))
			add(
				"Rochas",
				Vector3.new(width, height + 5, width * 0.7),
				frame * CFrame.new(0, height / 2 - 2.5, 0),
				color,
				"Slate",
				{ name = "Ponta", shadow = true }
			)
			add(
				"Rochas",
				Vector3.new(width * 0.7, width * 1.6, width),
				frame * CFrame.new(0, height + width * 0.8, 0) * CFrame.Angles(0, math.pi / 2, 0),
				color,
				"Slate",
				{ class = "WedgePart", name = "Ponta", shadow = true }
			)
		end
		table.insert(taken, { Vector3.new(x, 0, z), 13 })
	end

	-- Arco de um lado ao outro do desfiladeiro, na direção Z.
	local function arch(x, reach, height)
		butte(x, -reach, 8, height, 0)
		butte(x, reach, 8, height, 0)
		local y = math.max(groundAt(x, -reach), groundAt(x, reach)) + height
		for layer = 0, 1 do
			add(
				"Rochas",
				Vector3.new(12 - layer * 2, 6, reach * 2 + 14 - layer * 8),
				CFrame.new(x, y + 2 + layer * 6, 0),
				strataColor(y + layer * BAND),
				"Rock",
				{ name = "Arco", shadow = true }
			)
		end
		for _, side in { 0, math.pi } do
			-- Cunha de cabeça para baixo entre o pilar e o vão.
			add(
				"Rochas",
				Vector3.new(9, 11, 12),
				CFrame.new(x, y - 6.5, 0)
					* CFrame.Angles(0, side, 0)
					* CFrame.new(0, 0, reach - 12)
					* CFrame.Angles(0, 0, math.pi),
				strataColor(y),
				"Rock",
				{ class = "WedgePart", name = "Arco", shadow = true }
			)
		end
	end

	-- Desfiladeiro, a oeste.
	for _, rock in {
		{ -135, -46, 14, 44 }, { -176, -52, 17, 64 }, { -222, -46, 16, 54 },
		{ -138, 47, 13, 38 }, { -184, 54, 18, 72 }, { -228, 48, 15, 48 },
		-- Planalto, ao norte.
		{ -76, -150, 12, 42 }, { 82, -156, 14, 50 }, { -36, -255, 16, 60 }, { 34, -250, 18, 78 },
		{ -118, -222, 15, 58 }, { 104, -228, 15, 62 },
		-- Leste e sul.
		{ 222, 24, 12, 44 }, { 196, 100, 11, 36 }, { -100, 226, 12, 38 }, { 96, 232, 14, 46 }, { -232, 112, 13, 40 },
	} do
		butte(rock[1], rock[2], rock[3], rock[4])
	end
	arch(-157, 30, 40)
	arch(-204, 32, 56)
	for _, place in {
		{ 52, -128, 4, 26 }, { -122, 82, 4, 24 }, { 168, -62, 5, 34 }, { 238, -56, 4, 28 },
		{ -250, 4, 4, 30 }, { 158, 178, 4, 26 }, { -60, -196, 3, 22 }, { 128, 62, 3, 20 },
	} do
		shards(place[1], place[2], place[3], place[4])
	end

	---------------------------------------------------------------- ilhas no ar

	-- Cobertura e pouso para o combate aéreo.
	for _, island in {
		{ 24, 100, 66, 13 }, { 72, 152, 96, 16 }, { 128, 112, 124, 11 }, { 176, 96, 82, 13 },
		{ 208, 176, 118, 17 }, { 252, 118, 74, 14 }, { 292, 190, 100, 15 }, { 332, 128, 132, 11 },
	} do
		local spot = polar(math.rad(island[1]), island[2])
		local y, radius, yaw = island[3], island[4], random(0, 1)
		slab("Ilhas", spot + Vector3.new(0, y - 1.5, 0), radius, 3, yaw, pick(GRASS), "Grass", { name = "Ilha", shadow = true })
		local lower = y - 3
		for layer, share in { 0.9, 0.64, 0.38, 0.16 } do
			local height = radius * 0.46
			slab(
				"Ilhas",
				spot + Vector3.new(0, lower - height / 2, 0),
				radius * share,
				height,
				yaw + layer * 0.2,
				shade(STRATA[layer], random(0.95, 1.05)),
				"Rock",
				{ name = "Ilha", shadow = true }
			)
			lower -= height
		end
	end

	---------------------------------------------------------------- lago

	disc("Agua", POND + Vector3.new(0, -2.2, 0), 33, 0.4, WATER, "SmoothPlastic", { name = "Agua", ghost = true, transparency = 0.35 })
	table.insert(taken, { POND, 32 })

	---------------------------------------------------------------- área de treino e chegada

	-- Em coordenadas finais: os bonecos estão em DummyService.
	local function yard(size, x, y, z, color, material, options)
		add("Treino", size, CFrame.new(Vector3.new(x, y, z) - OFFSET), color, material, options)
	end
	yard(Vector3.new(116, 4, 64), -8, -1.6, -28, INK, "Slate", { name = "Borda" })
	for column = 0, 3 do
		for row = 0, 1 do
			yard(Vector3.new(27.2, 1, 29.4), -50 + column * 28, 0.1, -43 + row * 30, if (column + row) % 2 == 0 then BONE else PALE, "Limestone", { name = "Piso" })
		end
	end
	for line = 0, 4 do -- a cada 10 studs a partir dos bonecos parados
		yard(Vector3.new(44, 0.3, 0.5), -7, 0.55, -24 + line * 6, INK, "Slate", { name = "Linha", ghost = true })
	end
	yard(Vector3.new(24, 12, 3), -44, 6, -52, BONE, "Limestone", { name = "Parede", shadow = true })
	yard(Vector3.new(24.4, 1.2, 3.4), -44, 10, -52, INK, "Slate", { name = "Faixa", ghost = true })
	yard(Vector3.new(34, 4, 2), 30, 2, -58, PALE, "Limestone", { name = "Mureta", shadow = true })
	yard(Vector3.new(30, 10.6, 24), 72, 5.3, -37.5, PALE, "Limestone", { name = "Plataforma", shadow = true })
	add(
		"Treino",
		Vector3.new(18, 1.5, 34),
		CFrame.new(Vector3.new(72, 5.4, -10) - OFFSET) * CFrame.Angles(math.rad(18), 0, 0),
		BONE,
		"Limestone",
		{ name = "Rampa", shadow = true }
	)
	for _, corner in { { -64, 2 }, { 48, 2 }, { -64, -58 }, { 48, -58 } } do
		local spot = Vector3.new(corner[1], 0, corner[2]) - OFFSET
		local frame = CFrame.new(spot) * CFrame.Angles(0, math.atan2(spot.X, spot.Z), 0) * CFrame.Angles(LEAN, 0, 0)
		add("Treino", Vector3.new(2.4, 12, 1.4), frame * CFrame.new(0, 4, 0), BONE, "Limestone", { name = "Marco", shadow = true })
	end
	yard(Vector3.new(20, 5, 1), -46, 4.5, 5, INK, "Slate", { name = "Placa", shadow = true, text = "ÁREA DE TREINO" })
	table.insert(taken, { YARD, 74 })
	table.insert(taken, { Vector3.new(72, 0, -22) - OFFSET, 32 }) -- rampa e plataforma

	local floor = groundAt(TERRACE.X, TERRACE.Z)
	-- Três degraus, para subir andando: raio, altura da face de cima, cor.
	for _, step in { { 21, 0.7, INK }, { 23.5, -0.5, PALE }, { 26, -1.7, INK } } do
		disc("Treino", TERRACE + Vector3.new(0, floor + step[2], 0), step[1], 4, step[3], "Slate", { name = "Chegada" })
	end
	disc("Treino", TERRACE + Vector3.new(0, floor + 0.9, 0), 19.6, 2, BONE, "Limestone", { name = "Chegada" })
	for index = -2, 2 do
		add(
			"Treino",
			Vector3.new(6, 1, 6),
			CFrame.new(TERRACE + Vector3.new(index * 7.5, floor + 0.6, math.abs(index) * -2)),
			PALE,
			"Slate",
			{ class = "SpawnLocation", name = "Chegada" }
		)
	end
	table.insert(taken, { TERRACE, 33 })

	---------------------------------------------------------------- vegetação

	local function isFree(spot, margin)
		for _, circle in taken do
			if flat(spot - circle[1]).Magnitude < circle[2] + margin then
				return false
			end
		end
		local radius = flat(spot).Magnitude
		local inCanyon = spot.X < -115 and math.abs(spot.Z) < 34
		local inView = math.abs(spot.X) < 34 and spot.Z > 90 -- da chegada até a cratera
		return radius > 116 and radius < 262 and not inCanyon and not inView
	end

	-- Tenta "count" lugares dentro do setor; devolve só os livres.
	local function scatter(count, from, to, margin, place)
		for _ = 1, count do
			local spot = polar(math.rad(random(from, to)), math.sqrt(random(118 ^ 2, 260 ^ 2)))
			if isFree(spot, margin) then
				place(Vector3.new(spot.X, groundAt(spot.X, spot.Z), spot.Z))
			end
		end
	end

	local function tree(spot)
		local scale = random(0.85, 1.35)
		local frame = CFrame.new(spot)
			* CFrame.Angles(0, math.atan2(spot.X, spot.Z), 0)
			* CFrame.Angles(random(0.08, 0.2), 0, 0)
		add(
			"Arvores",
			Vector3.new(1.7, 15, 1.7) * scale,
			frame * CFrame.new(0, 6 * scale, 0),
			TRUNK,
			"Wood",
			{ name = "Tronco", shadow = true }
		)
		for layer, size in { Vector3.new(11, 4.5, 11), Vector3.new(8.5, 4, 8.5), Vector3.new(5, 3.5, 5) } do
			add(
				"Arvores",
				size * scale,
				frame
					* CFrame.new(random(-0.8, 0.8), (9.5 + layer * 3.3) * scale, random(-0.8, 0.8))
					* CFrame.Angles(random(-0.14, 0.14), random(0, math.pi), random(-0.14, 0.14)),
				shade(LEAVES[layer], random(0.92, 1.1)),
				"LeafyGrass",
				{ name = "Copa", ghost = true, shadow = layer == 1 }
			)
		end
		table.insert(taken, { spot, 5 })
	end
	scatter(74, 50, 122, 7, tree) -- a mata, a leste
	scatter(46, 122, 410, 8, tree)

	scatter(60, 0, 360, 4, function(spot)
		local size = Vector3.new(random(3, 7), random(2.5, 5), random(3, 6))
		add(
			"Rochas",
			size,
			CFrame.new(spot) * CFrame.Angles(random(-0.3, 0.3), random(0, math.pi), random(-0.3, 0.3)),
			shade(pick(STRATA), random(0.9, 1.05)),
			"Rock",
			{ name = "Pedra", shadow = true }
		)
		table.insert(taken, { spot, 4 })
	end)

	scatter(150, 0, 360, 1, function(spot)
		for blade = 1, 2 do
			add(
				"Detalhes",
				Vector3.new(0.5, random(2, 3.4), random(1.4, 2.2)),
				CFrame.new(spot + Vector3.new(random(-1, 1), 0.9, random(-1, 1)))
					* CFrame.Angles(0, random(0, math.pi) + blade, 0)
					* CFrame.Angles(0.2, 0, 0),
				shade(LEAVES[blade], random(1, 1.25)),
				"Grass",
				{ class = "WedgePart", name = "Capim", ghost = true, detail = true }
			)
		end
	end)

	---------------------------------------------------------------- pedras da encosta e do lago

	-- Ficam no fim para não mudar o sorteio do resto do mapa.
	local function boulder(spot, size)
		add(
			"Rochas",
			size,
			CFrame.new(spot) * CFrame.Angles(random(-0.35, 0.35), random(0, math.pi * 2), random(-0.35, 0.35)),
			shade(STRATA[if random(0, 1) < 0.5 then 1 else 2], random(0.9, 1.05)),
			"Rock",
			{ name = "Pedra", shadow = true }
		)
	end

	-- Escondem a linha reta entre a grama e a montanha.
	for index = 1, 44 do
		local angle = (index + random(-0.35, 0.35)) / 44 * math.pi * 2
		local radius = random(277, 289)
		local size = Vector3.new(random(7, 16), random(5, 11), random(6, 12))
		local spot = polar(angle, radius)
		-- O terreno é um polígono: no meio de cada lado ele acaba em 283,6.
		local inside = polar(angle, math.min(radius, 283))
		if flat(spot - TERRACE).Magnitude > 26 + flat(size).Magnitude / 2 then
			boulder(spot + Vector3.new(0, groundAt(inside.X, inside.Z), 0), size)
		end
	end

	-- Quebram a margem reta do lago.
	for index = 1, 10 do
		local spot = POND + polar((index + random(-0.3, 0.3)) / 10 * math.pi * 2, random(22, 31))
		local size = Vector3.new(random(3, 6), random(3, 6), random(3, 6))
		boulder(Vector3.new(spot.X, groundAt(spot.X, spot.Z), spot.Z), size)
	end

	return parts
end
