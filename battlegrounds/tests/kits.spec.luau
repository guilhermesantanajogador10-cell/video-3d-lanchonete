--!nocheck
-- Fase 7: Príncipe Orgulhoso e Fúria Incontrolável. Alcance, combos, limites e limpeza
-- dos efeitos, com o servidor e o cliente de verdade ligados pelo simulador.
return function(shared, load, t, Engine)
	local Core = load(shared.Combat.CombatCore)
	local Kits = load(shared.Characters.Kits)
	local Clips = load(shared.Animation.Clips)
	local Config = load(shared.Config.Combat)
	local Hitbox = load(shared.Combat.Hitbox)
	local search = load({ __path = "tests/combos.luau" })(shared, load)
	local STEP = 1 / 60

	-- Teto de dano de um combo: 115% do melhor do primeiro personagem, na mesma classe.
	local MARGIN = 1.15
	local LIMIT = {}
	for _, mode in { "normal", "ultimate" } do
		LIMIT[mode] = search.best(Kits.get("InstinctiveWarrior"), mode).damage * MARGIN
	end

	-- Distância até o boneco parado (em z = -24) em que cada habilidade é usada.
	-- "damage" só onde nem todo acerto pega: um projétil passa pelo alvo uma vez.
	local CASES = {
		ProudPrince = {
			abilities = { { 10 }, { 30 }, { 9 }, { 50, damage = { 16, 16 } } },
			ultimate = { { 15 }, { 11 }, { 45, damage = { 17, 22 } }, { 60 } },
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

	-- Golpes que ficam no lugar e alcançam longe ou em volta: os que uma parede corta.
	local WALLED = { ProudPrince = 6, UntamedFury = 4 }
	-- Golpes em volta do corpo.
	local ROUND = {
		ProudPrince = { ultimate = { 2 } },
		UntamedFury = { abilities = { 3 }, ultimate = { 3, 4 } },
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
		function s.controller() return engine.client.require(controllers.EffectsController) end
		-- Mais um lutador em cena, só para desenhar: o servidor não o conhece.
		function s.extra(id, position)
			local model = engine.server.require(engine.serverTree.Rig.RigBuilder).build(id)
			model:SetAttribute("Kit", id)
			model.Parent = engine.workspace
			engine.setBody(model:FindFirstChild("HumanoidRootPart"), CFrame.new(position))
			engine.services.CollectionService:AddTag(model, "Fighter")
			return model
		end
		function s.cast(model, attack)
			engine.as("client", function() s.controller().scheduleCues(model, attack, engine.now) end)
		end
		-- Faixas acesas, com as duas pontas.
		function s.ribbons()
			local list = {}
			for _, beam in engine.workspace.CurrentCamera:FindFirstChild("AbilityStage"):GetChildren() do
				if beam:IsA("Beam") and beam.Enabled then
					table.insert(list, { beam = beam, from = beam.Attachment0.CFrame.Position, to = beam.Attachment1.CFrame.Position })
				end
			end
			return list
		end
		-- Peças de um formato que fazem parte de um efeito.
		function s.shapes(shape)
			local list = {}
			for _, part in engine.workspace.CurrentCamera:GetChildren() do
				if part:IsA("BasePart") and part.Shape == shape and part.Material == Enum.Material.Neon then
					table.insert(list, part)
				end
			end
			return list
		end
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

		t.test(`{kitId}: cada habilidade tem clipe do mesmo tamanho, com pose no primeiro e no último acerto`, function()
			for _, set in { kit.abilities, kit.ultimate } do
				for _, attack in set do
					local clip = Clips.clips[attack.clip]
					t.near(clip.length, attack.duration, 1e-6, attack.clip)
					for _, hit in { attack.hits[1], attack.hits[#attack.hits] } do
						local best = math.huge
						for _, key in clip.keys do
							best = math.min(best, math.abs(key.time - hit.at))
						end
						t.truthy(best <= STEP, `{attack.clip}: {best * 1000} ms fora do acerto`)
					end
				end
			end
		end)

		-- Quem chega pelo streaming ganha o corpo antes do atributo Kit, e troca de postura.
		t.test(`{kitId}: a transformação e a postura que se veem são as dele`, function()
			local s = boot(kitId)
			local PoseMath = s.engine.client.require(s.engine.client.shared.Animation.PoseMath)
			local clips = s.engine.client.require(s.engine.client.shared.Animation.Clips).clips
			local used, sample = {}, PoseMath.sample
			PoseMath.sample = function(clip, ...)
				used[clip] = true
				return sample(clip, ...)
			end
			s.awaken()
			s.engine.run(1.5)
			for _, name in { "Awaken", "UltimateIdle" } do
				t.truthy(used[clips[kitId .. name]], `{name} próprio`)
				t.truthy(not used[clips[name]], `{name} do primeiro personagem`)
			end
			for other in CASES do
				if other ~= kitId then
					s.engine.as("client", function() s.me().model:SetAttribute("Kit", other) end)
					table.clear(used)
					s.engine.run(0.2)
					t.truthy(used[clips[`{other}UltimateIdle`]] and not used[clips[`{kitId}UltimateIdle`]], "postura trocada")
				end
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
					local limit = LIMIT[if isUltimate then "ultimate" else "normal"]
					t.truthy(lost > 20 and lost <= limit, `o combo tirou {lost}, limite {limit}`)
				end)
			end
		end

		for mode, limit in LIMIT do
			t.test(`{kitId}: nenhum combo {mode} passa de 115% do melhor do Guerreiro Instintivo`, function()
				local best = search.best(kit, mode)
				print(string.format("        %.1f de %.1f em %.1fs: %s", best.damage, limit, best.time, table.concat(best.moves, ", ")))
				t.truthy(best.damage <= limit, `{best.damage}, limite {limit}`)
				t.truthy(best.damage > limit * 0.7, "fraco demais, ou a busca parou de achar")
			end)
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

		t.test(`{kitId}: parede corta tudo o que vai longe ou em volta`, function()
			local checked = 0
			for _, list in { "abilities", "ultimate" } do
				for slot, case in CASES[kitId][list] do
					local attack = kit[list][slot]
					if #attack.motion == 0 then
						for _, wall in { false, -18 } do
							local s = boot(kitId)
							if list == "ultimate" then
								s.awaken()
							end
							s.engine.wall = wall or nil
							s.place(CFrame.new(-14 - case[1], 3, -24) * CFrame.Angles(0, math.rad(-90), 0))
							s.engine.run(0.2)
							s.tap(`Ability{slot}`)
							s.engine.run(attack.duration + 0.3)
							t.equal(s.dummy("Parado").humanoid.Health < 100, not wall, `{attack.clip}, parede {wall}`)
						end
						checked += 1
					end
				end
			end
			t.equal(checked, WALLED[kitId], "golpes conferidos")
		end)

		-- Na diagonal, o canto da caixa vai além do círculo que se vê.
		t.test(`{kitId}: o golpe em volta acerta em círculo, também na diagonal`, function()
			local found = 0
			for list, set in { abilities = kit.abilities, ultimate = kit.ultimate } do
				for slot, attack in set do
					local hit = attack.hits[#attack.hits]
					local expectedRound = table.find(ROUND[kitId][list] or {}, slot) ~= nil
					for _, each in attack.hits do
						t.equal(each.round == true, expectedRound, attack.id)
					end
					if expectedRound then
						found += 1
						for _, case in { { 0.5, false }, { -0.5, true } } do
							local s = boot(kitId)
							if list == "ultimate" then
								s.awaken()
							end
							local facing = CFrame.new(-14, 3, -24) * CFrame.Angles(0, math.rad(45), 0)
							local far = hit.size.X / 2 + Hitbox.BODY_RADIUS + case[1]
							local center = Vector3.new(-14, 3, -24 + far)
							s.place(CFrame.new(center) * facing.Rotation * CFrame.new(-hit.offset))
							s.engine.run(0.2)
							s.tap(`Ability{slot}`)
							s.engine.run(attack.duration + 0.2)
							local lost = 100 - s.dummy("Parado").humanoid.Health
							t.equal(lost > 0, case[2], `{attack.clip} a {far} do centro`)
						end
					end
				end
			end
			t.truthy(found > 0)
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
							peak = math.max(peak, (select(2, s.effects())))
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
		t.near(target.humanoid.Health, 100 - Kits.get("UntamedFury").ultimate[3].hits[2].damage, 0.01)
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
								t.near(far, -hit.offset.Z, 3, `{attack.clip} trecho {index}`)
							end
						end
					end
				end)
				t.truthy(checked >= case[3] - 1, `{attack.clip}: {checked} conferidos`)
			end
		end
	end)

	print("Fase 7: ladeira")

	local GRADE = math.tan(math.rad(15))

	-- Ladeira de 15 graus que sobe para +X, a partir de dois studs à frente do jogador.
	local function slope(kitId, distance)
		local s = boot(kitId)
		s.engine.player:SetAttribute("EffectsQuality", 3)
		s.engine.cast = Engine.ramp(Vector3.new(102, 0, 100), Vector3.xAxis, GRADE)
		function s.floorAt(x) return math.max(0, (x - 102) * GRADE) end
		s.place(CFrame.new(100, 3, 100) * CFrame.Angles(0, math.rad(-90), 0))
		local target = s.dummy("Parado")
		s.engine.setBody(target.root, CFrame.new(100 + distance, 3 + s.floorAt(100 + distance), 100))
		s.engine.as("server", function()
			s.engine.server.require(s.engine.serverTree.Systems.MovementGuard).rebase(target)
		end)
		s.engine.run(0.3)
		t.near(target.root.Position.Y, 3 + s.floorAt(target.root.Position.X), 0.1, "em pé na ladeira")
		s.target = target
		return s
	end

	t.test("ladeira: o Purple Cannon a 40 studs acerta, e a esfera sobe com o piso até lá", function()
		local s = slope("ProudPrince", 40)
		local far, struckAt = 0, nil
		s.tap("Ability4")
		s.engine.run(1, function()
			if s.target.humanoid.Health < 100 then
				struckAt = struckAt or far
			end
			for _, ball in s.shapes(Enum.PartType.Ball) do
				local at = ball.CFrame.Position
				if not struckAt then
					far = math.max(far, at.X - 100)
				end
				t.truthy(at.Y >= s.floorAt(at.X) + 1.49, `a {at.X - 100} studs, a {at.Y - s.floorAt(at.X)} do piso`)
			end
		end)
		t.near(s.target.humanoid.Health, 84, 0.01)
		t.truthy(struckAt and math.abs(struckAt - 40) < 9, `acertou com a esfera a {struckAt}`)
	end)

	t.test("ladeira: a Bullet Storm a 30 studs acerta tudo, e cada risco chega ao alvo sem entrar no piso", function()
		local s = slope("ProudPrince", 30)
		local furthest = 0
		s.tap("Ability2")
		s.engine.run(1.5, function()
			for _, ribbon in s.ribbons() do
				if ribbon.beam.Color.Keypoints[1].Value ~= Color3.new(1, 1, 1) and ribbon.beam.CurveSize0 == 0 and ribbon.beam.Width1 > 1 then
					furthest = math.max(furthest, ribbon.to.X - 100)
					t.truthy(ribbon.to.Y >= s.floorAt(ribbon.to.X) + 1.49, `a {ribbon.to.X - 100} studs, enterrado`)
				end
			end
		end)
		t.truthy(s.target.humanoid.Health < 91, `tirou só {100 - s.target.humanoid.Health}`)
		t.truthy(furthest > 28, `os riscos param em {furthest}`)
	end)

	t.test("ladeira: o Blue Burst a 30 studs acerta, e o feixe não para no piso", function()
		local s = slope("InstinctiveWarrior", 30)
		local longest = 0
		s.tap("Ability4")
		s.engine.run(1.2, function()
			for _, beam in s.shapes(Enum.PartType.Cylinder) do
				longest = math.max(longest, beam.Size.X)
				local tip = (beam.CFrame * CFrame.new(beam.Size.X / 2, 0, 0)).Position
				local other = (beam.CFrame * CFrame.new(-beam.Size.X / 2, 0, 0)).Position
				local front = if tip.X > other.X then tip else other
				t.truthy(front.Y >= s.floorAt(front.X) + 1.4, "ponta enterrada")
			end
		end)
		t.truthy(s.target.humanoid.Health <= 86, `tirou {100 - s.target.humanoid.Health}`)
		t.truthy(longest > 27, `feixe de {longest}`)
	end)

	t.test("ladeira: parede no alto ainda corta o desenho", function()
		local s = slope("ProudPrince", 60)
		s.engine.wall = 125
		s.tap("Ability4")
		local far = 0
		s.engine.run(1, function()
			for _, ball in s.shapes(Enum.PartType.Ball) do
				far = math.max(far, ball.CFrame.Position.X)
			end
		end)
		t.truthy(far > 120 and far <= 125.01, `esfera até {far}`)
	end)

	-- Lugar marcado e coluna: no piso do alvo, acima ou abaixo de quem bate.
	t.test("Final Judgment aparece no piso: ladeira, degrau de 11 studs e buraco de 10", function()
		local flat = Vector3.xAxis
		for name, case in {
			ladeira = { cast = Engine.ramp(Vector3.new(102, 0, 100), flat, GRADE), stand = 3, floor = 13 * GRADE },
			degrau = { cast = Engine.ramp(Vector3.new(108, 11, 100), flat, 0), stand = 3, floor = 11 },
			buraco = { cast = Engine.ramp(Vector3.new(106, 10, 100), -flat, 0), stand = 13, floor = 0 },
		} do
			local s = boot("ProudPrince")
			s.awaken()
			s.engine.cast = case.cast
			s.place(CFrame.new(100, case.stand, 100) * CFrame.Angles(0, math.rad(-90), 0))
			s.engine.run(2) -- os riscos da transformação também sobem
			s.tap("Ability1")
			local threads, columns = 0, 0
			s.engine.run(1.2, function()
				for _, ribbon in s.ribbons() do
					if ribbon.to.Y - ribbon.from.Y > 8 then
						threads += 1
						t.near(ribbon.from.X, 115, 0.6, `{name}: fio`)
						t.near(ribbon.from.Y, case.floor, 0.5, `{name}: pé do fio`)
					end
				end
				for _, part in s.shapes(Enum.PartType.Cylinder) do
					if part.Size.X > 8 then
						columns += 1
						t.near(part.CFrame.Position.Y - part.Size.X / 2, case.floor, 0.6, `{name}: pé da coluna`)
					end
				end
			end)
			t.truthy(threads > 5 and columns > 5, `{name}: {threads} fios, {columns} colunas`)
		end
	end)

	t.test("Final Judgment: voando de cima, o centro segue a mira e a caixa continua em pé", function()
		for _, hit in Kits.get("ProudPrince").ultimate[1].hits do
			local root = CFrame.new(0, 40, 0) * CFrame.Angles(math.rad(-50), 0, 0)
			local tilted, frame = Hitbox.boxCFrame(root, hit.offset, true), Hitbox.frameOf(root, hit, true)
			t.near((tilted.Position - frame.Position).Magnitude, 0, 1e-3, "centro")
			t.truthy(tilted.UpVector.Y < 0.9 and frame.UpVector.Y > 0.9999, "em pé")
			for _, side in { -1, 1 } do
				local corner = frame.Position + Vector3.new(0, side, 1) * (hit.size / 2 - Vector3.one)
				t.truthy(Hitbox.touches(frame, hit, corner), "canto da coluna")
			end
			local corner = frame.Position + Vector3.new(0, 1, 1) * (hit.size / 2 - Vector3.one)
			local other = frame.Position + Vector3.new(0, -1, 1) * (hit.size / 2 - Vector3.one)
			t.truthy(
				not (Hitbox.capsuleOverlaps(tilted, hit.size, corner) and Hitbox.capsuleOverlaps(tilted, hit.size, other)),
				"a caixa inclinada não chegaria aos dois"
			)
		end
	end)

	t.test("Final Judgment: voando e mirando para baixo, o servidor acerta com a coluna em pé", function()
		local s = boot("ProudPrince")
		s.awaken()
		local camera, target = s.engine.workspace.CurrentCamera, s.dummy("Parado")
		s.place(CFrame.new(-14, 18, 0))
		s.tap("Flight")
		camera.CFrame = CFrame.Angles(math.rad(-50), 0, 0)
		s.engine.run(0.6)
		local root = s.me().root.CFrame
		local hit = Kits.get("ProudPrince").ultimate[1].hits[2]
		local tilted, frame = Hitbox.boxCFrame(root, hit.offset, true), Hitbox.frameOf(root, hit, true)
		t.truthy(tilted.UpVector.Y < 0.9, "mirando para baixo")
		local spot
		for _, side in { -11, 11 } do -- o lado em que só a caixa em pé alcança quem está no piso
			local at = Vector3.new(root.Position.X, 3, frame.Position.Z + side)
			if Hitbox.touches(frame, hit, at) and not Hitbox.capsuleOverlaps(tilted, hit.size, at) then
				spot = at
			end
		end
		t.truthy(spot, `há um lado assim, de {root.Position.Y}`)
		s.engine.setBody(target.root, CFrame.new(spot))
		s.engine.as("server", function()
			s.engine.server.require(s.engine.serverTree.Systems.MovementGuard).rebase(target)
		end)
		s.engine.run(0.3)
		s.tap("Ability1")
		s.engine.run(1.3)
		t.near(target.humanoid.Health, 87, 0.01)
	end)

	t.test("depuração: o que aparece na tecla H é o que o servidor usa", function()
		local s = boot("UntamedFury")
		s.awaken()
		s.place(CFrame.new(100, 3, 200))
		local input = s.engine.services.UserInputService.InputBegan
		s.engine.as("client", function() input:Fire({ KeyCode = Enum.KeyCode.H }, false) end)
		s.engine.run(0.1)
		local attack = Kits.get("UntamedFury").ultimate[4]
		s.tap("Ability4")
		s.engine.run(attack.hits[1].at + 0.05)
		local found = {}
		for _, part in s.engine.workspace.CurrentCamera:GetChildren() do
			if part:IsA("BasePart") and part.Material == Enum.Material.ForceField then
				found[part.Shape.Name] = part
			end
		end
		local hit, box, disc = attack.hits[1], found.Block, found.Cylinder
		t.truthy(box and disc, "caixa e cilindro")
		t.equal(box.Size, hit.size)
		t.near(disc.Size.Y, hit.size.X, 1e-3, "diâmetro")
		t.near(math.abs(disc.CFrame.RightVector.Y), 1, 1e-3, "em pé")
		t.near((disc.CFrame.Position - s.me().root.Position).Magnitude, 0, 0.5, "centro")
	end)

	print("Fase 7: reservas, luz e som")

	t.test("dez lutadores ao mesmo tempo: Volley, Roar e Verdict aparecem em todos, e tudo volta", function()
		local s = boot("ProudPrince")
		s.engine.player:SetAttribute("EffectsQuality", 3)
		s.place(CFrame.new(100, 3, 100))
		local prince, fury = Kits.get("ProudPrince"), Kits.get("UntamedFury")
		local casters = {}
		for index = 1, 10 do
			local kind = index % 3
			local attack = if kind == 0 then fury.ultimate[3] elseif kind == 1 then prince.abilities[2] else prince.ultimate[1]
			local position = Vector3.new(100 + (index % 5 - 2) * 40, 3, if index > 5 then 60 else 20)
			local model = s.extra(if kind == 0 then "UntamedFury" else "ProudPrince", position)
			s.engine.as("client", function() model:SetAttribute("UltimateEnds", 1e9) end)
			table.insert(casters, { model = model, kind = kind, attack = attack, position = position, seen = 0 })
		end
		s.engine.run(0.2)
		for _, caster in casters do
			s.cast(caster.model, caster.attack)
		end
		local most, frame = 0, 0
		s.engine.run(1.3, function()
			frame += 1
			if frame % 2 == 0 then -- pancadaria em volta: estilhaços e anéis disputam as faixas
				s.engine.as("client", function()
					s.controller().impact(casters[frame % 10 + 1].model, casters[(frame + 1) % 10 + 1].model, nil, "Knockdown", false)
				end)
			end
			local _, ribbons, parts = s.effects()
			most = math.max(most, ribbons)
			t.truthy(ribbons <= 90 and parts <= 70, `{ribbons} faixas, {parts} peças`)
			local list = s.ribbons()
			for _, caster in casters do
				local shown = false
				for _, ribbon in list do
					local away = ribbon.from - caster.position
					if caster.kind == 1 then -- risco que sai da mão
						shown = shown or (away.Magnitude < 36 and ribbon.beam.CurveSize0 == 0 and ribbon.beam.Width1 > 1.1 and math.abs(away.X) < 1.5)
					elseif caster.kind == 0 then -- anel deitado na altura da boca
						shown = shown
							or (math.abs(away.Y - 1.6) < 0.01 and math.abs(ribbon.to.Y - ribbon.from.Y) < 0.01 and away.Magnitude < 15.5 and ribbon.beam.CurveSize0 > 0)
					elseif caster.kind == 2 then -- fio em pé sobre o lugar marcado
						shown = shown or (ribbon.to.Y - ribbon.from.Y > 20 and math.abs(away.X) < 1)
					end
				end
				caster.seen += if shown then 1 else 0
			end
		end)
		t.truthy(most >= 66, `as faixas nem encheram ({most})`)
		-- Quadros em que cada um aparece; sem a reserva de faixas, o Volley falta em muitos.
		local LEAST = { [0] = 32, [1] = 40, [2] = 22 }
		for index, caster in casters do
			t.truthy(caster.seen >= LEAST[caster.kind], `{caster.attack.clip} do lutador {index}: visto em {caster.seen} quadros`)
		end
		for _, caster in casters do
			s.engine.services.CollectionService:RemoveTag(caster.model, "Fighter")
		end
		s.engine.run(1.5)
		local running, ribbons, parts, lights = s.effects()
		t.equal(running + ribbons + parts + lights, 0, "sobrou efeito")
	end)

	t.test("Bullet Storm: avisa por 0,38 s, e risco branco só no último tiro", function()
		local s = boot("ProudPrince")
		s.engine.player:SetAttribute("EffectsQuality", 3)
		s.place(CFrame.new(100, 3, 200))
		local hits = Kits.get("ProudPrince").abilities[2].hits
		t.near(hits[1].at, 0.38, 1e-6)
		for index, hit in hits do
			local isShot = false
			for _, key in Clips.clips.BulletStorm.keys do
				isShot = isShot or math.abs(key.time - hit.at) < 1e-6
			end
			t.truthy(isShot, `o braço não solta o tiro {index} na hora`)
		end
		s.tap("Ability2")
		local start, early, late = s.engine.now, 0, 0
		s.engine.run(1.4, function()
			for _, ribbon in s.ribbons() do
				if ribbon.beam.Color.Keypoints[1].Value == Color3.new(1, 1, 1) then
					if s.engine.now - start < hits[#hits].at - STEP then
						early += 1
					else
						late += 1
					end
				end
			end
		end)
		t.equal(early, 0, "branco antes do último tiro")
		t.truthy(late > 0, "o último tiro")
	end)

	t.test("Emerald Burst: uma frente só, que avança sem recomeçar", function()
		local s = boot("UntamedFury")
		s.place(CFrame.new(100, 3, 200))
		s.tap("Ability4")
		local hits = Kits.get("UntamedFury").abilities[4].hits
		s.engine.run(hits[1].at - 0.05)
		local far, seen = 0, 0
		s.engine.run(hits[#hits].at - hits[1].at, function()
			local balls = s.shapes(Enum.PartType.Ball)
			t.truthy(#balls <= 1, `{#balls} bolas`)
			if balls[1] then
				seen += 1
				local now = 200 - balls[1].CFrame.Position.Z
				t.truthy(now >= far - 0.3, `voltou de {far} para {now}`)
				far = math.max(far, now)
			end
		end)
		t.truthy(seen > 15 and far > 15, `{seen} quadros, até {far}`)
	end)

	t.test("com os clarões desligados não há luz, e o miolo das bolas não é branco", function()
		for _, isOn in { true, false } do
			for _, case in { { "ProudPrince", "abilities", 4 }, { "ProudPrince", "ultimate", 2 }, { "ProudPrince", "ultimate", 3 }, { "UntamedFury", "ultimate", 2 } } do
				local s = boot(case[1])
				s.engine.player:SetAttribute("EffectsQuality", 3)
				s.engine.player:SetAttribute("ImpactFrames", isOn)
				if case[2] == "ultimate" then
					s.awaken()
				end
				s.place(CFrame.new(100, 3, 200))
				s.engine.run(1)
				s.tap(`Ability{case[3]}`)
				local attack = Kits.get(case[1])[case[2]][case[3]]
				local lights, white, balls = 0, 0, 0
				s.engine.run(attack.duration + 0.3, function()
					lights = math.max(lights, (select(4, s.effects())))
					local list = s.shapes(Enum.PartType.Ball)
					balls = math.max(balls, #list)
					local solid = 0
					for _, ball in list do
						white += if ball.Color == Color3.new(1, 1, 1) then 1 else 0
						solid += if ball.Transparency < 0.5 then 1 else 0
					end
					if not isOn and #list == 2 then -- casca e miolo: só a casca pode ser mais firme
						t.truthy(solid <= 1, `{attack.clip}: miolo firme`)
					end
				end)
				t.truthy(balls >= 2, `{attack.clip}: {balls} bolas`)
				t.equal(lights > 0, isOn, `{attack.clip}: luzes`)
				t.equal(white > 0, isOn, `{attack.clip}: branco`)
			end
		end
	end)

	t.test("Destruction Sphere: 1,95 s exposto, e a explosão desenhada não passa do acerto", function()
		local attack = Kits.get("ProudPrince").ultimate[3]
		local last = attack.hits[#attack.hits]
		t.near(attack.duration, 1.95, 1e-6)
		t.equal(last.size.X, 18)
		local s = boot("ProudPrince")
		s.awaken()
		s.place(CFrame.new(100, 3, 200))
		s.tap("Ability3")
		s.engine.run(last.at + 0.02)
		local widest = 0
		s.engine.run(0.5, function()
			for _, ball in s.shapes(Enum.PartType.Ball) do
				widest = math.max(widest, ball.Size.X / 2 + math.abs(ball.CFrame.Position.X - 100))
			end
		end)
		t.truthy(widest > 6 and widest <= last.size.X / 2 + Hitbox.BODY_RADIUS, `bola até {widest}`)
	end)

	t.test("som: oito vozes sustentadas; a parada vem primeiro, e a do jogador por último", function()
		local s = boot("ProudPrince", { pack = true })
		local sounds = s.engine.client.require(s.engine.clientTree.SoundPlayer)
		local voices = s.engine.workspace.CurrentCamera:FindFirstChild("SoundStage"):GetChildren()
		local function playing()
			local set, count = {}, 0
			for index = 13, #voices do
				local sound = voices[index]:FindFirstChild("Sound")
				if sound.IsPlaying then
					set[sound], count = true, count + 1
				end
			end
			return set, count
		end
		local function play(owner) s.engine.as("client", function() sounds.play("Charge", Vector3.zero, owner) end) end
		play(s.me().model)
		local mine = next((playing()))
		local others = {}
		for index = 1, 7 do
			others[index] = s.extra("ProudPrince", Vector3.new(index * 10, 3, 0))
			play(others[index])
		end
		local before, count = playing()
		t.equal(count, 8, "oito ao mesmo tempo")
		s.engine.as("client", function() sounds.stop(others[3]) end)
		play(s.extra("ProudPrince", Vector3.new(90, 3, 0)))
		local after
		after, count = playing()
		t.equal(count, 8, "usou a parada")
		for sound in before do
			t.truthy(after[sound])
		end
		table.clear(s.engine.played)
		for index = 1, 20 do
			play(s.extra("ProudPrince", Vector3.new(index * 10, 3, 30)))
		end
		t.truthy(mine.IsPlaying, "o meu ainda toca")
		local used = {}
		for _, entry in s.engine.played do
			t.truthy(entry.sound ~= mine, "tomaram a voz do jogador")
			used[entry.sound] = true
		end
		local kinds = 0
		for _ in used do
			kinds += 1
		end
		t.equal(kinds, 7, "reveza entre as outras")
	end)

	t.test("quem sai no meio do golpe leva o efeito e o som, e quem volta não o retoma", function()
		local s = boot("ProudPrince", { pack = true })
		local kit = Kits.get("ProudPrince")
		s.place(CFrame.new(100, 3, 100))
		s.engine.run(1)
		local tags = s.engine.services.CollectionService
		local model = s.extra("ProudPrince", Vector3.new(100, 3, 60))
		s.cast(model, kit.ultimate[4])
		s.engine.run(0.4)
		t.truthy(s.effects() > 0, "carregando")
		tags:RemoveTag(model, "Fighter")
		local voices = s.engine.workspace.CurrentCamera:FindFirstChild("SoundStage"):GetChildren()
		for index = 13, #voices do
			t.truthy(not voices[index]:FindFirstChild("Sound").IsPlaying, "som preso")
		end
		table.clear(s.engine.played)
		s.engine.run(0.35)
		t.equal(s.effects(), 0, "efeito preso")
		tags:AddTag(model, "Fighter")
		s.cast(model, kit.abilities[1])
		s.engine.run(2)
		for _, entry in s.engine.played do
			local region = s.engine.client.require(s.engine.clientTree.SoundPack).GreatBeam[1]
			t.truthy(math.abs(entry.region.Min - region[1]) > 1e-3, "o raio antigo saiu depois da volta")
		end
		-- Sair depois de destruído, e sair duas vezes, não dá erro.
		model:Destroy()
		tags:RemoveTag(model, "Fighter")
		tags:RemoveTag(model, "Fighter")
		s.engine.run(1)
		t.equal(s.effects(), 0)
	end)
end
