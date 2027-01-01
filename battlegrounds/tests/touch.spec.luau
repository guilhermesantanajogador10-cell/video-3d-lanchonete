--!nocheck
-- Botões de toque provisórios: golpe, defesa, dash, voo, habilidades e Ultimate.
return function(shared, load, t, Engine)
	local Roster = load(shared.Characters.Roster)
	local entry = Roster[1]

	local function boot(options)
		options = options or {}
		local engine = Engine.new(options)
		if options.screen then
			engine.workspace.CurrentCamera.ViewportSize = options.screen
		end
		engine.start()
		engine.run(1)
		local s = { engine = engine }
		s.service = engine.server.require(engine.serverTree.Systems.CombatService)
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local combat = engine.client.require(engine.clientTree.Controllers.CombatController)
		function s.me() return registry.fromPlayer(engine.player) end
		function s.client() return combat.fighter() end
		function s.hud() return engine.player.PlayerGui:FindFirstChild("AbilityHud") end
		function s.actions() return engine.player.PlayerGui:FindFirstChild("ActionHud") end
		-- Devolve o dedo, para levantá-lo depois com s.lift.
		function s.press(name, state)
			local finger = {
				UserInputType = Enum.UserInputType.Touch,
				UserInputState = state or Enum.UserInputState.Begin,
			}
			engine.as("client", function()
				local button = s.hud():FindFirstChild(name) or s.actions():FindFirstChild(name)
				button.InputBegan:Fire(finger)
			end)
			return finger
		end
		function s.lift(finger)
			engine.as("client", function() engine.touchEnded:Fire(finger) end)
		end
		function s.fill()
			engine.as("server", function() s.service.fillMeter(s.me()) end)
			engine.run(0.1)
		end
		function s.label(slot) return (s.hud()[`Ability{slot}`].Text:gsub("\n", " ")) end
		return s
	end

	print("Toque: habilidades e Ultimate")

	t.test("cada botão mostra e usa a habilidade do seu lugar, normal e de Ultimate", function()
		for slot = 1, 4 do
			for _, isUltimate in { false, true } do
				local s = boot()
				local names = if isUltimate then entry.ultimate else entry.normal
				if isUltimate then
					s.fill()
					s.press("Ultimate")
					s.engine.run(0.1)
				end
				t.equal(s.label(slot), names[slot])
				s.press(`Ability{slot}`)
				local action = s.client().action
				t.truthy(action, `{names[slot]} não começou`)
				t.equal(action.attack.id, `{entry.id}.{names[slot]:gsub(" ", "")}`)
				s.engine.run(0.1)
				t.equal(s.service.fighter(s.me()).action.attack.id, action.attack.id, "o servidor fez o mesmo")
			end
		end
	end)

	t.test("o botão da Ultimate mostra a barra, e só ativa com ela cheia", function()
		local s = boot()
		local button = s.hud().Ultimate
		local idle = button.BackgroundColor3
		t.equal(button.Text, "Ultimate\n0%")
		s.press("Ultimate")
		s.engine.run(0.1)
		t.equal(s.client().ultimateEnds, 0)
		s.fill()
		t.equal(button.Text, "Ultimate\n100%")
		t.truthy(button.BackgroundColor3 ~= idle, "acende quando está pronta")
		s.press("Ultimate")
		s.engine.run(0.1)
		t.truthy(s.client().ultimateEnds > 0)
		t.equal(button.Text, "Ultimate\nativa")
		s.engine.run(31)
		t.equal(button.Text, "Ultimate\n0%")
		t.equal(s.label(1), entry.normal[1], "os nomes voltam")
	end)

	t.test("um dedo que desliza para cima do botão não o aciona", function()
		local s = boot()
		s.press("Ability1", Enum.UserInputState.Change)
		t.equal(s.client().action, nil)
	end)

	t.test("renascer durante a Ultimate volta aos nomes normais, sem repetir botões", function()
		local s = boot()
		s.fill()
		s.press("Ultimate")
		s.engine.run(0.1)
		t.equal(s.label(1), entry.ultimate[1])
		s.engine.as("server", function() s.engine.player:LoadCharacterAsync() end)
		s.engine.run(1)
		t.equal(s.label(1), entry.normal[1])
		local count = 0
		for _, child in s.engine.player.PlayerGui:GetChildren() do
			count += if child.Name == "AbilityHud" then 1 else 0
		end
		t.equal(count, 1)
		s.press("Ability1")
		t.truthy(s.client().action, "ainda funciona")
	end)

	t.test("segurar Golpe emenda a sequência, e soltar para, mesmo com o dedo fora do botão", function()
		local s = boot()
		local finger = s.press("Basic")
		t.truthy(s.client().action, "bateu na hora")
		s.engine.run(0.6) -- antes do quarto golpe, que zera a contagem
		t.truthy(s.client().chainStep >= 2, `sequência: {s.client().chainStep}`)
		s.lift({ UserInputType = Enum.UserInputType.Touch }) -- outro dedo não interfere
		s.engine.run(2)
		t.truthy(s.client().action, "ainda segurando")
		s.lift(finger)
		s.engine.run(2)
		t.equal(s.client().action, nil)
	end)

	t.test("Defesa vale enquanto o botão está pressionado; Dash e Voar respondem ao toque", function()
		local s = boot()
		local finger = s.press("Block")
		s.engine.run(0.2)
		t.equal(s.client().state, "Blocking")
		s.lift(finger)
		s.engine.run(0.2)
		t.equal(s.client().state, "Free")
		finger = s.press("Block")
		s.engine.run(0.2)
		t.equal(s.client().state, "Blocking", "funciona de novo depois de soltar")
		s.lift(finger)
		s.engine.run(0.2)
		s.press("Dash")
		t.equal(s.client().state, "Dashing")
		s.engine.run(1)
		s.press("Flight")
		t.equal(s.client().flying, true)
	end)

	t.test("sem tela de toque os botões não existem", function()
		local s = boot({ touch = false })
		t.equal(s.hud(), nil)
		t.equal(s.actions(), nil)
	end)

	t.test("nenhum botão cobre outro, nem o pulo, nem o lado do direcional", function()
		for _, case in {
			{ name = "celular", size = Vector2.new(667, 375), jump = { -95, -90, 70 } },
			{ name = "tablet", size = Vector2.new(1024, 768), jump = { -170, -210, 120 } },
		} do
			local s = boot({ screen = case.size })
			s.engine.press("Flight", true)
			s.engine.run(0.5)
			local boxes = { { name = "pulo", x = case.jump[1], y = case.jump[2], size = case.jump[3] } }
			for _, hud in { s.hud(), s.actions(), s.engine.player.PlayerGui:FindFirstChild("FlightHud") } do
				for _, button in hud:GetChildren() do
					table.insert(boxes, { name = button.Name, x = button.Position.X.Offset, y = button.Position.Y.Offset, size = 55 })
				end
			end
			t.equal(#boxes, 12, "pulo, 4 de ação, 5 de habilidade e 2 de voo")
			for i, a in boxes do
				t.truthy(a.x + a.size <= 0 and a.y + a.size <= 0 and a.y >= -case.size.Y, `{a.name} sai da tela`)
				t.truthy(case.size.X + a.x > case.size.X * 0.4, `{a.name} invade o direcional`)
				for j = i + 1, #boxes do
					local b = boxes[j]
					local apart = a.x + a.size <= b.x or b.x + b.size <= a.x or a.y + a.size <= b.y or b.y + b.size <= a.y
					t.truthy(apart, `{case.name}: {a.name} cobre {b.name}`)
				end
			end
		end
	end)
end
