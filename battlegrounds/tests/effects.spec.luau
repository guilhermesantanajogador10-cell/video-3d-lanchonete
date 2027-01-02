--!nocheck
-- Fase 4: som, efeitos de tela, impactos, velocidade e cinemática. O simulador não
-- vê nem ouve nada; aqui se confere o momento, a limpeza e os limites.
return function(shared, load, t, Engine)
	local Kits = load(shared.Characters.Kits)
	local Clips = load(shared.Animation.Clips)
	local PACK = "rbxassetid://123"

	local function boot(options)
		options = options or {}
		local engine = Engine.new(options)
		if options.pack then
			engine.client.require(engine.client.shared.Config.Audio).PackId = PACK
		end
		engine.start()
		engine.player:SetAttribute("EffectsQuality", 3) -- no toque o padrão é 2
		for name, value in options.attributes or {} do
			engine.player:SetAttribute(name, value)
		end
		engine.run(1)
		local controllers = engine.clientTree.Controllers
		local s = { engine = engine, camera = engine.workspace.CurrentCamera }
		s.service = engine.server.require(engine.serverTree.Systems.CombatService)
		s.guard = engine.server.require(engine.serverTree.Systems.MovementGuard)
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		s.pack = engine.client.require(engine.clientTree.SoundPack)
		s.effects = engine.client.require(controllers.EffectsController)
		s.usage = engine.client.require(controllers.AbilityEffects).usage
		s.tint = s.camera:FindFirstChild("ImpactFrame")
		s.bars = engine.player.PlayerGui:FindFirstChild("Cinematic")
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
			s.guard.rebase(s.me())
			engine.run(0.2)
		end
		function s.tap(name)
			engine.press(name, true)
			engine.press(name, false)
		end
		function s.awaken()
			engine.as("server", function() s.service.fillMeter(s.me()) end)
			engine.run(0.2)
			s.tap("Ultimate")
		end
		function s.hit(reaction, blocked, attacker, victim)
			engine.as("client", function()
				s.effects.impact(attacker or s.me().model, victim or s.dummy("Parado").model, nil, reaction, blocked == true)
			end)
		end
		-- O som foi tocado a partir de um trecho com este nome?
		function s.isFrom(entry, name)
			for _, region in s.pack[name] do
				if entry.region and math.abs(entry.region.Min - region[1]) < 1e-3 then
					return true
				end
			end
			return false
		end
		function s.playing(name)
			local count = 0
			local seen = {}
			for index = #engine.played, 1, -1 do
				local entry = engine.played[index]
				if not seen[entry.sound] then -- só vale o último uso de cada voz
					seen[entry.sound] = true
					count += if entry.sound.IsPlaying and s.isFrom(entry, name) then 1 else 0
				end
			end
			return count
		end
		-- Vezes em que o clarão acendeu enquanto o tempo passa.
		function s.flashes(seconds, each)
			local count, lit = 0, false
			engine.run(seconds, function()
				if each then
					each()
				end
				local now = s.tint.Enabled and s.tint.Saturation == -1
				count += if now and not lit then 1 else 0
				lit = now
			end)
			return count
		end
		return s
	end

	print("Efeitos e som")

	t.test("pacote de sons: trechos em ordem, separados, e um para cada marcador", function()
		local s = boot()
		local all = {}
		for name, variants in s.pack do
			for _, region in variants do
				t.truthy(region[2] > region[1], name)
				table.insert(all, region)
			end
		end
		table.sort(all, function(a, b) return a[1] < b[1] end)
		for index = 2, #all do
			t.truthy(all[index][1] - all[index - 1][2] > 0.1, `trecho {index} encosta no anterior`)
		end
		for _, kit in Kits.all() do
			for _, set in { kit.abilities, kit.ultimate, kit.basics.chain, kit.basics.air } do
				for _, attack in set do
					for _, cue in attack.cues do
						t.truthy(s.pack[cue.cue] or cue.cue == "Gather", `{attack.id}: {cue.cue} sem som`)
					end
				end
			end
		end
	end)

	t.test("som da carga e do raio cabem no tempo da habilidade", function()
		local s = boot()
		local function length(name) return s.pack[name][1][2] - s.pack[name][1][1] end
		local kit = Kits.get("InstinctiveWarrior")
		local burst, supreme = kit.abilities[4], kit.ultimate[4]
		for _, case in { { burst, "Charge", "Beam" }, { supreme, "GreatCharge", "GreatBeam" } } do
			local hits = case[1].hits
			t.near(length(case[2]), hits[1].at, 0.03, case[2])
			local shown = hits[#hits].at + hits[#hits].active - hits[1].at
			t.truthy(length(case[3]) >= shown - 0.05 and length(case[3]) <= shown + 0.2, case[3])
		end
	end)

	t.test("com o pacote, cada som toca o próprio trecho; sem ele, entra a reserva", function()
		local s = boot({ pack = true })
		s.tap("Basic")
		s.engine.run(0.2)
		local last = s.engine.played[#s.engine.played]
		t.equal(last.id, PACK)
		t.truthy(last.sound.PlaybackRegionsEnabled, "sem isto o arquivo inteiro tocaria")
		t.truthy(s.isFrom(last, "Swing"))

		s = boot()
		s.tap("Basic")
		s.engine.run(0.2)
		last = s.engine.played[#s.engine.played]
		t.truthy(last.id:find("^rbxasset://"), last.id)
		t.equal(last.region, nil)
	end)

	t.test("a carga dá lugar ao raio, e ser interrompido cala o som", function()
		local s = boot({ pack = true })
		s.place(CFrame.new(100, 3, 100))
		s.tap("Ability4")
		s.engine.run(0.3)
		t.equal(s.playing("Charge"), 1)
		s.engine.run(0.3)
		t.equal(s.playing("Charge"), 0, "carga")
		t.equal(s.playing("Beam"), 1, "raio")
		s.me().humanoid.Health = 0
		s.engine.run(0.1)
		t.equal(s.playing("Beam"), 0, "interrompido")
	end)

	t.test("muitos acertos não roubam a voz do raio grande", function()
		local s = boot({ pack = true })
		s.awaken()
		s.place(CFrame.new(-14, 3, -4))
		s.tap("Ability4")
		s.engine.run(1.5)
		t.equal(s.playing("GreatBeam"), 1)
	end)

	t.test("impact frame: só em acerto forte do qual o jogador participa", function()
		local s = boot()
		t.equal(s.flashes(0.3, nil), 0)
		s.hit("Flinch")
		t.equal(s.flashes(0.3), 0, "golpe leve")
		s.hit("Knockdown", true)
		t.equal(s.flashes(0.3), 0, "bloqueado")
		s.hit("Knockdown", false, s.dummy("Atacando").model)
		t.equal(s.flashes(0.3), 0, "briga dos outros")
		s.hit("Knockdown")
		t.equal(s.flashes(0.3), 1, "acertou")
		t.equal(s.tint.Enabled, false, "apaga sozinho")
		s.engine.run(0.5)
		s.hit("Launch", false, s.dummy("Atacando").model, s.me().model)
		t.equal(s.flashes(0.3), 1, "foi atingido")
	end)

	-- Acertos em sequência: quantas vezes a tela e o corpo da vítima acendem, e o
	-- maior número de clarões dentro de um segundo. No golpe forte os dois acendem
	-- juntos, com um quadro de diferença: isso é um clarão só.
	local function rapidHits(s, reaction)
		local body = s.camera:FindFirstChild("HitFlash")
		local nextHit, lit, bodies, times = s.engine.now, false, 0, {}
		local wasBright = false
		s.engine.run(4, function()
			if s.engine.now >= nextHit then
				nextHit += 0.13
				s.hit(reaction)
			end
			local isBright = body.Enabled or (s.tint.Enabled and s.tint.Saturation == -1)
			if isBright and not wasBright then
				table.insert(times, s.engine.now)
			end
			bodies += if body.Enabled and not lit then 1 else 0
			lit, wasBright = body.Enabled, isBright
		end)
		local worst = 0
		for first, start in times do
			local count = 0
			for index = first, #times do
				count += if times[index] - start < 1 then 1 else 0
			end
			worst = math.max(worst, count)
		end
		return bodies, worst
	end

	t.test("sequência de acertos não pisca mais de três vezes por segundo, e dá para desligar", function()
		for _, reaction in { "Flinch", "Knockdown" } do
			local bodies, worst = rapidHits(boot(), reaction)
			t.truthy(bodies >= 3, `{reaction}: o corpo ainda acende ({bodies})`)
			t.truthy(worst >= 2 and worst <= 3, `{reaction}: {worst} em um segundo`)
			bodies, worst = rapidHits(boot({ attributes = { ImpactFrames = false } }), reaction)
			t.equal(bodies + worst, 0, `{reaction}, desligado`)
		end
	end)

	t.test("o clarão do contra-ataque não engole o do próximo golpe", function()
		local s = boot()
		s.engine.as("client", function() s.effects.counter(s.me().model, s.dummy("Parado").model) end)
		t.equal(s.flashes(3), 1)
		s.hit("Knockdown")
		t.equal(s.flashes(0.3), 1)
	end)

	t.test("rastro dura o golpe inteiro, também nas sequências rápidas", function()
		local s = boot()
		s.place(CFrame.new(100, 3, 100))
		local attack = Kits.get("InstinctiveWarrior").abilities[1]
		local expected, ends = 0, 0
		for _, cue in attack.cues do
			if cue.cue:find("Swing") then
				expected += cue.at + 0.17 - math.max(ends, cue.at)
				ends = cue.at + 0.17
			end
		end
		s.tap("Ability1")
		local arm = s.me().model:FindFirstChild("Right Arm")
		local lit, last = 0, s.engine.now
		s.engine.run(1.5, function()
			local trail = arm:FindFirstChild("SwingTrail")
			lit += if trail and trail.Enabled then s.engine.now - last else 0
			last = s.engine.now
		end)
		t.near(lit, expected, 0.08)
	end)

	t.test("carga vista com atraso de rede acaba junto com a saída do raio", function()
		for _, left in { 0.05, 0.4 } do
			local s = boot()
			local effects = s.engine.client.require(s.engine.clientTree.Controllers.AbilityEffects)
			local attack = Kits.get("InstinctiveWarrior").abilities[4]
			local model = s.dummy("Parado").model
			s.engine.as("client", function()
				effects.play("Charge", {
					model = model,
					root = model:FindFirstChild("HumanoidRootPart"),
					attack = attack,
					startedAt = s.engine.workspace:GetServerTimeNow() + left - attack.hits[1].at,
					color = Color3.new(1, 1, 1),
					quality = 3,
					alive = function() return true end,
				})
			end)
			s.engine.run(0.15)
			t.equal(select(3, s.usage()), if left < 0.15 then 0 else 2, `faltando {left} s`)
		end
	end)

	t.test("a aura da Ultimate não fica no corpo derrotado", function()
		local s = boot()
		s.awaken()
		s.engine.run(2)
		t.equal(select(2, s.usage()), 2, "arcos")
		s.me().humanoid.Health = 0
		s.engine.run(0.6)
		t.equal(select(2, s.usage()), 0)
	end)

	t.test("lutador que volta pelo streaming traz o rastro certo", function()
		local s = boot()
		local tags = s.engine.services.CollectionService
		local function restream(model)
			s.engine.as("client", function()
				tags:RemoveTag(model, "Fighter")
				tags:AddTag(model, "Fighter")
			end)
			s.engine.run(0.1)
			return model:FindFirstChild("Right Arm"):FindFirstChild("FlightTrail")
		end
		local flying = s.dummy("Voando").model
		flying:FindFirstChild("Right Arm"):FindFirstChild("FlightTrail"):Destroy()
		t.truthy(restream(flying), "voando")
		local standing = s.dummy("Parado").model
		s.engine.as("client", function() s.effects.flight(standing, true) end)
		t.equal(restream(standing), nil, "já tinha pousado")
	end)

	t.test("o zoom volta exatamente ao normal, e o laço por quadro acaba", function()
		local s = boot()
		local listeners = #s.engine.preRender.listeners
		s.hit("Knockdown")
		s.engine.run(0.05)
		t.truthy(s.camera.FieldOfView < 69, "aproximou")
		s.engine.run(2)
		t.equal(s.camera.FieldOfView, 70)
		t.equal(#s.engine.preRender.listeners, listeners)
	end)

	t.test("ShakeScale em zero também desliga o zoom", function()
		local s = boot({ attributes = { ShakeScale = 0 } })
		local most = 0
		s.hit("Knockdown")
		s.engine.run(0.5, function() most = math.max(most, math.abs(s.camera.FieldOfView - 70)) end)
		t.equal(most, 0)
	end)

	t.test("corpo cravado quebra o chão, e os pedaços voltam para a reserva", function()
		local s = boot()
		s.hit("Knockdown")
		local _, _, parts = s.usage()
		t.equal(parts, 0, "só o downslam quebra o chão")
		s.hit("Slam")
		_, _, parts = s.usage()
		t.equal(parts, 8)
		s.engine.run(1)
		local running, ribbons, left, lights = s.usage()
		t.equal(running + ribbons + left + lights, 0)
	end)

	t.test("luzes: três novas por segundo; nenhuma na qualidade baixa nem com os clarões desligados", function()
		local s = boot()
		local lit, before = {}, 0
		for step = 1, 90 do
			if step % 3 == 0 then
				s.hit("Knockdown", false, s.dummy(if step % 2 == 0 then "Atacando" else "Bloqueando").model)
			end
			local now = select(4, s.usage())
			for _ = before + 1, now do
				table.insert(lit, s.engine.now)
			end
			before = now
			s.engine.run(1 / 60)
			before = math.min(before, select(4, s.usage()))
		end
		t.truthy(#lit >= 3, `{#lit} luzes`)
		for index = 4, #lit do
			t.truthy(lit[index] - lit[index - 3] > 1, "quatro luzes em um segundo")
		end
		for _, attributes in { { EffectsQuality = 1 }, { ImpactFrames = false } } do
			s = boot({ attributes = attributes })
			s.hit("Knockdown")
			t.equal(select(4, s.usage()), 0)
		end
	end)

	local function fly(s)
		s.tap("Flight")
		s.engine.run(0.5)
		s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
		s.engine.run(1)
	end

	t.test("voo rápido abre a visão, traz vento e linhas; parado, tudo some", function()
		local s = boot({ pack = true })
		fly(s)
		t.truthy(s.camera.FieldOfView > 75, `visão {s.camera.FieldOfView}`)
		local wind = s.me().root:FindFirstChild("Wind")
		t.truthy(wind and wind.Looped and wind.Volume > 0.2, "vento")
		t.truthy(select(2, s.usage()) > 0, "linhas")
		s.me().humanoid.MoveDirection = Vector3.zero
		s.engine.run(3)
		t.equal(s.camera.FieldOfView, 70)
		t.equal(wind.Volume, 0)
		t.equal(select(2, s.usage()), 0)
		s.tap("Flight")
		s.engine.run(0.1)
		t.equal(s.me().root:FindFirstChild("Wind"), nil, "vento depois do voo")
	end)

	t.test("rastro de voo existe só durante o voo, também no boneco voador", function()
		local s = boot()
		local arm = s.me().model:FindFirstChild("Right Arm")
		t.equal(arm:FindFirstChild("FlightTrail"), nil)
		t.truthy(s.dummy("Voando").model:FindFirstChild("Right Arm"):FindFirstChild("FlightTrail"))
		fly(s)
		t.truthy(arm:FindFirstChild("FlightTrail"))
		s.tap("Flight")
		s.engine.run(0.1)
		t.equal(arm:FindFirstChild("FlightTrail"), nil)
	end)

	t.test("morrer ou renascer voando desliga o vento e a visão aberta", function()
		local s = boot({ pack = true })
		local listeners = #s.engine.preRender.listeners
		fly(s)
		s.engine.as("server", function() s.engine.player:LoadCharacterAsync() end)
		s.engine.run(2)
		t.equal(s.camera.FieldOfView, 70)
		t.equal(#s.engine.preRender.listeners, listeners)
		t.equal(s.me().root:FindFirstChild("Wind"), nil)
	end)

	t.test("cinemática: aproxima, abre com clarão e termina sozinha", function()
		local s = boot()
		s.awaken()
		t.equal(s.flashes(0.33), 0)
		t.truthy(s.bars.Enabled, "faixas")
		t.truthy(s.camera.FieldOfView < 57, `aproximou: {s.camera.FieldOfView}`)
		t.equal(s.flashes(0.3), 1, "abertura")
		t.truthy(s.camera.FieldOfView > 71, "abriu")
		s.engine.run(1)
		t.equal(s.bars.Enabled, false)
		t.equal(s.camera.FieldOfView, 70)
	end)

	t.test("a cinemática não prende o jogador: agir funciona e a encerra", function()
		for _, action in { "Ability1", "Dash", "Basic" } do
			local s = boot()
			s.awaken()
			s.engine.run(0.1)
			t.truthy(s.bars.Enabled)
			s.tap(action)
			t.equal(s.bars.Enabled, false, action)
			local state = s.engine.client.require(s.engine.clientTree.Controllers.CombatController).fighter().state
			t.equal(state, if action == "Dash" then "Dashing" else "Attacking", action)
		end
	end)

	t.test("ser atingido encerra a cinemática; acertar alguém não dobra o clarão", function()
		local s = boot()
		s.awaken()
		s.engine.run(0.3)
		s.hit("Flinch", false, s.dummy("Atacando").model, s.me().model)
		t.equal(s.bars.Enabled, false)
		t.equal(s.flashes(1), 0, "sem abertura depois de atingido")

		s = boot()
		s.awaken()
		s.engine.run(0.3)
		s.hit("Knockdown")
		t.truthy(s.bars.Enabled)
		t.equal(s.flashes(0.45), 1)
	end)

	t.test("encerrar a cinemática no meio não faz a visão saltar", function()
		local s = boot()
		s.awaken()
		s.engine.run(0.33)
		local before = s.camera.FieldOfView
		t.truthy(before < 57)
		s.tap("Basic")
		s.engine.run(1 / 60)
		t.near(s.camera.FieldOfView, before, 4)
		s.engine.run(2)
		t.equal(s.camera.FieldOfView, 70)
	end)

	t.test("cinemática é só de quem se transforma", function()
		local s = boot()
		s.engine.as("client", function() s.effects.awaken(s.dummy("Parado").model) end)
		t.equal(s.bars.Enabled, false)
	end)

	t.test("poses próprias: parado na Ultimate e atingido no ar", function()
		local s = boot()
		local PoseMath = s.engine.client.require(s.engine.client.shared.Animation.PoseMath)
		local clips = s.engine.client.require(s.engine.client.shared.Animation.Clips).clips
		local used, sample = {}, PoseMath.sample
		PoseMath.sample = function(clip, ...)
			used[clip] = true
			return sample(clip, ...)
		end
		s.engine.run(0.1)
		t.truthy(used[clips.Idle] and not used[clips.UltimateIdle])
		s.awaken()
		s.engine.run(1.5)
		t.truthy(used[clips.UltimateIdle], "postura da Ultimate")

		local animation = s.engine.client.require(s.engine.clientTree.Controllers.AnimationController)
		local function hitOn(name)
			table.clear(used)
			s.engine.as("client", function()
				animation.playHit(s.me().model, s.dummy(name).model, "Flinch", false, 1)
			end)
			s.engine.run(0.2)
			return used[clips.AirHitLeft] or used[clips.AirHitRight], used[clips.HitLeft] or used[clips.HitRight]
		end
		local air, ground = hitOn("Voando")
		t.truthy(air and not ground, "no ar")
		s.engine.run(0.5) -- o clipe do primeiro boneco acaba
		air, ground = hitOn("Parado")
		t.truthy(ground and not air, "no chão")
	end)

	t.test("pose da Ultimate repete sem emenda", function()
		local keys = Clips.clips.UltimateIdle.keys
		for channel, value in keys[1].pose do
			t.near(keys[#keys].pose[channel], value, 1e-9, `canal {channel}`)
		end
	end)
end
