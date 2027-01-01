--!nocheck
-- Fase 7: Príncipe Orgulhoso e Fúria Incontrolável. Alcance, combos, limites e limpeza
-- dos efeitos, com o servidor e o cliente de verdade ligados pelo simulador.
return function(shared, load, t, Engine)
	local Core = load(shared.Combat.CombatCore)
	local Kits = load(shared.Characters.Kits)
	local Clips = load(shared.Animation.Clips)
	local Config = load(shared.Config.Combat)
	local STEP = 1 / 60

	-- Distância até o boneco parado (em z = -24) em que cada habilidade é usada.
	-- "damage" só onde nem todo acerto pega: um projétil passa pelo alvo uma vez.
	local CASES = {
		ProudPrince = {
			abilities = { { 10 }, { 30 }, { 9 }, { 50, damage = { 16, 16 } } },
			ultimate = { { 15 }, { 11 }, { 45, damage = { 18, 23 } }, { 60 } },
		},
		UntamedFury = {
			abilities = { { 9 }, { 24 }, { 10 }, { 26 } },
			ultimate = { { 11 }, { 12 }, { 10 }, { 15 } },
		},
	}
	-- Sequências prometidas no cabeçalho de cada kit, depois de três M1.
	local COMBOS = {
		ProudPrince = {
			{ false, { 1, 2, 4 } },
			{ false, { 2, 3 } },
			{ true, { 1, 2 } },
			{ true, { 1, 3 } },
			{ true, { 1, 4 } },
		},
		UntamedFury = {
			{ false, { 2, 1, 4 } },
			{ false, { 2, 1, 3 } },
			{ true, { 1, 2 } },
			{ true, { 1, 4 } },
			{ true, { 3, 2 } },
			{ true, { 3, 4 } },
		},
	}

	local function boot(kitId, options)
		options = table.clone(options or {})
		options.saved = { character = kitId }
		local engine = Engine.new(options)
		if options.pack then
			engine.client.require(engine.client.shared.Config.Audio).PackId = "rbxassetid://123"
		end
		engine.spawn = Vector3.new(-14, 3, -19.5)
		engine.start()
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local service = engine.server.require(engine.serverTree.Systems.CombatService)
		local guard = engine.server.require(engine.serverTree.Systems.MovementGuard)
		local controllers = engine.clientTree.Controllers
		local s = { engine = engine, service = service }
		function s.me() return registry.fromPlayer(engine.player) end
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
		function s.tap(name)
			engine.press(name, true)
			engine.press(name, false)
		end
		function s.client() return engine.client.require(controllers.CombatController).fighter() end
		function s.effects() return engine.client.require(controllers.AbilityEffects).usage() end
		function s.awaken()
			engine.as("server", function() service.fillMeter(s.me()) end)
			engine.run(0.3)
			s.tap("Ultimate")
			engine.run(0.3)
		end
		t.equal(service.fighter(s.me()).kit.id, kitId)
		return s
	end

	-- Dano com todos os acertos: o mínimo já conta a redução do combo.
	local function expected(attack, case)
		if case.damage then
			return case.damage[1], case.damage[2]
		end
		local least, most = 0, 0
		for index, hit in attack.hits do
			most += hit.damage
			least += hit.damage
				* math.max(Config.Combo.MinDamageScale, 1 - math.max(0, index - 4) * Config.Combo.DamageDecay)
		end
		return least, most
	end

	-- Maior número de instantes da lista dentro de um segundo.
	local function busiest(times)
		local worst = 0
		for first, start in times do
			local count = 0
			for index = first, #times do
				count += if times[index] - start < 1 then 1 else 0
			end
			worst = math.max(worst, count)
		end
		return worst
	end

	for _, kitId in { "ProudPrince", "UntamedFury" } do
		local kit = Kits.get(kitId)
		local AbilityEffects

		print(`Fase 7: {kitId}`)

		t.test(`{kitId}: todo marcador tem desenho, e a Ultimate tem pose própria`, function()
			local s = boot(kitId)
			AbilityEffects = s.engine.client.require(s.engine.clientTree.Controllers.AbilityEffects)
			for _, set in { kit.abilities, kit.ultimate } do
				for _, attack in set do
					for _, cue in attack.cues do
						t.truthy(AbilityEffects.has(cue.cue) or cue.cue:find("Swing"), `{attack.id}: {cue.cue}`)
					end
				end
			end
			for _, name in { "Awaken", "UltimateIdle" } do
				local own = Clips.clips[kitId .. name]
				t.truthy(own, `{kitId}{name}`)
				t.truthy(own ~= Clips.clips[name])
			end
		end)

		for _, latency in { 0, 0.1 } do
			for _, list in { "abilities", "ultimate" } do
				for slot, case in CASES[kitId][list] do
					local attack = kit[list][slot]
					t.test(`{attack.clip} acerta a {case[1]} studs ({latency * 2000} ms de ping)`, function()
						local s = boot(kitId, { latency = latency, split = latency > 0 })
						if list == "ultimate" then
							s.awaken()
						end
						local target = s.dummy("Parado")
						s.place(CFrame.new(-14, 3, -24 + case[1]))
						s.engine.run(0.2)
						s.tap(`Ability{slot}`)
						s.engine.run(attack.duration + 0.4 + latency)
						local least, most = expected(attack, case)
						local lost = 100 - target.humanoid.Health
						t.truthy(lost >= least - 0.01 and lost <= most + 0.01, `tirou {lost}, esperado {least} a {most}`)
					end)
				end
			end
		end

		for _, latency in { 0, 0.1 } do
			for _, list in { "abilities", "ultimate" } do
				t.test(`{kitId}: voando, {list} acertam tudo ({latency * 2000} ms de ping)`, function()
					for slot, case in CASES[kitId][list] do
						local attack = kit[list][slot]
						local s = boot(kitId, { latency = latency, split = latency > 0 })
						if list == "ultimate" then
							s.awaken()
						end
						local target = s.dummy("Voando")
						s.place(CFrame.new(-50, 26, -40 + case[1]))
						s.tap("Flight")
						s.engine.run(0.5)
						t.truthy(s.client().flying, "voando")
						local before = target.humanoid.Health
						s.tap(`Ability{slot}`)
						s.engine.run(attack.duration + 0.4 + latency)
						local least, most = expected(attack, case)
						local lost = before - target.humanoid.Health
						t.truthy(lost >= least - 0.01 and lost <= most + 0.01, `{attack.clip}: tirou {lost}, esperado {least} a {most}`)
					end
				end)
			end
		end

		-- O deslocamento vem do cliente, e o servidor só o aceita se o golpe o prometeu.
		for _, flying in { false, true } do
			local where = if flying then "voando" else "no chão"
			t.test(`{kitId}: nenhum golpe é tomado por trapaça de movimento, {where} (200 ms de ping)`, function()
				for _, list in { "abilities", "ultimate" } do
					for slot, attack in kit[list] do
						local s = boot(kitId, { latency = 0.1, split = true })
						local pulled, most = 0, 0
						local Budget = s.engine.server.require(s.engine.server.shared.Combat.MovementBudget)
						for _, name in { "sample", "isGross" } do
							local check = Budget[name]
							Budget[name] = function(budget, ...)
								local bad = check(budget, ...)
								pulled += if bad then 1 else 0
								most = math.max(most, budget.violations)
								return bad
							end
						end
						if list == "ultimate" then
							s.awaken()
						end
						s.place(CFrame.new(100, if flying then 40 else 3, 200))
						if flying then
							s.tap("Flight")
						end
						s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
						s.engine.run(1)
						local from = s.me().root.Position
						s.tap(`Ability{slot}`)
						s.engine.run(attack.duration + 1)
						t.equal(pulled, 0, `{attack.clip} puxado de volta`)
						t.equal(most, 0, `{attack.clip}: infrações`)
						t.truthy((s.me().root.Position - from).Magnitude > 5, "ele andou")
					end
				end
			end)
		end

		t.test(`{kitId}: acertar com tudo não pisca mais de três vezes por segundo`, function()
			for _, list in { "abilities", "ultimate" } do
				local s = boot(kitId)
				s.engine.player:SetAttribute("EffectsQuality", 3)
				local camera = s.engine.workspace.CurrentCamera
				local tint, body = camera:FindFirstChild("ImpactFrame"), camera:FindFirstChild("HitFlash")
				if list == "ultimate" then
					s.awaken()
					s.engine.run(1)
				end
				local flashes, glows, wasBright, wasLit = {}, {}, false, 0
				local target = s.dummy("Parado")
				for slot, case in CASES[kitId][list] do
					s.place(CFrame.new(-14, 3, target.root.Position.Z + math.min(case[1], 12)))
					s.tap(`Ability{slot}`)
					s.engine.run(kit[list][slot].duration + 0.05, function()
						local isBright = body.Enabled or (tint.Enabled and tint.Saturation == -1)
						if isBright and not wasBright then
							table.insert(flashes, s.engine.now)
						end
						wasBright = isBright
						local lit = select(4, s.effects())
						for _ = wasLit + 1, lit do
							table.insert(glows, s.engine.now)
						end
						wasLit = lit
					end)
				end
				t.truthy(#flashes > 0, "algum clarão houve")
				t.truthy(busiest(flashes) <= 3, `{list}: {busiest(flashes)} clarões em um segundo`)
				t.truthy(busiest(glows) <= 3, `{list}: {busiest(glows)} luzes em um segundo`)
			end
		end)

		t.test(`{kitId}: nenhum efeito engole a câmera de quem joga`, function()
			for _, list in { "abilities", "ultimate" } do
				local s = boot(kitId)
				s.engine.player:SetAttribute("EffectsQuality", 3)
				if list == "ultimate" then
					s.awaken()
				end
				s.place(CFrame.new(100, 3, 200)) -- de costas para a câmera, que o segue a 12,5 studs
				s.engine.run(1)
				local camera = s.engine.workspace.CurrentCamera
				for slot, attack in kit[list] do
					s.tap(`Ability{slot}`)
					s.engine.run(attack.duration + 0.6, function()
						for _, part in camera:GetChildren() do
							if part:IsA("BasePart") and part.Material == Enum.Material.Neon and part.Transparency < 0.9 then
								local inside = part.CFrame:PointToObjectSpace(camera.CFrame.Position)
								local room = part.Size / 2 + Vector3.one * 1.5
								local covers = math.abs(inside.X) < room.X and math.abs(inside.Y) < room.Y and math.abs(inside.Z) < room.Z
								t.truthy(not covers, `{attack.clip}: peça de {part.Size} em cima da câmera`)
							end
						end
					end)
				end
			end
		end)

		t.test(`{kitId}: cada marcador toca o próprio som, e só um sustentado por vez`, function()
			for _, list in { "abilities", "ultimate" } do
				local s = boot(kitId, { pack = true })
				if list == "ultimate" then
					s.awaken()
				end
				s.place(CFrame.new(100, 3, 200))
				local regions = s.engine.client.require(s.engine.clientTree.SoundPack)
				local voices = s.engine.workspace.CurrentCamera:FindFirstChild("SoundStage"):GetChildren()
				for slot, attack in kit[list] do
					table.clear(s.engine.played)
					s.tap(`Ability{slot}`)
					local most = 0
					s.engine.run(attack.duration + 0.3, function()
						local count = 0
						for index = 13, #voices do -- as doze primeiras são as dos sons curtos
							count += if voices[index]:FindFirstChild("Sound").IsPlaying then 1 else 0
						end
						most = math.max(most, count)
					end)
					t.truthy(most <= 1, `{attack.clip}: {most} sons sustentados`)
					for _, cue in attack.cues do
						local found = cue.cue == "Gather" -- muda de propósito, também no primeiro
						for _, entry in s.engine.played do
							for _, region in regions[cue.cue] or {} do
								found = found or math.abs(entry.region.Min - region[1]) < 1e-3
							end
						end
						t.truthy(found, `{attack.clip}: {cue.cue} não tocou`)
					end
				end
			end
		end)

		for _, combo in COMBOS[kitId] do
			local isUltimate, slots = combo[1], combo[2]
			local set = if isUltimate then kit.ultimate else kit.abilities
			local names = {}
			for index, slot in slots do
				names[index] = set[slot].clip
			end
			for _, latency in { 0, 0.05 } do
				t.test(`três golpes -> {table.concat(names, " -> ")}, sem brecha ({latency * 2000} ms de ping)`, function()
					local s = boot(kitId, { latency = latency, split = latency > 0 })
					if isUltimate then
						s.awaken()
					end
					local target = s.dummy("Parado")
					s.place(CFrame.new(-14, 3, -19.5))
					s.engine.run(0.2)
					local nextSlot, escaped, struck, fellIn = 1, false, false, nil
					s.engine.press("Basic", true)
					s.engine.run(7, function()
						local mine = s.client()
						if mine.chainStep == 3 then
							s.engine.press("Basic", false)
						end
						local clip = mine.action and mine.action.attack.clip
						if names[nextSlot] and clip == names[nextSlot] then
							nextSlot += 1
						elseif names[nextSlot] and (mine.chainStep == 3 or nextSlot > 1) and not mine.buffered and not fellIn then
							s.tap(`Ability{slots[nextSlot]}`)
						end
						local state = s.service.fighter(target).state
						struck = struck or state == "Stunned"
						if state == "Ragdolled" and not fellIn then
							local action = s.service.fighter(s.me()).action
							fellIn = if action then action.attack.clip else "nenhum"
						end
						escaped = escaped or (struck and not fellIn and state == "Free")
					end)
					s.engine.press("Basic", false)
					t.equal(nextSlot, #names + 1, "todas começaram")
					t.equal(escaped, false, "o boneco ficou livre no meio")
					t.equal(fellIn, names[#names], "quem derrubou")
					local lost = 100 - target.humanoid.Health
					t.truthy(lost > 20 and lost < 75, `o combo tirou {lost}`)
				end)
			end
		end

		t.test(`{kitId}: errar deixa exposto, nada cancela sem acertar`, function()
			for _, list in { "abilities", "ultimate" } do
				for slot = 1, 4 do
					local now, began = 100, 0
					local core = Core.new({ findTargets = function() return {} end }, function(event)
						began += if event.kind == "Action" or event.kind == "Dash" then 1 else 0
					end)
					local fighter = Core.add(core, 1, kit, now)
					fighter.ultimateEnds = if list == "ultimate" then now + 30 else 0
					Core.tick(core, now)
					local attack = kit[list][slot]
					Core.request(core, 1, { kind = "Ability", slot = slot }, now)
					while now < 100 + attack.duration - 0.05 do
						now += STEP
						Core.request(core, 1, { kind = "Dash", direction = "Back" }, now)
						Core.tick(core, now)
					end
					t.equal(began, 1, attack.id)
				end
			end
		end)

		t.test(`{kitId}: 200 lutas aleatórias respeitam o limite de combo`, function()
			local limit = Config.Combo.MaxDuration + Config.KnockdownTime + Config.RecoverTime + 3 * STEP
			local worst = 0
			for seed = 1, 200 do
				local value = seed
				local function random(n)
					value = (value * 1103515245 + 12345) % 2147483648
					return (value // 65536) % n + 1
				end
				local now = 100
				local core = Core.new({
					findTargets = function(attacker) return { { id = 3 - attacker, facingAttacker = true } } end,
				}, function() end)
				local a, b = Core.add(core, 1, kit, now), Core.add(core, 2, kit, now)
				b.health = 1e6
				a.ultimateEnds = if seed % 2 == 0 then now + 30 else 0
				Core.tick(core, now)
				local since
				while now < 114 do
					now += STEP
					local pick = random(6)
					Core.request(core, 1, if pick <= 4
						then { kind = "Ability", slot = pick }
						else { kind = "Basic", jumpHeld = pick == 5, airborne = false }, now)
					Core.tick(core, now)
					if b.state == "Free" then
						since = nil
					else
						since = since or now
						worst = math.max(worst, now - since)
					end
				end
			end
			t.truthy(worst <= limit, `preso por {worst}s, limite {limit}s`)
			print(string.format("        pior caso: %.2fs (limite %.2fs)", worst, limit))
		end)

		t.test(`{kitId}: parede corta tudo o que vai longe`, function()
			for _, list in { "abilities", "ultimate" } do
				for slot, case in CASES[kitId][list] do
					if case[1] >= 20 then
						local s = boot(kitId)
						if list == "ultimate" then
							s.awaken()
						end
						s.engine.wall = -20
						s.place(CFrame.new(-14 - case[1], 3, -24) * CFrame.Angles(0, math.rad(-90), 0))
						s.engine.run(0.2)
						-- A investida para na parede de verdade; no simulador ela não colide.
						if #kit[list][slot].motion == 0 then
							s.tap(`Ability{slot}`)
							s.engine.run(kit[list][slot].duration + 0.3)
							t.equal(s.dummy("Parado").humanoid.Health, 100, kit[list][slot].clip)
						end
					end
				end
			end
		end)

		t.test(`{kitId}: usar tudo, no chão e voando, não deixa efeito preso`, function()
			for quality = 1, 3 do
				local s = boot(kitId)
				s.engine.player:SetAttribute("EffectsQuality", quality)
				s.place(CFrame.new(100, 3, 100))
				local peak = 0
				for pass = 1, 3 do
					if pass == 2 then
						s.awaken()
					elseif pass == 3 then
						s.tap("Flight")
						s.engine.run(0.5)
					end
					for slot = 1, 4 do
						s.tap(`Ability{slot}`)
						s.engine.run(2.5, function()
							local _, ribbons, parts = s.effects()
							peak = math.max(peak, ribbons)
							t.truthy(parts <= 70 and ribbons <= 90, "teto das reservas")
						end)
					end
				end
				t.truthy(peak > 4, `qualidade {quality}: quase nada apareceu ({peak} faixas)`)
				s.engine.run(Config.Meter.UltimateDuration)
				local running, ribbons, parts, lights = s.effects()
				t.equal(running, 0, `efeitos, qualidade {quality}`)
				t.equal(ribbons, 0, `faixas, qualidade {quality}`)
				t.equal(parts, 0, `peças, qualidade {quality}`)
				t.equal(lights, 0, `luzes, qualidade {quality}`)
			end
		end)

		t.test(`{kitId}: ser interrompido na carga não deixa o disparo sair`, function()
			for slot = 1, 4 do
				local attack = kit.ultimate[slot]
				local s = boot(kitId)
				s.awaken()
				s.place(CFrame.new(-14, 3, -24 + CASES[kitId].ultimate[slot][1]))
				s.engine.run(0.2)
				s.tap(`Ability{slot}`)
				s.engine.run(attack.hits[1].at - 0.1)
				s.me().humanoid.Health = 0
				s.engine.run(1.2)
				t.equal(s.dummy("Parado").humanoid.Health, 100, attack.clip)
				t.equal(s.effects(), 0, `{attack.clip}: efeitos`)
			end
		end)
	end

	t.test("Omega Roar: a segunda onda vai mais longe que a primeira, e também prende", function()
		local s = boot("UntamedFury")
		s.awaken()
		local target = s.dummy("Parado")
		s.place(CFrame.new(-14, 3, -24 + 12))
		s.engine.run(0.2)
		s.tap("Ability3")
		s.engine.run(0.9)
		t.near(target.humanoid.Health, 94, 0.01)
		t.equal(s.service.fighter(target).state, "Stunned")
	end)

	t.test("os números de rede dos golpes do primeiro personagem não mudaram", function()
		for number, name in {
			"M1_1",
			"M1_2",
			"M1_3",
			"M1_4",
			"M1Air_1",
			"M1Air_2",
			"M1Air_3",
			"Uppercut",
			"Downslam",
			"ImpactRush",
			"RisingStrike",
			"PhantomStep",
			"BlueBurst",
			"DragonImpact",
			"DivineCounter",
			"DivineCounterStrike",
			"LimitlessRush",
			"SupremeWave",
		} do
			local id = `InstinctiveWarrior.{name}`
			local attack = Kits.attackFromNumber(number)
			t.equal(attack and attack.id, id)
			t.equal(Kits.attackNumber(attack), number)
		end
	end)

	print("Fase 7: projéteis")

	t.test("o projétil desenhado passa onde o acerto está, e não atravessa parede", function()
		for _, case in { { "abilities", 4, 3 }, { "ultimate", 3, 5 } } do
			local kit = Kits.get("ProudPrince")
			local attack = kit[case[1]][case[2]]
			for _, wall in { false, true } do
				local s = boot("ProudPrince")
				s.engine.player:SetAttribute("EffectsQuality", 1)
				if case[1] == "ultimate" then
					s.awaken()
				end
				s.place(CFrame.new(100, 3, 100) * CFrame.Angles(0, math.rad(-90), 0)) -- olha para +X
				if wall then
					s.engine.wall = 112
				end
				s.engine.run(0.2)
				local camera = s.engine.workspace.CurrentCamera
				s.tap(`Ability{case[2]}`)
				local start, checked = s.engine.now, 0
				s.engine.run(attack.hits[case[3]].at + 0.05, function()
					local since = s.engine.now - start
					for index = 1, case[3] do
						local hit = attack.hits[index]
						local middle = hit.at + hit.active / 2
						if math.abs(since - middle) <= STEP * 0.6 then
							local far = 0
							for _, part in camera:GetChildren() do
								if part.Shape == Enum.PartType.Ball and part.Material == Enum.Material.Neon then
									far = math.max(far, part.CFrame.Position.X - 100)
								end
							end
							checked += 1
							if wall then
								t.truthy(far <= 12.01, `{attack.clip}: atravessou, {far}`)
							else
								local center, half = -hit.offset.Z, hit.size.Z / 2
								t.truthy(math.abs(far - center) <= half, `{attack.clip} trecho {index}: desenho a {far}, acerto em {center}`)
							end
						end
					end
				end)
				t.truthy(checked >= case[3] - 1, `{attack.clip}: {checked} conferidos`)
			end
		end
	end)
end
