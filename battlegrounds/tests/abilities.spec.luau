--!nocheck
-- Habilidades reais do Guerreiro Instintivo: dados, combos no núcleo e o caminho
-- completo cliente -> servidor -> cliente no simulador.
return function(shared, load, t, Engine)
	local Core = load(shared.Combat.CombatCore)
	local Kits = load(shared.Characters.Kits)
	local Roster = load(shared.Characters.Roster)
	local Clips = load(shared.Animation.Clips)
	local Config = load(shared.Config.Combat)
	local kit = Kits.get("InstinctiveWarrior")

	local BASIC = { kind = "Basic", jumpHeld = false, airborne = false }
	local STEP = 1 / 60

	local function ability(slot)
		return { kind = "Ability", slot = slot }
	end

	local function everyAttack()
		local list = {}
		for _, set in { kit.abilities, kit.ultimate } do
			for _, attack in set do
				table.insert(list, attack)
				if attack.counter then
					table.insert(list, attack.counter.answer)
				end
			end
		end
		return list
	end

	print("Habilidades: dados")

	t.test("nomes, ordem e quantidade são os do briefing", function()
		for _, entry in Roster do
			local built
			for _, candidate in Kits.all() do
				if candidate.id == entry.id then
					built = candidate
				end
			end
			if built then
				for list, names in { [built.abilities] = entry.normal, [built.ultimate] = entry.ultimate } do
					t.equal(#list, 4, entry.id)
					for slot, name in names do
						t.equal(list[slot].id, `{entry.id}.{(name:gsub(" ", ""))}`)
					end
				end
			end
		end
	end)

	t.test("cada habilidade tem animação própria, do mesmo tamanho e no tempo do acerto", function()
		local used = {}
		for _, attack in everyAttack() do
			local clip = Clips.clips[attack.clip]
			t.truthy(clip, `falta o clipe {attack.clip}`)
			t.truthy(not used[attack.clip], `{attack.clip} repetido`)
			used[attack.clip] = true
			t.near(clip.length, attack.duration, 1e-6, attack.clip)
			for _, hit in { attack.hits[1], attack.hits[#attack.hits] } do
				local best = math.huge
				for _, key in clip.keys do
					best = math.min(best, math.abs(key.time - hit.at))
				end
				t.truthy(best <= STEP, `{attack.clip}: {best * 1000} ms fora do impacto`)
			end
		end
	end)

	t.test("o índice de rede cobre todas, inclusive a resposta do contra-ataque", function()
		for _, attack in everyAttack() do
			t.equal(Kits.attackFromNumber(Kits.attackNumber(attack)), attack)
		end
	end)

	---------------------------------------------------------------------- núcleo
	local function arena()
		local self = { now = 100, events = {}, inRange = true }
		self.core = Core.new({
			findTargets = function(attacker)
				return if self.inRange then { { id = 3 - attacker, facingAttacker = true } } else {}
			end,
		}, function(event)
			table.insert(self.events, event)
		end)
		self.a = Core.add(self.core, 1, kit, self.now)
		self.b = Core.add(self.core, 2, kit, self.now)
		Core.tick(self.core, self.now)
		function self.run(seconds, each)
			local stop = self.now + seconds - 1e-6
			while self.now < stop do
				self.now += STEP
				if each then
					each()
				end
				Core.tick(self.core, self.now)
			end
		end
		function self.ask(id, intent)
			return Core.request(self.core, id, intent, self.now)
		end
		function self.find(kind, filter)
			local found = {}
			for _, event in self.events do
				if event.kind == kind and (not filter or filter(event)) then
					table.insert(found, event)
				end
			end
			return found
		end
		return self
	end

	-- Aperta a próxima entrada assim que a anterior começa. Devolve se a vítima
	-- chegou a ficar livre entre o primeiro acerto e a derrubada.
	local function perform(s, sequence, seconds)
		local escaped, struck = false, false
		s.run(seconds, function()
			local started = #s.find("Action", function(e)
				return e.id == 1
			end)
			if sequence[started + 1] then
				s.ask(1, sequence[started + 1])
			end
			struck = struck or s.b.state == "Stunned"
			if struck and s.b.state == "Free" and #s.find("State", function(e)
				return e.id == 2 and e.state == "Ragdolled"
			end) == 0 then
				escaped = true
			end
		end)
		return escaped
	end

	local function hitsBy(s, id)
		return #s.find("Hit", function(e)
			return e.attack.id == `InstinctiveWarrior.{id}` and e.result == "Hit"
		end)
	end

	print("Habilidades: combos")

	t.test("as quatro normais se ligam em um combo verdadeiro", function()
		local s = arena()
		local escaped = perform(s, { BASIC, BASIC, BASIC, ability(1), ability(2), ability(3), ability(4) }, 4.4)
		t.equal(hitsBy(s, "ImpactRush"), 5)
		t.equal(hitsBy(s, "RisingStrike"), 1)
		t.equal(hitsBy(s, "PhantomStep"), 1)
		t.equal(hitsBy(s, "BlueBurst"), 5)
		t.equal(escaped, false, "a vítima escapou no meio")
		t.truthy(s.b.health > 45, `um combo tirou {100 - s.b.health} de vida`)
	end)

	t.test("o uppercut também abre para Phantom Step e Blue Burst", function()
		local s = arena()
		local uppercut = { kind = "Basic", jumpHeld = true, airborne = false }
		local escaped = perform(s, { BASIC, BASIC, BASIC, uppercut, ability(3), ability(4) }, 4)
		t.equal(hitsBy(s, "BlueBurst"), 5)
		t.equal(escaped, false)
	end)

	t.test("Phantom Step devolve para os golpes básicos", function()
		local s = arena()
		local escaped = perform(s, { ability(3), BASIC, BASIC, BASIC }, 1.5)
		t.equal(hitsBy(s, "M1_3"), 1)
		t.equal(escaped, false)
	end)

	t.test("na Ultimate, Limitless Rush leva a Dragon Impact sem brecha", function()
		local s = arena()
		s.a.ultimateEnds = s.now + 30
		local escaped = perform(s, { BASIC, BASIC, BASIC, ability(3), ability(1) }, 4)
		t.equal(hitsBy(s, "LimitlessRush"), 9)
		t.equal(hitsBy(s, "DragonImpact"), 2)
		t.equal(escaped, false)
	end)

	t.test("Dragon Impact segura até o gancho mesmo pedido tarde, no fim de um combo longo", function()
		local s = arena()
		s.a.ultimateEnds = s.now + 30
		local rushed, asked, escaped, struck = nil, false, false, false
		s.run(4, function()
			local action = s.a.action
			local clip = action and action.attack.clip
			if clip == "LimitlessRush" then
				rushed = rushed or s.now
				if not asked and s.now - rushed >= 1.66 then
					asked = true
					s.ask(1, ability(1))
				end
			elseif not rushed then
				s.ask(1, if s.a.chainStep == 3 then ability(3) else BASIC)
			end
			struck = struck or s.b.state == "Stunned"
			escaped = escaped or (struck and hitsBy(s, "DragonImpact") < 2 and s.b.state == "Free")
		end)
		t.equal(hitsBy(s, "DragonImpact"), 2)
		t.equal(escaped, false)
	end)

	t.test("Supreme Wave segura a vítima até o estouro", function()
		local s = arena()
		s.a.ultimateEnds = s.now + 30
		t.equal(perform(s, { ability(4) }, 2.2), false)
		t.equal(hitsBy(s, "SupremeWave"), 9)
	end)

	t.test("errar deixa exposto: nenhuma habilidade cancela sem acertar", function()
		for _, set in { kit.abilities, kit.ultimate } do
			for slot = 1, 4 do
				for _, into in { { kind = "Dash", direction = "Back" }, BASIC, ability(slot % 4 + 1) } do
					local s = arena()
					s.inRange = false
					if set == kit.ultimate then
						s.a.ultimateEnds = s.now + 30
					end
					s.ask(1, ability(slot))
					s.run(set[slot].duration - 0.05, function()
						s.ask(1, into) -- pode ficar na fila, não pode sair
					end)
					local label = `{set[slot].id} -> {into.kind}`
					t.equal(#s.find("Dash"), 0, label)
					t.equal(#s.find("Action"), 1, label)
					t.equal(s.a.state, "Attacking", label)
				end
			end
		end
	end)

	t.test("habilidade na fila não vira outra quando a Ultimate acaba", function()
		local s = arena()
		s.inRange = false
		s.a.ultimateEnds = s.now + 1
		s.ask(1, ability(1)) -- Dragon Impact, 1,15 s
		s.run(0.96)
		t.equal(s.ask(1, ability(3)), "Buffered")
		s.run(0.4)
		t.equal(#s.find("Action"), 1)
	end)

	t.test("teletransporte vale para todos no mesmo instante, seja qual for a ordem", function()
		for blinker = 1, 2 do
			local now, moved = 100, false
			local core
			core = Core.new({
				findTargets = function(attacker)
					return if attacker ~= blinker and not moved then { { id = blinker, facingAttacker = false } } else {}
				end,
			}, function(event)
				moved = moved or event.kind == "Blink"
			end)
			for id = 1, 2 do
				Core.add(core, id, kit, now)
			end
			Core.tick(core, now)
			Core.request(core, blinker, ability(3), now)
			-- O soco (0,13 s) abre no mesmo tick do teletransporte (0,14 s).
			Core.request(core, 3 - blinker, BASIC, now + 0.01)
			for _ = 1, 4 do
				now += 0.03
				Core.tick(core, now)
			end
			now = 100.145
			Core.tick(core, now)
			t.equal(core.fighters[blinker].health, 100, `lutador {blinker}`)
		end
	end)

	t.test("propriedade: 300 lutas aleatórias com o kit real respeitam o limite", function()
		local limit = Config.Combo.MaxDuration + Config.KnockdownTime + Config.RecoverTime + 3 * STEP
		local worst = 0
		for seed = 1, 300 do
			local state = seed
			local function random(n)
				state = (state * 1103515245 + 12345) % 2147483648
				return (state // 65536) % n + 1
			end
			local s = arena()
			s.b.health = 1e6
			if seed % 2 == 0 then
				s.a.ultimateEnds = s.now + 30
			end
			local since
			s.run(14, function()
				local pick = random(6)
				s.ask(1, if pick <= 4 then ability(pick) else { kind = "Basic", jumpHeld = pick == 5, airborne = false })
				if s.b.state == "Free" then
					since = nil
				else
					since = since or s.now
					worst = math.max(worst, s.now - since)
				end
			end)
		end
		t.truthy(worst <= limit, `preso por {worst}s, limite {limit}s`)
		t.truthy(worst > 2, `combos curtos demais: {worst}s`)
		print(string.format("        pior caso com o kit real: %.2fs (limite %.2fs)", worst, limit))
	end)

	print("Habilidades: Divine Counter")

	local function stance()
		local s = arena()
		s.b.ultimateEnds = s.now + 30
		s.ask(2, ability(2))
		return s
	end

	t.test("golpe recebido na postura não fere e vira contra-ataque em quem bateu", function()
		local s = stance()
		s.run(0.1)
		s.ask(1, BASIC)
		s.run(0.45)
		t.equal(s.b.health, 100)
		t.equal(#s.find("Countered"), 1)
		local blinks = s.find("Blink")
		t.equal(#blinks, 1)
		t.equal(blinks[1].target, 1)
		t.near(s.a.health, 100 - 14, 1e-6)
		t.equal(s.a.state, "Stunned")
	end)

	t.test("fora da janela a postura não protege", function()
		local early = arena()
		early.b.ultimateEnds = early.now + 30
		early.ask(1, BASIC)
		early.run(0.1)
		early.ask(2, ability(2))
		early.run(0.1) -- o soco chega antes dos 0,08 s da postura
		t.truthy(early.b.health < 100, "cedo demais")
		local late = stance()
		late.run(0.65)
		late.ask(1, BASIC)
		late.run(0.3)
		t.truthy(late.b.health < 100, "tarde demais")
		t.equal(#late.find("Countered"), 0)
	end)

	t.test("quem foi contra-atacado não ganha cancelamento de acerto", function()
		local s = stance()
		s.run(0.1)
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(#s.find("Countered"), 1)
		t.equal(s.a.action and s.a.action.connected, false)
	end)

	t.test("postura sem golpe termina sozinha, sem resposta", function()
		local s = stance()
		s.inRange = false
		s.run(1.2)
		t.equal(s.b.state, "Free")
		t.equal(#s.find("Blink"), 0)
	end)

	------------------------------------------------------------------- simulador
	local function boot(options)
		local engine = Engine.new(options)
		engine.spawn = Vector3.new(-14, 3, -19.5)
		engine.start()
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local service = engine.server.require(engine.serverTree.Systems.CombatService)
		local guard = engine.server.require(engine.serverTree.Systems.MovementGuard)
		local controllers = engine.clientTree.Controllers
		local s = { engine = engine, service = service, registry = registry }
		function s.me()
			return registry.fromPlayer(engine.player)
		end
		function s.dummy(text)
			for _, record in registry.all() do
				if record.model.Name:find(text, 1, true) then
					return record
				end
			end
		end
		function s.place(frame)
			engine.setBody(s.me().root, frame)
			guard.rebase(s.me())
		end
		-- Onde o servidor considera que o jogador está.
		function s.serverPosition()
			return engine.as("server", function()
				return registry.frame(s.me()).Position
			end)
		end
		-- Um terceiro lutador aparece ao lado do ponto e dá um soco nele.
		function s.punch(point)
			local other = s.dummy("Bloqueando")
			engine.as("server", function()
				service.request(other, { kind = "Block", held = false })
				other.root.CFrame = CFrame.new(point + Vector3.new(4, 0, 0)) * CFrame.Angles(0, math.rad(90), 0)
				service.request(other, BASIC, 0.08)
			end)
		end
		function s.tap(name)
			engine.press(name, true)
			engine.press(name, false)
		end
		function s.client()
			return engine.client.require(controllers.CombatController).fighter()
		end
		function s.effects()
			return engine.client.require(controllers.AbilityEffects).usage()
		end
		function s.awaken()
			service.fillMeter(s.me())
			engine.run(0.3)
			s.tap("Ultimate")
			engine.run(0.3)
		end
		return s
	end

	print("Habilidades: servidor + cliente (simulador)")

	-- Distância até o boneco parado (em z = -24) em que cada uma é usada.
	local CASES = {
		{ slot = 1, distance = 8, ultimate = false },
		{ slot = 2, distance = 5, ultimate = false },
		{ slot = 3, distance = 20, ultimate = false },
		{ slot = 4, distance = 32, ultimate = false },
		{ slot = 1, distance = 18, ultimate = true },
		{ slot = 3, distance = 8, ultimate = true },
		{ slot = 4, distance = 60, ultimate = true },
	}
	for _, latency in { 0, 0.1 } do
		for _, case in CASES do
			local attack = (if case.ultimate then kit.ultimate else kit.abilities)[case.slot]
			t.test(`{attack.clip} acerta tudo a {case.distance} studs ({latency * 2000} ms de ping)`, function()
				local s = boot({ latency = latency, split = latency > 0 })
				if case.ultimate then
					s.awaken()
				end
				local target = s.dummy("Parado")
				s.place(CFrame.new(-14, 3, -24 + case.distance))
				s.engine.run(0.2)
				s.tap(`Ability{case.slot}`)
				s.engine.run(attack.duration + 0.4 + latency)
				local most, least = 0, 0
				for index, hit in attack.hits do
					most += hit.damage
					least += hit.damage * math.max(Config.Combo.MinDamageScale, 1 - math.max(0, index - 4) * Config.Combo.DamageDecay)
				end
				local lost = 100 - target.humanoid.Health
				t.truthy(lost >= least - 0.01 and lost <= most + 0.01, `tirou {lost}, esperado {least}`)
			end)
		end
	end

	t.test("o combo inteiro funciona com distância, empurrão e lançamento", function()
		local s = boot({ latency = 0.05, split = true })
		local target = s.dummy("Parado")
		local order = { "ImpactRush", "RisingStrike", "PhantomStep", "BlueBurst" }
		local nextSlot, escaped, struck, fell = 1, false, false, false
		s.engine.press("Basic", true)
		s.engine.run(4.6, function()
			local mine = s.client()
			if mine.chainStep == 3 and nextSlot == 1 then
				s.engine.press("Basic", false)
			end
			local action = mine.action
			if action and order[nextSlot] and action.attack.clip == order[nextSlot] then
				nextSlot += 1
			elseif order[nextSlot] and mine.chainStep == 3 or nextSlot > 1 then
				if order[nextSlot] and not mine.buffered then
					s.engine.press(`Ability{nextSlot}`, true)
				end
			end
			local state = s.service.fighter(target).state
			struck = struck or state == "Stunned"
			fell = fell or state == "Ragdolled"
			escaped = escaped or (struck and not fell and state == "Free")
		end)
		t.equal(nextSlot, 5, "todas começaram")
		t.equal(escaped, false, "o boneco ficou livre no meio")
		t.truthy(fell, "o estouro final derrubou")
		t.truthy(target.humanoid.Health < 70, `vida final {target.humanoid.Health}`)
	end)

	-- O corpo está nas mãos do servidor e do cliente, com atraso entre os dois.
	for _, latency in { 0.05, 0.1, 0.17 } do
		t.test(`Phantom Step: servidor e cliente ficam na chegada ({latency * 2000} ms de ping)`, function()
			local s = boot({ latency = latency, split = true })
			s.place(CFrame.new(-14, 3, -4))
			s.engine.run(0.4)
			s.tap("Ability3")
			local arrived, seen = false, false
			s.engine.run(1.4, function()
				local server, client = s.serverPosition().Z, s.me().root.Position.Z
				t.truthy(not arrived or server < -23, `servidor voltou para z = {server}`)
				t.truthy(not seen or client < -23, `cliente voltou para z = {client}`)
				arrived = arrived or server < -26
				seen = seen or client < -26
			end)
			t.truthy(arrived and seen, "os dois passaram para trás do boneco")
		end)
	end

	for _, lies in { false, true } do
		local who = if lies then "quem mente a posição" else "quem acabou de chegar"
		t.test(`{who} pode ser atingido, e cai onde chegou`, function()
			local s = boot({ latency = 0.1, split = true })
			s.place(CFrame.new(-14, 3, -4))
			s.engine.run(0.4)
			s.tap("Ability3")
			local arrival
			s.engine.run(0.8, function()
				local anchor = s.me().anchor
				if anchor and not arrival then
					arrival = anchor.Position
					s.punch(arrival)
				end
				s.engine.fakeFrame = if lies and anchor then CFrame.new(500, 3, 500) else nil
			end)
			t.truthy(arrival, "houve teletransporte")
			t.truthy(s.me().humanoid.Health < 100, "o soco passou reto")
			local final = s.serverPosition()
			t.truthy((final - arrival).Magnitude < 8, `foi parar a {(final - arrival).Magnitude} studs`)
		end)
	end

	t.test("Divine Counter encontra quem acabou de se teletransportar", function()
		local s = boot({ latency = 0.12, split = true })
		s.place(CFrame.new(-14, 3, -4))
		s.engine.run(0.4)
		local target = s.dummy("Parado")
		s.service.fighter(target).ultimateEnds = s.engine.now + 30
		s.tap("Ability3")
		local asked = false
		s.engine.run(1.2, function()
			if s.service.fighter(s.me()).action and not asked then
				asked = true
				s.engine.as("server", function()
					s.service.request(target, ability(2))
				end)
			end
		end)
		t.near(s.me().humanoid.Health, 100 - 14, 0.01)
		t.equal(target.humanoid.Health, 100)
	end)

	t.test("posição NaN na chegada não vira imunidade", function()
		local s = boot({ latency = 0.05, split = true })
		s.place(CFrame.new(-14, 3, -4))
		s.engine.run(0.4)
		s.tap("Ability3")
		local nan = 0 / 0
		s.engine.run(1.2, function()
			if s.me().anchor then
				s.engine.fakeFrame = CFrame.new(nan, nan, nan)
			end
		end)
		t.truthy(s.engine.fakeFrame, "houve teletransporte")
		s.engine.fakeFrame = nil
		s.engine.run(1)
		local position = s.serverPosition()
		t.equal(position.Magnitude, position.Magnitude, "posição do servidor")
	end)

	t.test("a espera da chegada não é passe livre: subir ou atravessar parede volta", function()
		local CASES = {
			subir = Vector3.new(0, 9.5, 0),
			longe = Vector3.new(20, 0, 0),
			parede = Vector3.new(9, 0, 0),
			ladeira = Vector3.new(0, 8.2, -13.6), -- um dash morro acima: este é legítimo
		}
		for name, offset in CASES do
			local s = boot({ latency = 0.05, split = true })
			s.place(CFrame.new(100, 3, 100))
			s.engine.run(0.4)
			if name == "parede" then
				s.engine.wall = 105
			elseif name == "ladeira" then
				s.engine.cast = Engine.ramp(Vector3.new(0, 0, 100), Vector3.new(0, 0, -1), 0.6)
			end
			s.tap("Ability3")
			-- O cliente insiste na mentira; vale o que o servidor aceitou ao fim da espera.
			local arrival, accepted
			s.engine.run(0.6, function()
				local anchor = s.me().anchor
				if anchor and not arrival then
					arrival = anchor.Position
					s.engine.fakeFrame = CFrame.new(arrival + offset)
				elseif arrival and not anchor then
					accepted = accepted or s.me().lastGood.Position
				end
			end)
			t.truthy(accepted, `{name}: a espera acabou`)
			local expected = if name == "ladeira" then arrival + offset else arrival
			t.truthy((accepted - expected).Magnitude < 1, `{name}: aceitou {accepted}, chegada {arrival}`)
		end
	end)

	t.test("o cliente vai à chegada sozinho, mesmo se a escrita do servidor não valer", function()
		local s = boot({ latency = 0.05, split = true })
		s.engine.ignoreServerFrames = true
		s.place(CFrame.new(-14, 3, -4))
		s.engine.run(0.4)
		s.tap("Ability3")
		s.engine.run(0.6)
		t.truthy(s.me().root.Position.Z < -26, `ficou em z = {s.me().root.Position.Z}`)
	end)

	t.test("Phantom Step não escolhe quem está atrás", function()
		local s = boot()
		s.dummy("Parado").root.CFrame = CFrame.new(100, 3, 110)
		s.place(CFrame.new(100, 3, 100))
		s.engine.run(0.2)
		s.tap("Ability3")
		s.engine.run(0.5)
		t.near(s.me().root.Position.Z, 86, 0.5)
	end)

	t.test("Phantom Step procura quem está em pé, não quem está caído", function()
		local s = boot()
		s.dummy("Parado").isRagdolled = true
		s.dummy("Bloqueando").root.CFrame = CFrame.new(-14, 3, -36) * CFrame.Angles(0, math.pi, 0)
		s.place(CFrame.new(-14, 3, -14))
		s.engine.run(0.1)
		s.tap("Ability3")
		s.engine.run(0.5)
		t.truthy(s.me().root.Position.Z < -36, `parou em z = {s.me().root.Position.Z}`)
	end)

	t.test("Divine Counter alcança quem atira o Supreme Wave do limite", function()
		local s = boot()
		s.place(CFrame.new(-14, 3, 46)) -- 70 studs
		s.awaken()
		local shooter = s.dummy("Parado")
		s.service.fighter(shooter).ultimateEnds = s.engine.now + 30
		s.engine.as("server", function()
			s.service.request(shooter, ability(4))
		end)
		s.engine.run(0.45)
		s.tap("Ability2")
		s.engine.run(1)
		t.equal(s.me().humanoid.Health, 100)
		t.near(shooter.humanoid.Health, 100 - 14, 0.01)
	end)

	for _, latency in { 0, 0.1 } do
		for slot, total in { [1] = 11, [4] = 18 } do
			local clip = kit.ultimate[slot].clip
			t.test(`Limitless Rush -> {clip} acerta de verdade ({latency * 2000} ms de ping)`, function()
				for _, pressAt in { 1.45, 1.55, 1.65 } do
					local s = boot({ latency = latency, split = latency > 0 })
					s.awaken()
					local target = s.dummy("Parado")
					s.place(CFrame.new(-14, 3, -19))
					s.engine.run(0.3)
					s.tap("Ability3")
					local start, pressed, fell, struck = s.engine.now, false, nil, false
					s.engine.run(4.6, function()
						if not pressed and s.engine.now - start >= pressAt then
							pressed = true
							s.tap(`Ability{slot}`)
						end
						local fighter = s.service.fighter(target)
						struck = struck or fighter.state == "Stunned"
						if fighter.state == "Ragdolled" then
							fell = fell or fighter.combo.hits
						end
						t.truthy(fell or not struck or fighter.state ~= "Free", `escapou, tecla em {pressAt} s`)
					end)
					t.equal(fell, total, `acertos, tecla em {pressAt} s`)
				end
			end)
		end
	end

	t.test("Phantom Step sem alvo avança; com parede, para antes dela", function()
		local s = boot()
		s.place(CFrame.new(100, 3, 100))
		s.engine.run(0.2)
		s.tap("Ability3")
		s.engine.run(0.5)
		t.near(s.me().root.Position.Z, 86, 0.5)

		local walled = boot()
		walled.engine.wall = -20
		walled.place(CFrame.new(-30, 3, -24) * CFrame.Angles(0, math.rad(-90), 0)) -- olha para o boneco
		walled.engine.run(0.2)
		walled.tap("Ability3")
		walled.engine.run(0.7)
		t.truthy(walled.me().root.Position.X < -20, `atravessou: x = {walled.me().root.Position.X}`)
		t.equal(walled.dummy("Parado").humanoid.Health, 100)
	end)

	t.test("Phantom Step sem alvo sobe a ladeira, e pedra ou parede o param", function()
		local north, east = Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
		for name, case in {
			["ladeira"] = { uphill = north, grade = 0.6, advance = 14 },
			["ladeira de 42°"] = { uphill = north, grade = 0.9, advance = 14 },
			["pedra de 50°"] = { uphill = north, grade = 1.2, advance = 0.5 },
			["pedra de 70°"] = { uphill = north, grade = 2.75, advance = 0 },
			["parede no plano"] = { uphill = east, grade = 0, advance = 5, wall = 107 },
			["parede no alto da ladeira"] = { uphill = east, grade = 0.6, advance = 5, wall = 107 },
		} do
			for _, latency in { 0, 0.05 } do
				local s = boot({ latency = latency, split = latency > 0 })
				local start = Vector3.new(100, 3, 100)
				s.engine.cast = Engine.ramp(Vector3.new(100, 0, 100), case.uphill, case.grade)
				s.engine.wall = case.wall
				s.place(CFrame.new(start) * CFrame.Angles(0, if case.uphill == east then math.rad(-90) else 0, 0))
				s.engine.run(0.2)
				s.tap("Ability3")
				local farthest, last = 0, 0
				s.engine.run(1.2, function()
					last = (s.serverPosition() - start):Dot(case.uphill)
					t.truthy(last > farthest - 0.5, `{name}: puxado de {farthest} para {last}`)
					farthest = math.max(farthest, last)
					local height = s.serverPosition().Y - math.max(0, last) * case.grade
					t.truthy(height > 2.9, `{name}: enterrado, centro a {height} do chão`)
				end)
				t.near(last, case.advance, 0.6, name)
				t.near(s.serverPosition().Y, 3 + last * case.grade, 0.1, `{name}: altura`)
			end
		end
	end)

	t.test("parede corta o raio", function()
		local s = boot()
		s.engine.wall = -20
		s.place(CFrame.new(-34, 3, -24) * CFrame.Angles(0, math.rad(-90), 0))
		s.engine.run(0.2)
		s.tap("Ability4")
		s.engine.run(1.4)
		t.equal(s.dummy("Parado").humanoid.Health, 100)
	end)

	for _, latency in { 0, 0.05 } do
		t.test(`Divine Counter contra o boneco que ataca ({latency * 2000} ms de ping)`, function()
			local s = boot({ latency = latency })
			s.place(CFrame.new(150, 3, 150))
			s.engine.run(0.2)
			s.awaken()
			local attacker = s.dummy("Atacando")
			s.place(attacker.root.CFrame * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0))
			s.tap("Ability2")
			local adopted = false
			s.engine.run(0.9, function()
				local action = s.client().action
				adopted = adopted or (action ~= nil and action.attack.clip == "DivineCounterStrike")
			end)
			t.equal(s.me().humanoid.Health, 100)
			t.near(attacker.humanoid.Health, 100 - 14, 0.01)
			t.truthy(adopted, "o cliente mostrou a resposta que só o servidor sabia")
		end)
	end

	t.test("Instinto Divino: aura, prazo igual nos dois lados e fim limpo", function()
		local s = boot({ latency = 0.05 })
		s.awaken()
		local torso = s.me().model:FindFirstChild("Torso")
		t.truthy(torso:FindFirstChild("AuraFlame"), "aura ligada")
		t.near(s.client().ultimateEnds, s.service.fighter(s.me()).ultimateEnds, 1e-6)
		s.engine.run(Config.Meter.UltimateDuration + 0.3)
		t.equal(torso:FindFirstChild("AuraFlame"), nil, "aura desligada")
		t.equal(s.client().ultimateEnds, 0)
		t.equal(s.me().model:GetAttribute("Meter"), 0)
	end)

	t.test("barra quase cheia não aparece cheia", function()
		local s = boot()
		s.place(CFrame.new(-14, 3, -20))
		s.engine.run(0.2)
		local gain = kit.basics.chain[1].hits[1].damage * Config.Meter.PerDamageDealt
		s.service.fighter(s.me()).meter = 99.97 - gain
		s.tap("Basic")
		s.engine.run(0.3)
		t.near(s.me().model:GetAttribute("Meter"), 99.9, 1e-6)
	end)

	t.test("uma correção no meio da ativação não repete a transformação", function()
		local s = boot()
		local animation = s.engine.client.require(s.engine.clientTree.Controllers.AnimationController)
		local play, times = animation.playAwaken, 0
		animation.playAwaken = function(...)
			times += 1
			return play(...)
		end
		s.awaken()
		local sync = s.engine.client.require(s.engine.client.shared.Network.Net).get("Sync").OnClientEvent
		local before, after = Core.snapshot(s.client()), Core.snapshot(s.client())
		before.ultimateEnds = 0
		s.engine.as("client", function()
			sync:Fire(before) -- escrita pelo servidor antes de ver o pedido
			sync:Fire(after)
		end)
		s.engine.run(0.1)
		t.equal(times, 1)
		t.truthy(s.client().ultimateEnds > 0, "a Ultimate continua ativa")
	end)

	t.test("quem some não deixa a aura escutando", function()
		local s = boot()
		local old = s.me().model
		t.equal(#old:GetAttributeChangedSignal("UltimateEnds").listeners, 1, "a aura")
		s.me().humanoid.Health = 0
		s.engine.run(9)
		t.truthy(s.me().model ~= old, "renasceu")
		t.equal(#old:GetAttributeChangedSignal("UltimateEnds").listeners, 0)
	end)

	t.test("usar tudo não deixa efeito preso, em nenhuma qualidade", function()
		for quality = 1, 3 do
			local s = boot()
			s.engine.player:SetAttribute("EffectsQuality", quality)
			s.place(CFrame.new(100, 3, 100))
			for pass = 1, 2 do
				for slot = 1, 4 do
					s.tap(`Ability{slot}`)
					s.engine.run(2.3)
				end
				if pass == 1 then
					s.awaken()
				end
			end
			-- Durante a Ultimate só os arcos da aura continuam.
			local _, aura = s.effects()
			t.equal(aura, quality - 1, `arcos da aura, qualidade {quality}`)
			s.engine.run(Config.Meter.UltimateDuration)
			local running, ribbons, parts, lights = s.effects()
			t.equal(running, 0, `efeitos, qualidade {quality}`)
			t.equal(ribbons, 0, `faixas, qualidade {quality}`)
			t.equal(parts, 0, `peças, qualidade {quality}`)
			t.equal(lights, 0, `luzes, qualidade {quality}`)
		end
	end)

	t.test("ser interrompido apaga o raio na hora", function()
		local s = boot()
		s.place(CFrame.new(100, 3, 100))
		s.engine.run(0.2)
		s.tap("Ability4")
		s.engine.run(0.55)
		t.truthy(s.effects() > 0, "o raio estava na tela")
		s.me().humanoid.Health = 0
		s.engine.run(0.45)
		t.equal(s.effects(), 0)
	end)
end
