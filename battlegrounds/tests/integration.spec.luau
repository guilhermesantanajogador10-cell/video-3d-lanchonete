--!nocheck
-- Servidor e cliente reais do projeto, ligados pelo simulador de tests/engine.
return function(_, _, t, Engine)
	local function boot(options)
		local engine = Engine.new(options)
		engine.spawn = Vector3.new(-14, 3, -19.5) -- colado no boneco parado, de frente para ele
		engine.start()
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local service = engine.server.require(engine.serverTree.Systems.CombatService)
		local function named(text)
			for _, record in registry.all() do
				if record.model.Name:find(text, 1, true) then
					return record
				end
			end
		end
		return {
			engine = engine,
			registry = registry,
			service = service,
			me = function() return registry.fromPlayer(engine.player) end,
			dummy = named,
			state = function(record) return service.fighter(record).state end,
			clientState = function()
				local controller = engine.client.require(engine.clientTree.Controllers.CombatController)
				return controller.fighter().state
			end,
		}
	end

	print("Integração servidor + cliente (simulador)")

	t.test("inicia, cria personagem e três bonecos, sem regeneração nem autoload", function()
		local s = boot()
		t.truthy(s.me(), "jogador registrado")
		t.truthy(s.dummy("Parado") and s.dummy("Bloqueando") and s.dummy("Atacando"))
		t.equal(s.me().humanoid.WalkSpeed, 20)
	end)

	for _, latency in { 0, 0.05, 0.12 } do
		t.test(`segurar M1 acerta a sequência inteira ({latency * 2000} ms de ping)`, function()
			local s = boot({ latency = latency })
			local target = s.dummy("Parado")
			s.engine.press("Basic", true)
			s.engine.run(1.6)
			s.engine.press("Basic", false)
			t.equal(s.state(target), "Ragdolled")
			t.near(target.humanoid.Health, 100 - 3.5 - 3.5 - 4 - 5, 0.01, "vida")
			t.truthy(target.isRagdolled)
			t.equal(target.model:GetAttribute("State"), "Ragdolled")
			t.truthy(s.me().model:GetAttribute("Meter") > 15)
		end)
	end

	t.test("a derrubada empurra para longe e o corpo levanta no lugar", function()
		local s = boot()
		local target = s.dummy("Parado")
		local before = target.root.Position
		s.engine.press("Basic", true)
		s.engine.run(1.6)
		s.engine.press("Basic", false)
		s.engine.run(2.2)
		t.truthy((target.root.Position - before).Magnitude > 8, "foi arremessado")
		t.equal(s.state(target), "Free")
		t.equal(target.humanoid.PlatformStand, false)
		t.near(target.root.CFrame.UpVector.Y, 1, 1e-3, "em pé")
	end)

	t.test("pulo segurado no 4º golpe lança o alvo para cima", function()
		local s = boot()
		local target = s.dummy("Parado")
		s.engine.keys.Space = true
		s.engine.press("Basic", true)
		local top = 0
		s.engine.run(1.7, function()
			top = math.max(top, target.root.Position.Y)
		end)
		t.truthy(top > 8, `altura máxima {top}`)
	end)

	t.test("soltar, pular e bater no ar dá downslam", function()
		local s = boot()
		local target = s.dummy("Parado")
		local humanoid = s.me().humanoid
		local presses = 0
		s.engine.press("Basic", true)
		s.engine.run(0.85, function()
			if s.service.fighter(s.me()).chainStep == 3 and presses == 0 then
				presses = 1
				s.engine.press("Basic", false)
			end
		end)
		s.engine.run(0.6, function()
			humanoid.Jump = humanoid.JumpPower > 0
			if s.me().root.Position.Y > 4.5 and presses == 1 then
				presses = 2
				s.engine.press("Basic", true)
				s.engine.press("Basic", false)
			end
		end)
		humanoid.Jump = false
		t.equal(presses, 2, "conseguiu pular dentro da janela")
		t.equal(s.state(target), "Ragdolled")
		t.near(target.humanoid.Health, 100 - 3.5 - 3.5 - 4 - 6, 0.01)
	end)

	t.test("boneco em guarda não perde vida de frente", function()
		local s = boot()
		local target = s.dummy("Bloqueando")
		s.me().root.CFrame = CFrame.new(0, 3, -19.5)
		s.engine.press("Basic", true)
		s.engine.run(1.2)
		t.equal(target.humanoid.Health, 100)
	end)

	t.test("parede impede o acerto", function()
		local s = boot()
		local target = s.dummy("Parado")
		target.root.CFrame = CFrame.new(-14, 3, -22)
		s.me().root.CFrame = CFrame.new(-18, 3, -22) * CFrame.Angles(0, math.rad(-90), 0)
		s.engine.wall = -16
		s.engine.press("Basic", true)
		s.engine.run(0.5)
		t.equal(target.humanoid.Health, 100)
		s.engine.wall = nil
		s.engine.run(0.5)
		t.truthy(target.humanoid.Health < 100, "sem parede acerta")
	end)

	t.test("dash desloca, respeita recarga e não é tratado como trapaça", function()
		local s = boot()
		local root = s.me().root
		root.CFrame = CFrame.new(60, 3, 60)
		s.engine.run(1)
		local start = root.Position
		s.engine.press("Dash", true)
		s.engine.run(0.5)
		local first = (root.Position - start).Magnitude
		t.truthy(first > 12 and first < 22, `dash percorreu {first}`)
		s.engine.press("Dash", true)
		s.engine.run(0.5)
		t.near((root.Position - start).Magnitude, first, 0.5, "segundo dash recusado")
	end)

	t.test("apanhar: servidor assume a física, trava o jogador e devolve o controle", function()
		local s = boot({ latency = 0.05 })
		local me = s.me()
		local attacker = s.dummy("Atacando")
		me.root.CFrame = attacker.root.CFrame * CFrame.new(0, 0, -5)
		local sawCustody, sawStun = false, false
		s.engine.run(1.5, function()
			sawCustody = sawCustody or me.inCustody
			sawStun = sawStun or s.clientState() == "Stunned"
		end)
		t.truthy(me.humanoid.Health < 100, "tomou dano")
		t.truthy(sawCustody and sawStun)
		attacker.root.CFrame = CFrame.new(150, 3, 150)
		s.engine.run(3.5)
		t.equal(me.inCustody, false)
		t.equal(s.state(me), "Free")
		t.equal(s.clientState(), "Free")
		t.equal(me.humanoid.WalkSpeed, 20)
	end)

	t.test("morrer renasce com registro novo e sem vazar o antigo", function()
		local s = boot()
		local old = s.me()
		old.humanoid.Health = 0 -- botão de reset
		s.engine.run(1)
		t.equal(s.state(old), "Dead")
		s.engine.run(3)
		local new = s.me()
		t.truthy(new and new ~= old, "novo registro")
		t.equal(s.registry.get(old.id), nil)
		t.equal(new.humanoid.Health, 100)
		t.equal(s.clientState(), "Free")
		s.engine.press("Basic", true)
		s.engine.run(1)
		t.truthy(s.dummy("Parado").humanoid.Health < 100, "luta depois de renascer")
	end)

	t.test("boneco derrotado volta", function()
		local s = boot()
		local old = s.dummy("Parado")
		old.humanoid.Health = 0
		s.engine.run(4)
		local new = s.dummy("Parado")
		t.truthy(new and new ~= old)
		t.equal(s.state(new), "Free")
	end)

	t.test("teleporte do cliente é desfeito; morte no vazio é tratada", function()
		local s = boot()
		local me = s.me()
		s.engine.run(1)
		local home = me.root.Position
		s.engine.run(1.2, function()
			me.root.CFrame += Vector3.new(2, 0, 0) -- 120 studs/s
		end)
		s.engine.run(0.1)
		t.truthy((me.root.Position - home).Magnitude < 90, "foi puxado de volta")
		me.root.CFrame = CFrame.new(0, -70, 0)
		s.engine.run(0.1)
		t.equal(s.state(me), "Dead")
	end)

	t.test("remote hostil: lixo e enxurrada não derrubam nem dão vantagem", function()
		local s = boot()
		local remote = s.engine.workspace -- só para ter uma instância qualquer
		local folder = nil
		local net = s.engine.client.require(s.engine.client.shared.Network.Net)
		local intent = net.get("Intent")
		for _, payload in {
			{}, { nil, nil }, { 0 / 0 }, { math.huge, math.huge }, { "Basic", true }, { 1, "sim" }, { 1 },
			{ 2, 0 }, { 2, 1.5 }, { 2, 0 / 0 }, { 2, 5 }, { 3, -1 }, { 3, {} }, { 4, 1 }, { {}, {} }, { remote, folder },
		} do
			intent:FireServer(table.unpack(payload, 1, 2))
		end
		s.engine.run(0.2)
		t.equal(s.state(s.me()), "Free")
		local target = s.dummy("Parado")
		s.engine.run(1, function()
			for _ = 1, 50 do
				intent:FireServer(1, false)
			end
		end)
		t.truthy(target.humanoid.Health >= 100 - 3.5 - 3.5 - 4 - 5 - 0.01, "não bate mais rápido que o normal")
	end)

	t.test("comandos de teste só funcionam no Studio", function()
		for _, studio in { true, false } do
			local s = boot({ studio = studio })
			local net = s.engine.client.require(s.engine.client.shared.Network.Net)
			net.get("Dev"):FireServer("FillMeter")
			s.engine.run(0.1)
			t.equal(s.me().model:GetAttribute("Meter"), if studio then 100 else 0)
		end
	end)

	t.test("tráfego: lutar 10 s fica bem abaixo do orçamento", function()
		local s = boot({ latency = 0.05 })
		s.engine.traffic.toServer, s.engine.traffic.toClient = 0, 0
		s.engine.press("Basic", true)
		s.engine.run(10)
		local up, down = s.engine.traffic.toServer / 10, s.engine.traffic.toClient / 10
		print(string.format("        %.1f msg/s enviadas, %.1f msg/s recebidas", up, down))
		t.truthy(up < 6 and down < 25)
	end)
end
