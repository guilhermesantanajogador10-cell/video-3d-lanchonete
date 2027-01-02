--!nocheck
-- Servidor e cliente reais do projeto, ligados pelo simulador de tests/engine.
return function(_, _, t, Engine)
	local function boot(options)
		local engine = Engine.new(options)
		engine.spawn = Vector3.new(-14, 3, -19.5) -- colado no boneco parado, de frente para ele
		engine.start()
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local service = engine.server.require(engine.serverTree.Systems.CombatService)
		local guard = engine.server.require(engine.serverTree.Systems.MovementGuard)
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
			-- Muda o jogador de lugar como o servidor faria (não é um teleporte do cliente).
			place = function(frame)
				local me = registry.fromPlayer(engine.player)
				me.root.CFrame = frame
				guard.rebase(me)
			end,
			clientFighter = function()
				return engine.client.require(engine.clientTree.Controllers.CombatController).fighter()
			end,
			clientState = function()
				local controller = engine.client.require(engine.clientTree.Controllers.CombatController)
				return controller.fighter().state
			end,
		}
	end

	print("Integração servidor + cliente (simulador)")

	t.test("inicia, cria personagem e quatro bonecos, sem regeneração nem autoload", function()
		local s = boot()
		t.truthy(s.me(), "jogador registrado")
		t.truthy(s.dummy("Parado") and s.dummy("Bloqueando") and s.dummy("Atacando") and s.dummy("Voando"))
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
		s.place(CFrame.new(0, 3, -19.5))
		s.engine.press("Basic", true)
		s.engine.run(1.2)
		t.equal(target.humanoid.Health, 100)
	end)

	t.test("a mesma guarda não protege as costas", function()
		local s = boot()
		local target = s.dummy("Bloqueando")
		s.place(target.root.CFrame * CFrame.new(0, 0, 4.5)) -- atrás dele, olhando para as costas
		s.engine.press("Basic", true)
		s.engine.run(0.4)
		t.truthy(target.humanoid.Health < 100)
	end)

	t.test("compensação de latência: vale onde o atacante via o alvo", function()
		-- O alvo sai do alcance 0,1 s antes da janela do golpe.
		for latency, shouldHit in { [0] = false, [0.12] = true } do
			local s = boot({ latency = latency })
			local target = s.dummy("Parado")
			s.engine.press("Basic", true)
			s.engine.press("Basic", false)
			s.engine.run(0.6, function()
				local action = s.service.fighter(s.me()).action
				if action and s.engine.now - action.startedAt > 0.03 + latency / 4 then
					target.root.CFrame = CFrame.new(-14, 3, -44)
				end
			end)
			t.equal(target.humanoid.Health < 100, shouldHit, `latência {latency}`)
		end
	end)

	t.test("o início do golpe é adiantado pelo atraso da rede, com teto", function()
		for _, case in { { 0.05, 0.05 }, { 0.2, 0.08 } } do
			local s = boot({ latency = case[1] })
			s.engine.press("Basic", true)
			s.engine.press("Basic", false)
			local seen
			s.engine.run(0.5, function()
				local action = s.service.fighter(s.me()).action
				seen = seen or (action and s.engine.now - action.startedAt)
			end)
			t.near(seen, case[2], 0.035, `latência {case[1]}`)
		end
	end)

	t.test("recusa do servidor corrige o cliente", function()
		local s = boot()
		local ready = s.engine.now + 50
		s.service.fighter(s.me()).cooldowns.DashFront = ready
		s.engine.press("Dash", true)
		s.engine.run(0.1)
		t.equal(s.clientFighter().cooldowns.DashFront, ready)
		t.equal(s.clientState(), "Free")
	end)

	t.test("acerto confirmado libera o cancelamento no cliente", function()
		local s = boot()
		s.engine.press("Basic", true)
		s.engine.press("Basic", false)
		s.engine.run(0.26)
		s.engine.press("Dash", true)
		t.equal(s.clientState(), "Dashing")
	end)

	t.test("dash aprovado só pelo servidor aparece no cliente", function()
		local s = boot({ latency = 0.05 })
		s.service.request(s.me(), { kind = "Dash", direction = "Left" })
		s.engine.run(0.1)
		t.equal(s.clientState(), "Dashing")
		t.truthy(s.clientFighter().cooldowns.DashSide)
	end)

	t.test("enxurrada de pedidos não vira enxurrada de respostas", function()
		local s = boot()
		s.service.fighter(s.me()).cooldowns.DashFront = s.engine.now + 50
		local intent = s.engine.client.require(s.engine.client.shared.Network.Net).get("Intent")
		s.engine.traffic.toClient = 0
		for _ = 1, 500 do
			intent:FireServer(3, 1)
		end
		s.engine.run(0.1)
		t.truthy(s.engine.traffic.toClient < 60, `{s.engine.traffic.toClient} respostas`)
	end)

	t.test("parede impede o acerto", function()
		local s = boot()
		local target = s.dummy("Parado")
		target.root.CFrame = CFrame.new(-14, 3, -22)
		s.place(CFrame.new(-18, 3, -22) * CFrame.Angles(0, math.rad(-90), 0))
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
		s.place(CFrame.new(60, 3, 60))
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
		s.place(attacker.root.CFrame * CFrame.new(0, 0, -5))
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

	-- O boneco que ataca, com o jogador fora ou dentro da área dele.
	local function chase()
		local s = boot()
		local home = s.dummy("Atacando").root.Position
		function s.stand(offset)
			s.place(CFrame.new(home.X, 3, home.Z + offset))
		end
		function s.away()
			return (s.dummy("Atacando").root.Position - home).Magnitude
		end
		-- Roda com o boneco preso longe de casa, como atrás de uma mureta.
		function s.stuck(seconds)
			local record = s.dummy("Atacando")
			s.engine.run(seconds, function()
				if s.dummy("Atacando") == record then
					record.root.CFrame = CFrame.new(home.X, 3, home.Z + 25)
				end
			end)
			return record
		end
		function s.count()
			local models, records = 0, 0
			for _, model in s.engine.workspace:GetChildren() do
				models += if model.Name == "Boneco (Atacando)" then 1 else 0
			end
			for _ in s.registry.all() do
				records += 1
			end
			return models, records
		end
		return s
	end

	t.test("o boneco que ataca persegue só perto da casa dele, e volta", function()
		local s = chase()
		local record = s.dummy("Atacando")
		s.stand(44)
		s.engine.run(1)
		t.truthy(s.away() > 12, `não perseguiu: {s.away()}`)
		s.stand(50) -- ainda perto do boneco, mas longe da casa
		s.engine.run(0.3)
		local farthest = s.away()
		s.engine.run(4, function()
			t.truthy(s.away() <= farthest + 0.5, `foi atrás até {s.away()}`)
		end)
		t.truthy(s.away() < 6, `parou a {s.away()} de casa`)
		s.engine.run(7)
		t.equal(s.dummy("Atacando"), record, "em casa ninguém o recria")
	end)

	t.test("boneco preso no caminho de volta é recriado em casa, sem sobrar o antigo", function()
		local s = chase()
		s.stand(150)
		local models, records = s.count()
		local old = s.stuck(5.8)
		t.equal(s.dummy("Atacando"), old, "ainda no prazo")
		s.stuck(0.6)
		t.truthy(s.dummy("Atacando") ~= old, "recriado")
		t.truthy(s.away() < 1.5, "em casa")
		t.equal(s.registry.get(old.id), nil)
		s.engine.run(4) -- mais que o prazo de quem morre para voltar
		local modelsAfter, recordsAfter = s.count()
		t.equal(modelsAfter, models, "bonecos")
		t.equal(recordsAfter, records, "registros")
	end)

	t.test("voltar a perseguir recomeça o prazo da volta", function()
		local s = chase()
		s.stand(150)
		local record = s.stuck(4)
		s.stand(40)
		s.stuck(0.3)
		s.stand(150)
		s.stuck(4)
		t.equal(s.dummy("Atacando"), record)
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
		s.place(CFrame.new(0, -70, 0))
		s.engine.run(0.1)
		t.equal(s.state(me), "Dead")
	end)

	t.test("saltar até a vítima, bater e voltar não rende acerto", function()
		local s = boot()
		local me, target = s.me(), s.dummy("Parado")
		s.place(CFrame.new(200, 3, 200))
		s.engine.run(0.5)
		local home = me.root.CFrame
		s.engine.press("Basic", true)
		s.engine.press("Basic", false)
		s.engine.run(0.5, function()
			local attack = s.service.fighter(me).action
			local age = attack and s.engine.now - attack.startedAt or 0
			me.root.CFrame = if age > 0.10 and age < 0.22 then target.root.CFrame * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0) else home
		end)
		t.equal(target.humanoid.Health, 100)
	end)

	t.test("andar em velocidade normal enquanto defende é cobrado", function()
		local s = boot()
		local me = s.me()
		s.place(CFrame.new(60, 3, 60))
		s.engine.run(0.5)
		s.engine.press("Block", true)
		s.engine.run(0.5)
		local start = me.root.Position
		local furthest = 0
		s.engine.run(4, function()
			me.root.CFrame += Vector3.new(20 / 60, 0, 0)
			furthest = math.max(furthest, (me.root.Position - start).Magnitude)
		end)
		t.truthy(furthest < 40, `andou {furthest} de 80 studs`)
	end)

	for _, latency in { 0, 0.12 } do
		t.test(`jogar normalmente nunca é puxado de volta ({latency * 2000} ms de ping)`, function()
			local s = boot({ latency = latency })
			local me = s.me()
			s.place(CFrame.new(60, 3, 60))
			s.engine.run(0.5)
			local last, frame = me.root.Position, 0
			s.engine.run(25, function()
				frame += 1
				local angle = frame / 90
				me.humanoid.MoveDirection = Vector3.new(math.cos(angle), 0, math.sin(angle))
				me.humanoid.Jump = frame % 100 < 10
				if frame % 70 == 0 then
					s.engine.press("Dash", true)
				elseif frame % 130 == 0 then
					s.engine.press("Basic", true)
				elseif frame % 130 == 80 then
					s.engine.press("Basic", false)
				elseif frame % 300 == 200 then
					s.engine.press("Block", true)
				elseif frame % 300 == 230 then
					s.engine.press("Block", false)
				end
				t.truthy((me.root.Position - last).Magnitude < 2.5, `salto no quadro {frame}`)
				last = me.root.Position
			end)
		end)
	end

	t.test("golpe divergente: o cliente adota o que o servidor começou", function()
		local s = boot({ latency = 0.05 })
		-- O cliente jura que está no ar; o servidor vê que não.
		s.engine.client.require(s.engine.client.shared.Movement.Ground).isAirborne = function() return true end
		s.engine.press("Basic", true)
		local serverId, clientId
		s.engine.run(1.45, function()
			local server, client = s.service.fighter(s.me()).action, s.clientFighter().action
			if server and server.attack.id:find("M1_4") then
				serverId, clientId = server.attack.id, client and client.attack.id
			end
		end)
		t.truthy(serverId, "o servidor chegou ao 4º golpe")
		t.equal(clientId, serverId)
	end)

	t.test("quem só bate também sabe quanto tem de barra", function()
		local s = boot()
		s.engine.press("Basic", true)
		s.engine.run(1.3)
		local meter = s.service.fighter(s.me()).meter
		t.truthy(meter > 10)
		t.near(s.clientFighter().meter, meter, 0.1)
	end)

	t.test("bater mantém o botão de pulo vivo, e escrita atrasada não vence a previsão", function()
		local s = boot()
		local humanoid = s.me().humanoid
		s.engine.press("Basic", true)
		s.engine.run(0.1)
		t.truthy(humanoid.JumpPower > 0 and humanoid.JumpPower < 0.1, "pulo travado sem ser zero")
		humanoid.WalkSpeed = 20 -- chegou tarde do servidor
		t.near(humanoid.WalkSpeed, 7, 1e-6)
	end)

	t.test("sair sem CharacterRemoving não deixa registro para trás", function()
		local s = boot()
		local id = s.me().id
		s.engine.players.PlayerRemoving:Fire(s.engine.player)
		t.equal(s.registry.get(id), nil)
		s.engine.run(0.5)
	end)

	t.test("falha ao criar o personagem é tentada de novo", function()
		local s = boot({ failSpawns = 2 })
		t.equal(s.me(), nil)
		s.engine.run(4)
		t.truthy(s.me(), "nasceu na terceira tentativa")
		t.equal(#s.engine.warnings, 2)
	end)

	t.test("apagar o próprio corpo conta como morte", function()
		local s = boot()
		local me = s.me()
		me.root:Destroy()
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
