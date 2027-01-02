--!nocheck
-- Fase 5: HUD, menu, preferências e troca de personagem. O simulador não desenha; aqui
-- se confere o que a tela diz, o que ela bloqueia e o que fica guardado.
return function(shared, load, t, Engine)
	local Roster = load(shared.Characters.Roster)
	local Preferences = load(shared.Interface.Preferences)

	local function boot(options)
		local engine = Engine.new(options)
		if options and options.prepare then
			options.prepare(engine)
		end
		engine.start()
		engine.run(1)
		local s = { engine = engine }
		local controllers = engine.clientTree.Controllers
		s.service = engine.server.require(engine.serverTree.Systems.CombatService)
		s.menu = engine.client.require(controllers.Menu)
		s.settings = engine.client.require(engine.clientTree.Settings)
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local combat = engine.client.require(controllers.CombatController)
		function s.me() return registry.fromPlayer(engine.player) end
		function s.server() return s.service.fighter(s.me()) end
		function s.client() return combat.fighter() end
		function s.gui(name) return engine.player.PlayerGui:FindFirstChild(name) end
		function s.find(gui, name)
			for _, item in s.gui(gui):GetDescendants() do
				if item.Name == name then
					return item
				end
			end
		end
		function s.click(name, gui)
			local item = s.find(gui or "Menu", name) or error(`botão {name} não existe`)
			engine.as("client", function() item.Activated:Fire() end)
		end
		function s.tap(name)
			engine.press(name, true)
			engine.press(name, false)
		end
		function s.set(change)
			engine.as("client", function() s.settings.set(change) end)
		end
		function s.send(value)
			local remote = engine.client.require(engine.client.shared.Network.Net).get("Settings")
			engine.as("client", function() remote:FireServer(value) end)
			engine.run(0.1)
		end
		function s.leave()
			engine.as("server", function() engine.players.PlayerRemoving:Fire(engine.player) end)
			engine.run(0.1)
		end
		function s.respawn()
			engine.as("server", function() engine.player:LoadCharacterAsync() end)
			engine.run(0.5)
		end
		return s
	end

	-- Um personagem que está no Roster e ainda não tem kit, dos dois lados.
	local function withoutPrince(engine)
		for _, side in { engine.server, engine.client } do
			local Kits = side.require(side.shared.Characters.Kits)
			local has = Kits.has
			Kits.has = function(id) return id ~= "ProudPrince" and has(id) end
		end
	end

	print("Preferências: validação")

	t.test("qualquer lixo vira um conjunto completo e válido", function()
		local nan = 0 / 0
		for _, value in {
			"texto",
			12,
			{},
			{ quality = nan, shake = nan, flashes = "sim", shadows = 1, stats = {}, character = 5, buttons = 3 },
			{ quality = 99, shake = -1, character = string.rep("a", 41), buttons = { "x", Basic = true } },
			{ buttons = { Basic = { x = nan, y = 0.5 }, Dash = { x = 2, y = 0.5 }, Block = { x = 0.5 } } },
		} do
			local result = Preferences.sanitize(value)
			t.equal(result.quality, 3)
			t.equal(result.shake, 1)
			t.equal(result.flashes, true)
			t.equal(result.shadows, true)
			t.equal(result.stats, true)
			t.equal(result.character, "")
			t.equal(next(result.buttons), nil)
		end
		t.equal(Preferences.sanitize(nil).quality, 3)
		t.equal(Preferences.sanitize(nil).touchQuality, 2, "no toque o padrão é mais leve")
		t.equal(Preferences.sanitize(nil).touchShadows, false, "e sem sombras")
	end)

	t.test("uma mudança leva só os campos conhecidos que vieram, e não mexe na base", function()
		local change = Preferences.change({ shake = 0.5, hack = 1 })
		t.equal(change.shake, 0.5)
		t.equal(change.hack, nil)
		t.equal(change.quality, nil)
		t.equal(next(Preferences.change("texto")), nil)
		local base = Preferences.sanitize({ quality = 1, stats = false })
		local merged = Preferences.merge(base, { stats = true })
		t.equal(merged.stats, true)
		t.equal(merged.quality, 1)
		t.equal(base.stats, false)
	end)

	t.test("o que é válido passa, e chaves desconhecidas ficam de fora", function()
		local result = Preferences.sanitize({
			quality = 1,
			shake = 0.5,
			flashes = false,
			shadows = false,
			stats = false,
			character = "ProudPrince",
			extra = string.rep("x", 1000),
			buttons = {
				Basic = { x = 0.2, y = 0.8, scale = 1.4, extra = 1 },
				Dash = { x = 0, y = 1, scale = 9 },
				Outro = { x = 0.5, y = 0.5, scale = 1 },
			},
		})
		t.equal(result.quality, 1)
		t.equal(result.shake, 0.5)
		t.equal(result.flashes, false)
		t.equal(result.shadows, false)
		t.equal(result.stats, false)
		t.equal(result.character, "ProudPrince")
		t.equal(result.extra, nil)
		t.equal(result.buttons.Basic.scale, 1.4)
		t.equal(result.buttons.Basic.extra, nil)
		t.equal(result.buttons.Dash.scale, 1, "tamanho absurdo volta ao padrão")
		t.equal(result.buttons.Outro, nil)
	end)

	print("Preferências: guardar")

	t.test("o que o jogador muda volta na próxima entrada", function()
		local s = boot()
		s.set({ touchQuality = 1, buttons = { Dash = { x = 0.5, y = 0.5, scale = 1.2 } } })
		s.engine.run(1)
		t.equal(s.engine.saved, nil, "só grava ao sair")
		s.leave()
		t.equal(s.engine.saved.touchQuality, 1)
		local other = boot({ saved = s.engine.saved })
		t.equal(other.engine.player:GetAttribute("EffectsQuality"), 1)
		t.equal(other.gui("TouchHud").Dash.Position.X.Scale, 0.5)
		other.leave()
		t.equal(other.engine.saved, s.engine.saved, "sem mudança não grava de novo")
	end)

	t.test("fechar o servidor também grava", function()
		local s = boot()
		s.set({ stats = false })
		s.engine.run(1)
		s.engine.as("server", function() coroutine.wrap(s.engine.close)() end)
		s.engine.run(0.2)
		t.equal(s.engine.saved.stats, false)
	end)

	t.test("mexer várias vezes seguidas manda uma mensagem só", function()
		local s = boot()
		local before = s.engine.traffic.toServer
		for step = 1, 10 do
			s.set({ shake = step / 10 })
			s.engine.run(0.05)
		end
		s.engine.run(1)
		t.equal(s.engine.traffic.toServer - before, 1)
	end)

	t.test("sem DataStore, ou com ele falhando, o jogo funciona e nada é sobrescrito", function()
		for _, store in { "sem acesso", "instável" } do
			local s = boot({ store = store, saved = { touchQuality = 2 } })
			t.truthy(s.me(), "nasceu")
			s.set({ touchQuality = 1 })
			s.engine.run(1)
			t.equal(s.engine.player:GetAttribute("EffectsQuality"), 1)
			s.leave()
			t.equal(s.engine.saved.touchQuality, 2, store)
			t.truthy(#s.engine.warnings > 0, "avisou")
		end
	end)

	-- Lê em 0 s, 1 s e 3 s. O DataStore volta depois da segunda tentativa.
	local function recovering()
		local options = { store = "instável", saved = { touchQuality = 2, shake = 0.5 } }
		local s = boot(options)
		s.engine.run(0.3)
		options.store = nil
		s.set({ touchQuality = 1 })
		s.engine.run(1)
		return s
	end

	t.test("leitura que falhou não deixa gravar por cima do que não vimos", function()
		local s = recovering()
		s.leave()
		t.equal(s.engine.saved.touchQuality, 2)
	end)

	t.test("quando o DataStore volta, o salvo e o que foi mudado se juntam", function()
		local s = recovering()
		s.engine.run(2)
		t.equal(s.engine.player:GetAttribute("EffectsQuality"), 1)
		t.equal(s.engine.player:GetAttribute("ShakeScale"), 0.5)
		s.leave()
		t.equal(s.engine.saved.touchQuality, 1)
		t.equal(s.engine.saved.shake, 0.5)
	end)

	t.test("gravar tenta de novo depois de uma falha", function()
		local options = {}
		local s = boot(options)
		s.set({ shake = 0.5 })
		s.engine.run(1)
		options.store = "instável"
		s.leave()
		t.equal(s.engine.saved, nil)
		options.store = nil
		s.engine.run(1.5)
		t.equal(s.engine.saved.shake, 0.5)
	end)

	t.test("DataStore lento não prende o nascimento, e mudar uma opção não apaga o resto do salvo", function()
		local s = boot({
			loadDelay = 8,
			saved = { touchQuality = 3, shake = 0.5, buttons = { Dash = { x = 0.5, y = 0.5, scale = 1 } } },
		})
		t.equal(s.me(), nil, "ainda espera")
		s.engine.run(3)
		t.truthy(s.me(), "desistiu de esperar e nasceu")
		s.set({ touchQuality = 1 })
		s.engine.run(8)
		t.equal(s.engine.player:GetAttribute("EffectsQuality"), 1)
		t.equal(s.gui("TouchHud").Dash.Position.X.Scale, 0.5)
		s.leave()
		t.equal(s.engine.saved.touchQuality, 1)
		t.equal(s.engine.saved.shake, 0.5)
		t.equal(s.engine.saved.buttons.Dash.x, 0.5)
	end)

	t.test("o salvo que chega entre a mudança e o envio dela não a desfaz", function()
		local s = boot({ loadDelay = 2, saved = { touchQuality = 3, shake = 1 } })
		s.engine.run(0.3)
		s.set({ shake = 0 })
		s.engine.run(0.4)
		t.equal(s.engine.player:GetAttribute("EffectsQuality"), 3, "o salvo chegou")
		t.equal(s.engine.player:GetAttribute("ShakeScale"), 0)
		s.engine.run(1)
		s.leave()
		t.equal(s.engine.saved.shake, 0)
		t.equal(s.engine.saved.touchQuality, 3)
	end)

	t.test("celular e computador guardam gráficos separados", function()
		local saved = { quality = 3, shadows = true, touchQuality = 1, touchShadows = false }
		local phone = boot({ saved = saved })
		t.equal(phone.engine.player:GetAttribute("EffectsQuality"), 1)
		t.equal(phone.engine.services.Lighting.GlobalShadows, false)
		local pc = boot({ saved = saved, touch = false })
		t.equal(pc.engine.player:GetAttribute("EffectsQuality"), 3)
		t.equal(pc.engine.services.Lighting.GlobalShadows, true)
		pc.engine.as("client", pc.menu.open)
		pc.click("Ajustes")
		pc.click("quality2")
		pc.click("shadows1")
		pc.engine.run(1)
		pc.leave()
		t.equal(pc.engine.saved.quality, 2)
		t.equal(pc.engine.saved.shadows, false)
		t.equal(pc.engine.saved.touchQuality, 1)
	end)

	t.test("o servidor limpa e limita o que recebe", function()
		local s = boot()
		s.send({ quality = 2, character = "Inventado", hack = true })
		s.leave()
		t.equal(s.engine.saved.character, "InstinctiveWarrior")
		t.equal(s.engine.saved.hack, nil)
		s = boot()
		local remote = s.engine.client.require(s.engine.client.shared.Network.Net).get("Settings")
		s.engine.as("client", function()
			for index = 1, 10 do
				remote:FireServer({ shake = index / 10 })
			end
		end)
		s.engine.run(0.1)
		s.leave()
		t.equal(s.engine.saved.shake, 0.5, "só as cinco primeiras passam")
	end)

	print("Ajustes: efeito na hora")

	t.test("cada opção do menu muda o que promete", function()
		local s = boot()
		local player, lighting = s.engine.player, s.engine.services.Lighting
		t.equal(player:GetAttribute("EffectsQuality"), 2, "no toque começa na média")
		s.engine.as("client", s.menu.open)
		s.click("Ajustes")
		s.click("quality3")
		t.equal(player:GetAttribute("EffectsQuality"), 3)
		s.click("shadows1")
		t.equal(lighting.GlobalShadows, false)
		s.click("shadows2")
		t.equal(lighting.GlobalShadows, true)
		s.click("shake1")
		t.equal(player:GetAttribute("ShakeScale"), 0)
		s.click("shake2")
		t.equal(player:GetAttribute("ShakeScale"), 0.5)
		s.click("flashes1")
		t.equal(player:GetAttribute("ImpactFrames"), false)
		t.equal(s.find("Topbar", "Stats").Visible, true)
		s.click("stats1")
		t.equal(s.find("Topbar", "Stats").Visible, false)
		t.equal(s.find("Menu", "stats1").BackgroundTransparency, 0, "a escolhida fica cheia")
		t.truthy(s.find("Menu", "stats2").BackgroundTransparency > 0.5)
	end)

	t.test("no computador os efeitos começam no alto", function()
		t.equal(boot({ touch = false }).engine.player:GetAttribute("EffectsQuality"), 3)
	end)

	print("HUD: vida, Ultimate e habilidades")

	t.test("a vida acompanha o dano, e o rastro escorre depois dela", function()
		local s = boot()
		local fill, ghost = s.find("CombatHud", "Fill"), s.find("CombatHud", "Ghost")
		local number = s.find("CombatHud", "HealthPoints")
		t.equal(fill.Size.X.Scale, 1)
		t.equal(number.Text, "100")
		local calm = fill.BackgroundColor3
		s.me().humanoid.Health = 60.2
		s.engine.run(0.1)
		t.near(fill.Size.X.Scale, 0.602, 1e-6)
		t.equal(number.Text, "61")
		t.truthy(ghost.Size.X.Scale > 0.9, "o dano fica à mostra")
		t.equal(fill.BackgroundColor3, calm)
		s.engine.run(1.5)
		t.near(ghost.Size.X.Scale, 0.602, 1e-6)
		s.me().humanoid.Health = 25
		s.engine.run(0.1)
		t.truthy(fill.BackgroundColor3 ~= calm, "pouca vida muda de cor")
		s.respawn()
		t.equal(fill.Size.X.Scale, 1)
	end)

	t.test("as lâminas acendem com a barra e esvaziam com o tempo da Ultimate", function()
		local s = boot({ touch = false })
		local label = s.find("CombatHud", "UltimateName")
		local function lit()
			local count, dark = 0, s.find("CombatHud", "Slat12").BackgroundColor3
			for index = 1, 12 do
				local slat = s.find("CombatHud", `Slat{index}`)
				count += if slat.BackgroundTransparency < 0.01 then 1 else 0
			end
			return count, dark
		end
		t.equal((lit()), 0)
		t.equal(label.Text, "Instinto Divino")
		s.engine.as("server", function() s.service.fillMeter(s.me()) end)
		s.engine.run(0.1)
		t.equal((lit()), 12)
		t.equal(label.Text, "G  Instinto Divino", "diz qual tecla usar")
		s.tap("Ultimate")
		s.engine.run(15)
		t.equal((lit()), 6)
		s.engine.run(0.1) -- a HUD se atualiza a cada 0,05 s
		t.equal(label.Text, "Instinto Divino  15")
		s.engine.run(16)
		t.equal((lit()), 0)
	end)

	t.test("no computador e no console a linha mostra nome, tecla e recarga de cada habilidade", function()
		for device, keys in { KeyboardAndMouse = { "1", "2", "3", "4" }, Gamepad = { "X", "Y", "L1", "R1" } } do
			local s = boot({ touch = false, device = device })
			local row = s.find("CombatHud", "Abilities")
			t.equal(row.Parent.Visible, true)
			for slot = 1, 4 do
				t.equal(row[`Ability{slot}`].AbilityName.Text, Roster[1].normal[slot])
				t.equal(row[`Ability{slot}`].Key.Text, keys[slot])
				t.equal(row[`Ability{slot}`].Time.Text, "")
			end
			s.tap("Ability2")
			s.engine.run(0.1)
			t.truthy(tonumber(row.Ability2.Time.Text) > 1)
			t.truthy(row.Ability2.Track.Fill.Size.X.Scale < 0.1)
			t.equal(row.Ability1.Time.Text, "")
			s.engine.as("server", function() s.service.fillMeter(s.me()) end)
			s.engine.run(1.5)
			s.tap("Ultimate")
			s.engine.run(0.1)
			for slot = 1, 4 do
				t.equal(row[`Ability{slot}`].AbilityName.Text, Roster[1].ultimate[slot])
			end
		end
	end)

	t.test("no toque a linha some e a vida vai para cima, longe dos polegares", function()
		local s = boot({ keyboard = true })
		local vitals = s.find("CombatHud", "VitalsPlate")
		t.equal(s.find("CombatHud", "AbilitiesPlate").Visible, false)
		t.equal(vitals.Position.Y.Scale, 0)
		s.engine.as("client", function() s.engine.setDevice("KeyboardAndMouse") end)
		t.equal(s.find("CombatHud", "AbilitiesPlate").Visible, true)
		t.equal(vitals.Position.Y.Scale, 1)
	end)

	t.test("o menu aberto não cobre a vida, nem em celular estreito", function()
		for _, screen in { 740, 640 } do
			local s = boot({ prepare = function(engine)
				engine.workspace.CurrentCamera.ViewportSize = Vector2.new(screen, 340)
			end })
			local vitals = s.find("CombatHud", "VitalsPlate")
			local center = vitals.Position
			t.equal(vitals.Fit.Scale, 1)
			s.engine.as("client", s.menu.open)
			s.engine.run(0.1)
			local width = vitals.Size.X.Offset * vitals.Fit.Scale
			local left = screen / 2 + vitals.Position.X.Offset - width / 2
			t.truthy(left >= s.find("Menu", "Panel").Size.X.Offset - 0.01, `a vida começa em {left}`)
			t.truthy(left + width <= screen + 0.01, "nem sai pela direita")
			s.click("Controles")
			s.click("EditButtons")
			s.engine.run(0.1)
			t.equal(s.gui("CombatHud").Enabled, false, "some enquanto se movem os botões")
			s.click("Done", "ButtonEditor")
			s.engine.run(0.1)
			t.equal(s.gui("CombatHud").Enabled, true)
			t.equal(vitals.Position, center)
			t.equal(vitals.Fit.Scale, 1)
		end
	end)

	t.test("FPS e ping aparecem e acompanham a rede", function()
		local s = boot({ latency = 0.05 })
		t.equal(s.find("Topbar", "Stats").Text, "60 FPS   100 ms")
	end)

	print("Menu")

	t.test("com o menu aberto nenhum golpe sai, e o que estava seguro é solto", function()
		local s = boot({ touch = false })
		s.engine.press("Basic", true)
		s.engine.press("Block", true)
		s.engine.run(0.1)
		s.tap("Menu")
		t.equal(s.menu.isOpen(), true)
		s.engine.run(2)
		t.equal(s.client().action, nil, "parou de bater")
		t.equal(s.client().state, "Free")
		for _, name in { "Basic", "Ability1", "Dash", "Flight", "Ultimate", "Block" } do
			s.engine.press(name, true)
			t.equal(s.client().state, "Free", name)
			t.equal(s.client().flying, false)
		end
		s.tap("Menu")
		t.equal(s.menu.isOpen(), false)
		s.tap("Ability1")
		t.truthy(s.client().action, "volta a lutar")
	end)

	t.test("o botão Menu abre, e fechar devolve os botões de toque", function()
		local s = boot()
		s.click("MenuButton", "Topbar")
		t.equal(s.menu.isOpen(), true)
		t.equal(s.gui("TouchHud").Enabled, false)
		s.click("Close")
		t.equal(s.menu.isOpen(), false)
		t.equal(s.gui("TouchHud").Enabled, true)
	end)

	t.test("no controle: o direcional abre e não fecha, B fecha sem dar dash, e o foco fica onde estava", function()
		local s = boot({ touch = false, device = "Gamepad" })
		local gui = s.engine.services.GuiService
		local function key(action, code)
			local result
			s.engine.as("client", function()
				result = s.engine.actions[action](action, Enum.UserInputState.Begin, { KeyCode = code })
			end)
			return result
		end
		t.equal(key("Menu", Enum.KeyCode.DPadRight), Enum.ContextActionResult.Sink, "não anda junto")
		t.equal(s.menu.isOpen(), true)
		t.equal(gui.SelectedObject.Name, "Personagem")
		key("Menu", Enum.KeyCode.DPadRight)
		t.equal(s.menu.isOpen(), true, "o direcional anda entre os botões")
		s.click("Ajustes")
		gui.SelectedObject = s.find("Menu", "quality1")
		s.click("quality1")
		t.equal(gui.SelectedObject, s.find("Menu", "quality1"), "a lista foi refeita, o foco ficou")
		key("Dash", Enum.KeyCode.ButtonB)
		t.equal(s.menu.isOpen(), false)
		t.equal(s.client().state, "Free")
		t.equal(gui.SelectedObject, nil)
		key("Dash", Enum.KeyCode.ButtonB)
		t.equal(s.client().state, "Dashing")
	end)

	t.test("escolher com A no menu não faz subir nem pular", function()
		local s = boot({ touch = false, device = "Gamepad" })
		local movement = s.engine.client.require(s.engine.clientTree.Controllers.MovementController)
		local function held()
			local result
			s.engine.as("client", function() result = movement.isJumpHeld() end)
			return result
		end
		s.engine.keys.ButtonA = true
		t.equal(held(), true)
		s.engine.as("client", s.menu.open)
		t.equal(held(), false)
		s.engine.as("client", s.menu.close)
		t.equal(held(), true)
	end)

	t.test("ligar um controle com o menu aberto troca as teclas e dá foco", function()
		local s = boot({ touch = false })
		s.engine.as("client", s.menu.open)
		s.click("Controles")
		t.equal(s.find("Menu", "Key1").Key.Text, "Botão esquerdo")
		s.engine.as("client", function() s.engine.setDevice("Gamepad") end)
		t.equal(s.find("Menu", "Key1").Key.Text, "R2")
		t.equal(s.engine.services.GuiService.SelectedObject.Name, "Controles")
	end)

	t.test("o menu solta o cursor preso no meio da tela, e fechar o devolve", function()
		local s = boot({ touch = false })
		s.engine.as("client", s.menu.open)
		t.equal(s.find("Menu", "Close").Modal, true)
		s.engine.as("client", s.menu.close)
		t.equal(s.find("Menu", "Close").Modal, false)
	end)

	t.test("o menu mostra o Lock-on só como controle do voo, e no chão nenhum botão dele existe", function()
		local s = boot({ touch = false })
		s.tap("Menu")
		s.click("Controles")
		for _, gui in s.engine.player.PlayerGui:GetChildren() do
			for _, item in gui:GetDescendants() do
				t.truthy(item.Name ~= "LockOn", "Lock-on no chão")
			end
		end
	end)

	print("Seletor de personagens")

	t.test("mostra os três com as oito habilidades de cada, e qualquer um pode ser escolhido", function()
		local s = boot()
		s.engine.as("client", s.menu.open)
		for _, entry in Roster do
			local card = s.find("Menu", entry.id)
			for _, name in entry.normal do
				t.truthy(card.Normal.Text:find(name, 1, true), name)
			end
			t.truthy(card.Ultimate.Text:find(entry.ultimateName, 1, true))
			for _, name in entry.ultimate do
				t.truthy(card.Ultimate.Text:find(name, 1, true), name)
			end
		end
		t.equal(s.find("Menu", "InstinctiveWarrior").Status.Text, "Em uso")
		for _, id in { "ProudPrince", "UntamedFury", "InstinctiveWarrior" } do
			s.click(id)
			t.equal(s.settings.get().character, id)
			for _, entry in Roster do
				local isPlaying, isChosen = entry.id == "InstinctiveWarrior", entry.id == id
				local expected = if isPlaying
					then (if isChosen then "Em uso" else "Em uso até renascer")
					else (if isChosen then "Entra quando você renascer" else "")
				t.equal(s.find("Menu", entry.id).Status.Text, expected, `{entry.id}, escolhido {id}`)
			end
		end
	end)

	t.test("personagem sem kit aparece como Em breve e não pode ser escolhido", function()
		local s = boot({ prepare = withoutPrince })
		s.engine.as("client", s.menu.open)
		t.equal(s.find("Menu", "ProudPrince").Status.Text, "Em breve")
		s.click("ProudPrince")
		t.equal(s.settings.get().character, "InstinctiveWarrior")
	end)

	t.test("a escolha vale no próximo nascimento, dos dois lados, e fica guardada", function()
		local s = boot()
		s.me().humanoid.Health = 40
		s.engine.as("client", s.menu.open)
		s.click("ProudPrince")
		t.equal(s.find("Menu", "ProudPrince").Status.Text, "Entra quando você renascer")
		t.equal(s.find("Menu", "InstinctiveWarrior").Status.Text, "Em uso até renascer")
		s.engine.run(1)
		t.equal(s.me().humanoid.Health, 40, "trocar no meio da luta não cura")
		t.equal(s.server().kit.id, "InstinctiveWarrior")
		s.respawn()
		t.equal(s.me().model:GetAttribute("Kit"), "ProudPrince")
		t.equal(s.server().kit.id, "ProudPrince")
		t.equal(s.client().kit.id, "ProudPrince")
		t.equal(s.me().humanoid.MaxHealth, 95)
		t.equal(s.find("CombatHud", "Character").Text, "Príncipe Orgulhoso")
		t.equal(s.gui("TouchHud").Ability1.Title.Text, "Royal\nAssault")
		s.leave()
		t.equal(s.engine.saved.character, "ProudPrince")
		local other = boot({ saved = s.engine.saved })
		t.equal(other.server().kit.id, "ProudPrince", "já entra com ele")
		other.engine.as("client", other.menu.open)
		other.click("UntamedFury")
		other.engine.run(1)
		t.equal(other.server().kit.id, "ProudPrince", "não troca vivo")
		t.equal(other.client().kit.id, "ProudPrince")
		other.respawn()
		t.equal(other.server().kit.id, "UntamedFury")
		t.equal(other.client().kit.id, "UntamedFury")
		t.equal(other.me().humanoid.MaxHealth, 110)
	end)

	t.test("o servidor recusa personagem que ainda não existe", function()
		local s = boot({ prepare = withoutPrince })
		s.send({ character = "ProudPrince" })
		s.respawn()
		t.equal(s.server().kit.id, "InstinctiveWarrior")
		t.equal(s.client().kit.id, "InstinctiveWarrior")
	end)
end
