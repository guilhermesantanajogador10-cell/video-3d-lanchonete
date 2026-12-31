--!nocheck
return function(shared, load, t)
	local Core = load(shared.Combat.CombatCore)
	local ComboGuard = load(shared.Combat.ComboGuard)
	local Builder = load(shared.Combat.AttackBuilder)
	local Basics = load(shared.Characters.Basics)
	local Config = load(shared.Config.Combat)

	-- Kit só de teste: exercita cooldown, extensor, finalizador e Ultimate sem
	-- depender das habilidades reais, que são da Fase 2.
	local function ability(id, over)
		local hit = over.hit or {}
		return Builder.attack({
			id = id,
			category = "Ability",
			role = over.role or "Extender",
			clip = "x",
			duration = 0.5,
			cooldown = over.cooldown or 6,
			canTurn = false,
			hits = {
				Builder.hit({
					at = 0.15,
					size = Vector3.new(5, 5, 6),
					offset = Vector3.new(0, 0, -3),
					damage = hit.damage or 8,
					stun = hit.stun or 0.8,
					reaction = hit.reaction or "Flinch",
					blockable = hit.blockable,
					hitsRagdolled = hit.hitsRagdolled,
				}),
			},
			motion = {},
			cues = {},
			cancels = over.cancels or {},
		})
	end

	local function kit(over)
		over = over or {}
		local ultimate = {}
		for slot = 1, 4 do
			ultimate[slot] = ability(`u{slot}`, {})
		end
		return {
			id = "Test",
			maxHealth = over.maxHealth or 100,
			basics = Basics.build({ prefix = "T", damageScale = 1, reachBonus = 0 }),
			abilities = {
				ability("a1", { cooldown = 5 }),
				ability("a2", { hit = { reaction = "Launch" } }),
				ability("a3", { role = "Finisher", hit = { reaction = "Knockdown" } }),
				ability("a4", { cooldown = 0, hit = { stun = 1.2 }, cancels = {
					Ability = { at = 0.2, requires = "Hit" },
					Basic = { at = 0.2, requires = "Hit" },
				} }),
			},
			ultimate = ultimate,
		}
	end

	local STEP = 1 / 60
	local function arena(options)
		options = options or {}
		local self = { now = 100, events = {}, inRange = true, facing = true }
		local world = {
			findTargets = function(attacker)
				if not self.inRange then
					return {}
				end
				return { { id = if attacker == 1 then 2 else 1, facingAttacker = self.facing } }
			end,
		}
		self.core = Core.new(world, function(event)
			table.insert(self.events, event)
		end)
		self.a = Core.add(self.core, 1, kit(options), self.now)
		self.b = Core.add(self.core, 2, kit(options), self.now)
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
		function self.ask(id, intent, backdate)
			return Core.request(self.core, id, intent, self.now, backdate)
		end
		function self.count(kind, filter)
			local n = 0
			for _, event in self.events do
				if event.kind == kind and (not filter or filter(event)) then
					n += 1
				end
			end
			return n
		end
		Core.tick(self.core, self.now)
		return self
	end

	local BASIC = { kind = "Basic", jumpHeld = false, airborne = false }

	local function actionIds(s)
		local ids = {}
		for _, event in s.events do
			if event.kind == "Action" then
				table.insert(ids, event.attack.id)
			end
		end
		return table.concat(ids, " ")
	end

	print("CombatCore")

	t.test("quatro M1 em sequência, depois pausa obrigatória", function()
		local s = arena()
		s.run(1.45, function()
			s.ask(1, BASIC)
		end)
		t.equal(actionIds(s), "T.M1_1 T.M1_2 T.M1_3 T.M1_4")
		t.equal(s.b.state, "Ragdolled")
		s.run(0.3, function()
			s.ask(1, BASIC)
		end)
		t.equal(actionIds(s), "T.M1_1 T.M1_2 T.M1_3 T.M1_4", "não recomeça na pausa")
	end)

	t.test("a sequência de M1 é um combo real: a vítima não escapa entre golpes", function()
		local s = arena()
		s.run(0.2, function()
			s.ask(1, BASIC)
		end)
		t.equal(s.b.state, "Stunned")
		s.run(0.9, function()
			s.ask(1, BASIC)
			t.truthy(s.b.state ~= "Free", "vítima ficou livre no meio da sequência")
		end)
	end)

	t.test("esperar demais reinicia a sequência", function()
		local s = arena()
		s.inRange = false
		s.ask(1, BASIC)
		s.run(0.4 + Config.ChainWindow + 0.1)
		s.ask(1, BASIC)
		t.equal(actionIds(s), "T.M1_1 T.M1_1")
	end)

	local function fourth(jumpHeld, airborne)
		local s = arena()
		s.run(0.95, function()
			if s.a.chainStep < 3 then
				s.ask(1, BASIC)
			end
		end)
		s.ask(1, { kind = "Basic", jumpHeld = jumpHeld, airborne = airborne })
		s.run(0.35)
		return s
	end

	t.test("4º M1 com pulo segurado vira uppercut e lança", function()
		local s = fourth(true, false)
		t.truthy(actionIds(s):find("Uppercut"), actionIds(s))
		t.equal(s.b.state, "Stunned")
		t.equal(s.count("Hit", function(e)
			return e.reaction == "Launch" and e.lift > 0
		end), 1)
	end)

	t.test("4º M1 no ar vira downslam e crava no chão", function()
		local s = fourth(true, true)
		t.truthy(actionIds(s):find("Downslam"), actionIds(s))
		t.equal(s.b.state, "Ragdolled")
	end)

	t.test("uppercut conecta em habilidade (extensor)", function()
		local s = fourth(true, false)
		t.equal(s.ask(1, { kind = "Ability", slot = 1 }), "Started")
		s.run(0.25)
		t.equal(s.count("Hit", function(e)
			return e.attack.id == "a1"
		end), 1)
	end)

	t.test("cada janela acerta a mesma vítima uma vez só", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.4)
		t.equal(s.count("Hit"), 1)
	end)

	t.test("queda de FPS não faz o golpe atravessar", function()
		local s = arena()
		s.ask(1, BASIC)
		s.now += 0.35 -- um único tick longo pula a janela inteira
		Core.tick(s.core, s.now)
		t.equal(s.count("Hit"), 1)
	end)

	t.test("errar pune: sem acerto não há cancelamento para dash", function()
		local s = arena()
		s.inRange = false
		s.ask(1, BASIC)
		s.run(0.25)
		t.truthy(s.ask(1, { kind = "Dash", direction = "Left" }) ~= "Started")
		local hit = arena()
		hit.ask(1, BASIC)
		hit.run(0.25)
		t.equal(hit.ask(1, { kind = "Dash", direction = "Left" }), "Started")
	end)

	t.test("bloqueio de frente anula; pelas costas não", function()
		local s = arena()
		s.ask(2, { kind = "Block", held = true })
		s.run(0.1)
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(s.b.health, 100)
		t.equal(s.b.state, "Blocking")
		s.run(1)
		s.facing = false
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(s.b.state, "Stunned")
		t.truthy(s.b.health < 100)
	end)

	t.test("bloqueio tem tempo de subida", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.1)
		s.ask(2, { kind = "Block", held = true })
		s.run(0.05)
		t.equal(s.b.state, "Stunned", "guarda levantada tarde demais")
	end)

	t.test("quem segura bloqueio durante o stun levanta em guarda", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.2)
		s.ask(2, { kind = "Block", held = true })
		s.run(0.8)
		t.equal(s.b.state, "Blocking")
		s.ask(2, { kind = "Block", held = false })
		t.equal(s.b.state, "Free")
	end)

	t.test("atordoado, caído ou bloqueando não ataca", function()
		local s = arena()
		s.ask(2, { kind = "Block", held = true })
		t.equal(s.ask(2, BASIC), "Rejected")
		s.ask(2, { kind = "Block", held = false })
		s.ask(1, { kind = "Ability", slot = 3 })
		s.run(0.3)
		t.equal(s.b.state, "Ragdolled")
		t.equal(s.ask(2, BASIC), "Rejected")
		t.equal(s.ask(2, { kind = "Dash", direction = "Back" }), "Rejected")
	end)

	t.test("ragdoll -> levantar invulnerável -> livre", function()
		local s = arena()
		s.ask(1, { kind = "Ability", slot = 3 })
		s.run(0.3)
		t.equal(s.b.state, "Ragdolled")
		local before = s.b.health
		s.run(Config.KnockdownTime)
		t.equal(s.b.state, "Recovering")
		s.run(Config.RecoverTime)
		t.equal(s.b.state, "Free")
		s.ask(1, BASIC)
		s.run(0.25)
		t.equal(s.b.health, before, "ainda invulnerável")
	end)

	t.test("atacar encerra a invulnerabilidade", function()
		local s = arena()
		s.b.invulnerableUntil = s.now + 10
		s.ask(2, BASIC)
		t.truthy(not Core.isInvulnerable(s.b, s.now + 0.01))
	end)

	t.test("ser atingido interrompe o golpe em curso", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.08)
		s.ask(2, BASIC)
		s.run(0.3)
		t.equal(s.a.health, 100)
		t.equal(s.count("ActionEnd", function(e)
			return e.id == 2 and e.interrupted
		end), 1)
	end)

	t.test("a interrupção é avisada antes do acerto, para não apagar a reação", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.08)
		s.ask(2, BASIC)
		s.run(0.1)
		local ended, struck
		for index, event in s.events do
			if event.kind == "ActionEnd" and event.id == 2 then
				ended = index
			elseif event.kind == "Hit" and event.victim == 2 then
				struck = index
			end
		end
		t.truthy(ended and struck and ended < struck, `{ended} {struck}`)
	end)

	t.test("golpes simultâneos: os dois acertam", function()
		local s = arena()
		s.ask(1, BASIC)
		s.ask(2, BASIC)
		s.run(0.2)
		t.equal(s.a.state, "Stunned")
		t.equal(s.b.state, "Stunned")
	end)

	t.test("cooldowns individuais", function()
		local s = arena()
		s.inRange = false
		t.equal(s.ask(1, { kind = "Ability", slot = 1 }), "Started")
		s.run(0.6)
		t.equal(s.ask(1, { kind = "Ability", slot = 1 }), "Rejected")
		t.equal(s.ask(1, { kind = "Ability", slot = 2 }), "Started", "outro slot segue livre")
		s.run(4.5)
		t.equal(s.ask(1, { kind = "Ability", slot = 1 }), "Started")
	end)

	t.test("slot vazio ou inexistente é recusado", function()
		local s = arena()
		t.equal(s.ask(1, { kind = "Ability", slot = 9 }), "Rejected")
		s.a.kit.abilities[2] = nil
		t.equal(s.ask(1, { kind = "Ability", slot = 2 }), "Rejected")
	end)

	t.test("entrada antecipada é guardada e executada", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(s.ask(1, BASIC), "Buffered")
		s.run(0.15)
		t.equal(actionIds(s), "T.M1_1 T.M1_2")
	end)

	t.test("dash: lateral e frontal têm recargas separadas", function()
		local s = arena()
		t.equal(s.ask(1, { kind = "Dash", direction = "Left" }), "Started")
		s.run(0.3)
		t.equal(s.ask(1, { kind = "Dash", direction = "Right" }), "Rejected")
		t.equal(s.ask(1, { kind = "Dash", direction = "Front" }), "Started")
	end)

	t.test("barra enche ao bater e apanhar, com teto", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.2)
		t.near(s.a.meter, 3.5 * Config.Meter.PerDamageDealt, 1e-6)
		t.near(s.b.meter, 3.5 * Config.Meter.PerDamageTaken, 1e-6)
		Core.setMeter(s.core, 1, 9999)
		t.equal(s.a.meter, Config.Meter.Max)
	end)

	t.test("Ultimate: só com barra cheia, troca o conjunto e expira", function()
		local s = arena()
		t.equal(s.ask(1, { kind = "Ultimate" }), "Rejected")
		Core.setMeter(s.core, 1, 100)
		t.equal(s.ask(1, { kind = "Ultimate" }), "Started")
		s.inRange = false
		s.ask(1, { kind = "Ability", slot = 1 })
		t.truthy(actionIds(s):find("u1"))
		s.run(Config.Meter.UltimateDuration + 0.1)
		t.truthy(not Core.isUltimateActive(s.a))
		t.equal(s.a.meter, 0)
	end)

	t.test("Ultimate sem as quatro habilidades não consome a barra", function()
		local s = arena()
		s.a.kit.ultimate[4] = nil
		Core.setMeter(s.core, 1, 100)
		t.equal(s.ask(1, { kind = "Ultimate" }), "Rejected")
		t.equal(s.a.meter, 100)
	end)

	t.test("morte é final e acontece uma vez", function()
		local s = arena({ maxHealth = 5 })
		s.run(3, function()
			s.ask(1, BASIC)
		end)
		t.equal(s.b.state, "Dead")
		t.equal(s.b.health, 0)
		t.equal(s.count("Death"), 1)
		t.equal(s.ask(2, BASIC), "Rejected")
	end)

	t.test("adiantar o início nunca burla recarga nem cancelamento", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.32)
		s.ask(1, BASIC, 5) -- cliente alegando latência absurda
		local starts = {}
		for _, e in s.events do
			if e.kind == "Action" then
				table.insert(starts, e.startedAt)
			end
		end
		t.near(starts[2] - starts[1], 0.30, 1e-6)
	end)

	t.test("remover um lutador no meio do golpe não quebra o tick", function()
		local s = arena()
		s.ask(1, BASIC)
		Core.remove(s.core, 2)
		s.run(0.5)
		t.equal(s.count("Hit"), 0)
	end)

	t.test("snapshot do servidor corrige a previsão", function()
		local s = arena()
		s.ask(1, BASIC)
		local truth = Core.snapshot(s.b)
		truth.state = "Stunned"
		truth.stateEnds = s.now + 0.5
		Core.applySnapshot(s.core, 1, truth, s.now)
		t.equal(s.a.state, "Stunned")
		t.equal(s.a.action, nil)
		s.run(0.6)
		t.equal(s.a.state, "Free")
	end)

	t.test("defesa solta durante a correção não prende o cliente em guarda", function()
		local s = arena()
		local truth = Core.snapshot(s.b)
		truth.state, truth.stateEnds = "Blocking", math.huge
		Core.applySnapshot(s.core, 1, truth, s.now)
		t.equal(s.a.state, "Free")
		s.ask(1, { kind = "Block", held = true })
		Core.applySnapshot(s.core, 1, truth, s.now)
		t.equal(s.a.state, "Blocking")
	end)

	t.test("depois de levantar, um soco volta a ser só um soco", function()
		local s = arena({ maxHealth = 1e6 })
		s.ask(1, { kind = "Ability", slot = 3 })
		s.run(0.3)
		s.b.combo.startedAt = s.now - 60 -- combo vencido há muito tempo
		s.run(Config.KnockdownTime + Config.RecoverTime)
		t.equal(s.b.state, "Free")
		s.b.invulnerableUntil = 0
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(s.b.state, "Stunned")
		t.equal(s.b.combo.hits, 1)
	end)

	t.test("a janela da sequência vale para a hora do toque, não da chegada", function()
		local s = arena()
		s.inRange = false
		s.ask(1, BASIC)
		s.run(0.4 + Config.ChainWindow + 0.03)
		s.ask(1, BASIC, 0.05)
		t.equal(actionIds(s), "T.M1_1 T.M1_2")
	end)

	t.test("quadro longo não transforma quem bateu primeiro em empate", function()
		local s = arena()
		s.ask(1, BASIC)
		s.run(0.05)
		s.ask(2, BASIC)
		s.now += 0.35
		Core.tick(s.core, s.now)
		t.equal(s.a.health, 100)
		t.truthy(s.b.health < 100)
	end)

	t.test("atordoado não ataca nem dá dash; em guarda não dá dash", function()
		local s = arena()
		s.ask(1, { kind = "Ability", slot = 4 }) -- 1,2 s de stun
		s.run(0.2)
		t.equal(s.b.state, "Stunned")
		for _, intent in { BASIC, { kind = "Ability", slot = 1 }, { kind = "Dash", direction = "Back" } } do
			t.equal(s.ask(2, intent), "Rejected", intent.kind)
		end
		local guard = arena()
		guard.ask(2, { kind = "Block", held = true })
		t.equal(guard.ask(2, { kind = "Dash", direction = "Back" }), "Rejected")
		t.equal(guard.b.state, "Blocking")
	end)

	t.test("golpe fraco não encurta o stun de um golpe forte", function()
		local s = arena()
		s.ask(1, { kind = "Ability", slot = 4 })
		s.run(0.21)
		local ends = s.b.stateEnds
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(s.b.combo.hits, 2)
		t.equal(s.b.stateEnds, ends)
	end)

	t.test("quem já caiu não é atingido, salvo por golpe feito para isso", function()
		local s = arena()
		s.ask(1, { kind = "Ability", slot = 3 })
		s.run(0.6)
		local before = s.b.health
		s.ask(1, BASIC)
		s.run(0.3)
		t.equal(s.b.state, "Ragdolled")
		t.equal(s.b.health, before)
		s.a.kit.abilities[1] = ability("chao", { hit = { hitsRagdolled = true } })
		s.run(0.2)
		s.ask(1, { kind = "Ability", slot = 1 })
		s.run(0.25)
		t.equal(s.b.state, "Ragdolled")
		t.truthy(s.b.health < before)
	end)

	t.test("apanhar zera a sequência e a entrada guardada da vítima", function()
		local s = arena()
		s.b.chainStep, s.b.chainExpires = 2, s.now + 9
		s.run(0.41, function()
			if s.a.chainStep < 2 then
				s.ask(1, BASIC)
			end
		end)
		t.equal(s.b.state, "Stunned")
		t.equal(s.b.chainStep, 0)
		-- Ainda atordoada, a vítima guarda uma entrada; o 2º golpe a descarta.
		s.b.buffered, s.b.bufferedAt = BASIC, s.now
		s.run(0.08)
		t.equal(s.b.combo.hits, 2)
		t.equal(s.b.buffered, nil)
	end)

	t.test("dash e golpe impostos pelo servidor entram no lugar da previsão", function()
		local s = arena()
		s.ask(1, BASIC)
		Core.forceDash(s.core, 1, "Left", s.now, s.now)
		t.equal(s.a.state, "Dashing")
		t.near(s.a.cooldowns.DashSide, s.now + Config.Dash.Left.cooldown, 1e-6)
		Core.forceAction(s.core, 1, s.a.kit.basics.downslam, s.now, s.now)
		t.equal(s.a.action.attack.id, "T.Downslam")
		t.equal(s.a.chainStep, 0)
		t.truthy(s.a.basicReadyAt > s.now + 1)
	end)

	print("ComboGuard")

	t.test("dano e stun decaem até o piso", function()
		local combo = ComboGuard.new()
		local hit = Builder.hit({ at = 0, size = Vector3.one, offset = Vector3.zero, damage = 1, stun = 0.3 })
		local now, last = 0, nil
		for index = 1, 20 do
			local verdict = ComboGuard.register(combo, now, hit)
			t.truthy(verdict.damageScale >= Config.Combo.MinDamageScale)
			t.truthy(not last or verdict.damageScale <= last)
			if index <= Config.Combo.FreeHits then
				t.equal(verdict.damageScale, 1)
			end
			last = verdict.damageScale
			ComboGuard.lock(combo, now + verdict.stun)
			now += 0.1
		end
	end)

	t.test("limites do combo: tempo, acertos e valor exato do decaimento", function()
		local C = Config.Combo
		local long = Builder.hit({ at = 0, size = Vector3.one, offset = Vector3.zero, damage = 1, stun = 2 })
		local combo = ComboGuard.new()
		ComboGuard.register(combo, 0, long)
		ComboGuard.lock(combo, C.MaxDuration)
		local late = ComboGuard.register(combo, C.MaxDuration - 0.5, long)
		t.near(late.stun, 0.5, 1e-6, "stun não passa do prazo")

		combo = ComboGuard.new()
		for index = 1, C.MaxHits do
			local verdict = ComboGuard.register(combo, index * 0.01, long)
			ComboGuard.lock(combo, 5)
			t.equal(verdict.reaction, if index < C.MaxHits then "Flinch" else "Knockdown", `acerto {index}`)
			if index == C.FreeHits + 3 then
				t.near(verdict.stun, 2 * C.StunDecay ^ 3, 1e-6)
				t.near(verdict.damageScale, 1 - 3 * C.DamageDecay, 1e-6)
			end
		end
	end)

	t.test("segundo lançamento do combo derruba", function()
		local combo = ComboGuard.new()
		local launch = Builder.hit({ at = 0, size = Vector3.one, offset = Vector3.zero, damage = 1, stun = 1, reaction = "Launch" })
		t.equal(ComboGuard.register(combo, 0, launch).reaction, "Launch")
		ComboGuard.lock(combo, 1)
		t.equal(ComboGuard.register(combo, 0.5, launch).reaction, "Knockdown")
	end)

	t.test("soltar a vítima por um instante não zera o combo", function()
		local combo = ComboGuard.new()
		local hit = Builder.hit({ at = 0, size = Vector3.one, offset = Vector3.zero, damage = 1, stun = 0.2 })
		ComboGuard.register(combo, 0, hit)
		ComboGuard.lock(combo, 0.2)
		ComboGuard.register(combo, 0.2 + Config.Combo.ResetGrace * 0.9, hit)
		t.equal(combo.hits, 2)
		ComboGuard.lock(combo, 1)
		ComboGuard.register(combo, 1 + Config.Combo.ResetGrace * 1.1, hit)
		t.equal(combo.hits, 1)
	end)

	t.test("propriedade: 400 atacantes aleatórios nunca prendem além do limite", function()
		-- a4 não tem recarga e se cancela nela mesma: o pior caso possível.
		local limit = Config.Combo.MaxDuration + Config.KnockdownTime + Config.RecoverTime + 3 * STEP
		local worst = 0
		for seed = 1, 400 do
			local state = seed
			local function random(n)
				state = (state * 1103515245 + 12345) % 2147483648
				return (state // 65536) % n + 1
			end
			local s = arena({ maxHealth = 1e6 })
			local lockedSince = nil
			s.run(14, function()
				local pick = if seed % 4 == 0 then 4 else random(6)
				if pick <= 4 then
					s.ask(1, { kind = "Ability", slot = pick })
				elseif pick == 5 then
					s.ask(1, { kind = "Basic", jumpHeld = random(2) == 1, airborne = random(3) == 1 })
				else
					s.ask(1, { kind = "Dash", direction = "Left" })
				end
				if s.b.state == "Free" then
					lockedSince = nil
				else
					lockedSince = lockedSince or s.now
					worst = math.max(worst, s.now - lockedSince)
				end
			end)
		end
		t.truthy(worst <= limit, `preso por {worst}s, limite {limit}s`)
		t.truthy(worst > 3, `o teste precisa gerar combos longos; pior caso {worst}s`)
		print(string.format("        pior caso observado: %.2fs (limite %.2fs)", worst, limit))
	end)

	t.test("propriedade: três atacantes juntos também não prendem além do limite", function()
		local limit = Config.Combo.MaxDuration + Config.KnockdownTime + Config.RecoverTime + 3 * STEP
		local worst, state = 0, 7
		local function random(n)
			state = (state * 1103515245 + 12345) % 2147483648
			return (state // 65536) % n + 1
		end
		for _ = 1, 60 do
			local core = Core.new({
				findTargets = function(attacker)
					return if attacker == 1 then {} else { { id = 1, facingAttacker = true } }
				end,
			}, function() end)
			local now = 100
			local victim = Core.add(core, 1, kit({ maxHealth = 1e6 }), now)
			for id = 2, 4 do
				Core.add(core, id, kit(), now)
			end
			local since = nil
			for _ = 1, 14 * 60 do
				now += STEP
				local id = random(3) + 1
				if random(2) == 1 then
					Core.request(core, id, { kind = "Ability", slot = random(4) }, now)
				else
					Core.request(core, id, BASIC, now)
				end
				Core.tick(core, now)
				if victim.state == "Free" then
					since = nil
				else
					since = since or now
					worst = math.max(worst, now - since)
				end
			end
		end
		t.truthy(worst <= limit, `preso por {worst}s, limite {limit}s`)
		t.truthy(worst > 2, `combos curtos demais para provar algo: {worst}s`)
	end)
end
