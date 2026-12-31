--!nocheck
return function(shared, load, t, _, require_config)
	local Hitbox = load(shared.Combat.Hitbox)
	local History = load(shared.Combat.PositionHistory)
	local Budget = load(shared.Combat.MovementBudget)
	local Builder = load(shared.Combat.AttackBuilder)
	local Kits = load(shared.Characters.Kits)
	local Roster = load(shared.Characters.Roster)
	local Identity = load(shared.Characters.Identity)

	print("Hitbox")
	local size = Vector3.new(5, 5, 6)
	local function hits(root, target)
		return Hitbox.capsuleOverlaps(Hitbox.boxCFrame(root, Vector3.new(0, 0, -3)), size, target)
	end

	t.test("acerta à frente, erra atrás e ao lado", function()
		local root = CFrame.new(10, 3, 10)
		t.truthy(hits(root, Vector3.new(10, 3, 6)))
		t.truthy(not hits(root, Vector3.new(10, 3, 14)))
		t.truthy(not hits(root, Vector3.new(16, 3, 7)))
	end)

	t.test("gira junto com o atacante", function()
		local root = CFrame.new(0, 3, 0) * CFrame.Angles(0, math.rad(90), 0) -- olha para -X
		t.truthy(hits(root, Vector3.new(-5, 3, 0)))
		t.truthy(not hits(root, Vector3.new(0, 3, -5)))
	end)

	t.test("limites exatos do alcance", function()
		local root = CFrame.new(0, 3, 0)
		local edge = 6 + Hitbox.BODY_RADIUS
		t.truthy(hits(root, Vector3.new(0, 3, -(edge - 0.01))))
		t.truthy(not hits(root, Vector3.new(0, 3, -(edge + 0.01))))
	end)

	t.test("canto da caixa usa distância real, não a caixa inflada", function()
		local root = CFrame.new(0, 3, 0)
		local r = Hitbox.BODY_RADIUS
		t.truthy(not hits(root, Vector3.new(2.5 + r * 0.9, 3, -(6 + r * 0.9))))
		t.truthy(hits(root, Vector3.new(2.5 + r * 0.6, 3, -(6 + r * 0.6))))
	end)

	t.test("corpo inclinado não inclina o golpe", function()
		local tilted = CFrame.new(0, 3, 0) * CFrame.Angles(math.rad(-60), 0, 0)
		t.truthy(hits(tilted, Vector3.new(0, 3, -5)))
	end)

	t.test("frente e costas", function()
		local victim = CFrame.new(0, 3, 0) -- olha para -Z
		t.truthy(Hitbox.isFacing(victim, Vector3.new(0, 3, -5), 0))
		t.truthy(not Hitbox.isFacing(victim, Vector3.new(0, 3, 5), 0))
	end)

	print("PositionHistory")
	t.test("interpola e respeita as pontas mesmo após dar a volta", function()
		local h = History.new()
		t.equal(History.at(h, 1), nil)
		for i = 1, 100 do
			History.push(h, i * 0.1, CFrame.new(i, 0, 0))
		end
		t.near(History.at(h, 9.55).X, 95.5, 1e-3)
		t.equal(History.at(h, 999).X, 100)
		t.equal(History.at(h, 0).X, 69) -- mais antigo ainda guardado (32 amostras)
	end)

	print("MovementBudget")
	-- Os limites de verdade: testar com uma cópia deixaria os dois divergirem.
	local limits = require_config().Movement
	local DT = limits.SampleInterval
	local function simulate(maxSpeed, speed, seconds, airborne)
		local b = Budget.new()
		for index = 1, math.floor(seconds / DT) do
			local moved = speed * DT
			if Budget.isGross(b, limits, DT, maxSpeed, moved, 0) or Budget.sample(b, limits, DT, maxSpeed, moved, 0, not airborne) then
				return index * DT
			end
		end
		return nil
	end

	t.test("correr, pular e cair nunca dispara", function()
		t.equal(simulate(20, 20, 100), nil)
		local b = Budget.new()
		for _ = 1, 100 do -- pulos seguidos: sobe a 50 studs/s, gravidade do Roblox
			local height, velocity = 0, 50
			repeat
				local before = height
				for _ = 1, 12 do
					velocity -= 196.2 / 60
					height = math.max(0, height + velocity / 60)
				end
				local grounded = height == 0
				t.truthy(not Budget.sample(b, limits, DT, 20, 4, height - before, grounded), "pulo legítimo")
			until height == 0
		end
		for _ = 1, 20 do -- queda longa
			t.truthy(not Budget.sample(b, limits, DT, 20, 4, -20, false), "queda")
		end
	end)
	t.test("velocidade 1,5x acima do permitido é pega em poucos segundos", function()
		t.truthy((simulate(20, 30, 20) or 99) <= 3, "correndo")
		t.truthy((simulate(7, 20, 20) or 99) <= 3, "correndo enquanto defende")
	end)
	t.test("salto grande é desfeito na hora, mesmo sendo o primeiro", function()
		local b = Budget.new()
		t.truthy(Budget.isGross(b, limits, 1 / 60, 20, 300, 0))
		t.truthy(Budget.isGross(b, limits, 1 / 60, 20, 0, 40), "para cima")
		t.truthy(not Budget.isGross(b, limits, 1 / 60, 20, 8, 0), "soluço de rede de 0,4 s correndo")
	end)
	t.test("voar devagar ou flutuar é pego", function()
		t.truthy((simulate(20, 0, 20, true) or 99) <= 2, "parado no ar")
		local b, caught = Budget.new(), nil
		for index = 1, 50 do
			if Budget.sample(b, limits, DT, 20, 0, 4, false) then -- sobe a 20 studs/s
				caught = index * DT
				break
			end
		end
		t.truthy((caught or 99) <= 2, `subida lenta: {caught}`)
	end)
	t.test("pico isolado de lag é perdoado", function()
		local b = Budget.new()
		for index = 1, 200 do
			local spike = index % 20 == 0
			t.truthy(not Budget.sample(b, limits, DT, 20, if spike then 14 else 4, 0, true))
		end
	end)
	t.test("dash aprovado cabe no orçamento; crédito não fica guardado para sempre", function()
		local b = Budget.new()
		Budget.grant(b, 21, 0)
		t.truthy(not Budget.isGross(b, limits, DT, 0, 17, 0))
		t.truthy(not Budget.sample(b, limits, DT, 0, 17, 0, true))
		t.equal(b.violations, 0)
		Budget.reset(b)
		Budget.grant(b, 200, 0)
		for _ = 1, 25 do
			Budget.sample(b, limits, DT, 20, 0, 0, true)
		end
		t.truthy(b.bank < 20, `sobrou {b.bank}`)
	end)
	t.test("NaN é tratado como trapaça", function()
		t.truthy(Budget.sample(Budget.new(), limits, DT, 20, 0 / 0, 0, true))
		t.truthy(Budget.isGross(Budget.new(), limits, DT, 20, 0, 0 / 0))
	end)

	print("Dados")
	t.test("elenco: 3 personagens, 4 + 4 habilidades, nomes únicos", function()
		t.equal(#Roster, 3)
		local seen = {}
		for _, entry in Roster do
			t.equal(#entry.normal, 4, entry.id)
			t.equal(#entry.ultimate, 4, entry.id)
			t.truthy(Identity[entry.id], `identidade de {entry.id}`)
			for _, list in { entry.normal, entry.ultimate } do
				for _, name in list do
					t.truthy(not seen[name], `nome repetido: {name}`)
					seen[name] = true
				end
			end
		end
	end)
	t.test("kits: índice de rede é reversível", function()
		for _, kit in Kits.all() do
			for _, attack in kit.basics.chain do
				t.equal(Kits.attackFromNumber(Kits.attackNumber(attack)), attack)
			end
		end
	end)
	t.test("golpe com dados inválidos é recusado ao carregar", function()
		local ok = pcall(Builder.attack, {
			id = "x", duration = 0.2, cooldown = 0, cancels = {}, cues = {}, motion = {},
			hits = { Builder.hit({ at = 0.3, size = size, offset = size, damage = 1, stun = 1 }) },
		})
		t.equal(ok, false)
	end)
end
