--!nocheck
-- Botões de toque: golpe, defesa, dash, voo, habilidades e Ultimate, e a tela de
-- mover e redimensionar.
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
		local controllers = engine.clientTree.Controllers
		s.service = engine.server.require(engine.serverTree.Systems.CombatService)
		s.menu = engine.client.require(controllers.Menu)
		s.settings = engine.client.require(engine.clientTree.Settings)
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		local combat = engine.client.require(controllers.CombatController)
		function s.me() return registry.fromPlayer(engine.player) end
		function s.client() return combat.fighter() end
		function s.gui(name) return engine.player.PlayerGui:FindFirstChild(name) end
		function s.hud() return s.gui("TouchHud") end
		-- Devolve o dedo, para movê-lo ou levantá-lo depois.
		function s.press(name, state, gui, position)
			local finger = {
				UserInputType = Enum.UserInputType.Touch,
				UserInputState = state or Enum.UserInputState.Begin,
				Position = position,
			}
			engine.as("client", function() (gui or s.hud())[name].InputBegan:Fire(finger) end)
			return finger
		end
		function s.move(finger, position)
			finger.Position = position
			engine.as("client", function() engine.touchMoved:Fire(finger) end)
		end
		function s.lift(finger)
			engine.as("client", function() engine.touchEnded:Fire(finger) end)
		end
		function s.click(gui, name)
			for _, item in s.gui(gui):GetDescendants() do
				if item.Name == name then
					engine.as("client", function() item.Activated:Fire() end)
					return
				end
			end
			error(`botão {name} não existe em {gui}`)
		end
		function s.edit()
			engine.as("client", s.menu.open)
			s.click("Menu", "Controles")
			s.click("Menu", "EditButtons")
			return s.gui("ButtonEditor")
		end
		function s.fill()
			engine.as("server", function() s.service.fillMeter(s.me()) end)
			engine.run(0.1)
		end
		function s.label(slot) return (s.hud()[`Ability{slot}`].Title.Text:gsub("\n", " ")) end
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
		local idle = button.UIStroke.Transparency
		t.equal(button.Time.Text, "0%")
		t.near(button.UIGradient.Offset.Y, 0.5, 1e-6, "vazio")
		s.lift(s.press("Ultimate"))
		s.engine.run(0.1)
		t.equal(s.client().ultimateEnds, 0)
		s.fill()
		t.equal(button.Time.Text, "100%")
		t.near(button.UIGradient.Offset.Y, -0.5, 1e-6, "cheio")
		t.truthy(button.UIStroke.Transparency < idle, "acende quando está pronta")
		s.press("Ultimate")
		s.engine.run(0.1)
		t.truthy(s.client().ultimateEnds > 0)
		t.equal(button.Time.Text, "30s")
		s.engine.run(15)
		t.near(button.UIGradient.Offset.Y, 0, 0.02, "metade do tempo")
		s.engine.run(16)
		t.equal(button.Time.Text, "0%")
		t.equal(s.label(1), entry.normal[1], "os nomes voltam")
	end)

	t.test("a recarga aparece no botão usado, conta até zero e some", function()
		local s = boot()
		local used, other = s.hud().Ability1, s.hud().Ability2
		t.equal(used.Time.Text, "")
		t.equal(used.UIGradient.Enabled, false)
		s.press("Ability1")
		s.engine.run(0.1)
		local cooldown = s.client().kit.abilities[1].cooldown
		t.near(tonumber(used.Time.Text), cooldown - 0.1, 0.11)
		t.equal(used.UIGradient.Enabled, true)
		t.equal(other.Time.Text, "", "só o botão usado")
		local last = used.UIGradient.Offset.Y
		s.engine.run(cooldown - 0.3, function()
			t.truthy(used.UIGradient.Offset.Y <= last, "o nível só sobe")
			last = used.UIGradient.Offset.Y
		end)
		t.truthy(last < -0.4, `quase cheio: {last}`)
		s.engine.run(0.3)
		t.equal(used.Time.Text, "")
		t.equal(used.UIGradient.Enabled, false)
	end)

	t.test("o Dash só mostra recarga quando nenhum dos dois pode sair", function()
		local s = boot()
		s.lift(s.press("Dash"))
		s.engine.run(0.6)
		t.equal(s.hud().Dash.Time.Text, "", "o lateral ainda está livre")
		s.me().humanoid.MoveDirection = Vector3.new(1, 0, 0)
		s.engine.run(1 / 60)
		s.press("Dash")
		s.engine.run(0.1)
		t.truthy(tonumber(s.hud().Dash.Time.Text) > 1)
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
			count += if child.Name == "TouchHud" then 1 else 0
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

	print("Toque: aparelho e lugar dos botões")

	t.test("sem tela de toque os botões não existem", function()
		t.equal(boot({ touch = false }).hud(), nil)
	end)

	t.test("um controle ligado no celular esconde os botões, e soltá-lo os traz de volta", function()
		local s = boot({ keyboard = true })
		t.equal(s.hud().Enabled, true)
		s.engine.as("client", function() s.engine.setDevice("Gamepad") end)
		t.equal(s.hud().Enabled, false)
		s.engine.as("client", function() s.engine.setDevice("Touch") end)
		t.equal(s.hud().Enabled, true)
	end)

	t.test("o controle desligado devolve os botões mesmo sem o aviso principal do sistema", function()
		for _, signal in { "GamepadDisconnected", "LastInputTypeChanged" } do
			local s = boot({ device = "Gamepad" })
			t.equal(s.hud().Enabled, false)
			local input = s.engine.services.UserInputService
			rawset(input, "GamepadEnabled", false)
			s.engine.as("client", function() input[signal]:Fire() end)
			t.equal(s.hud().Enabled, true, signal)
		end
	end)

	t.test("trocar de aparelho no meio do voo arruma o Lock-on e o Descer", function()
		local s = boot({ keyboard = true })
		s.press("Flight")
		s.engine.run(0.3)
		local lock = s.gui("FlightHud").LockOn
		local spot = lock.Position
		t.equal(lock.Time.Text, "")
		t.equal(s.gui("FlightTouch").Enabled, true)
		s.engine.as("client", function() s.engine.setDevice("Gamepad") end)
		t.equal(lock.Position.X.Scale, 0.5)
		t.equal(lock.Time.Text, "R3")
		t.equal(s.gui("FlightTouch").Enabled, false)
		s.engine.as("client", function() s.settings.set({ shake = 0.5 }) end) -- reaplica os lugares de toque
		t.equal(lock.Position.X.Scale, 0.5, "não volta sozinho ao lugar de toque")
		s.engine.as("client", function() s.engine.setDevice("Touch") end)
		t.equal(lock.Position, spot)
		t.equal(lock.Time.Text, "")
		t.equal(s.gui("FlightTouch").Enabled, true)
	end)

	t.test("em aparelho só de toque os botões aparecem, diga o que disser o sistema", function()
		t.equal(boot({ noPreferredInput = true }).hud().Enabled, true)
		t.equal(boot({ noPreferredInput = true, keyboard = true }).hud().Enabled, true)
		local s = boot()
		s.engine.as("client", function() s.engine.setDevice("KeyboardAndMouse") end)
		t.equal(s.hud().Enabled, true)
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
			for _, hud in { s.hud(), s.gui("FlightHud"), s.gui("FlightTouch") } do
				for _, button in hud:GetChildren() do
					local size = button.Size.X.Offset
					table.insert(boxes, {
						name = button.Name,
						x = button.Position.X.Offset - size / 2,
						y = button.Position.Y.Offset - size / 2,
						size = size,
					})
				end
			end
			t.equal(#boxes, 12, "pulo, 4 de ação, 5 de habilidade e 2 de voo")
			for i, a in boxes do
				t.truthy(a.size >= 44, `{a.name} é pequeno demais para o dedo`)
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

	print("Toque: mover e redimensionar")

	t.test("arrastar move o botão, e só vale depois de Pronto", function()
		local s = boot()
		local before = s.hud().Basic.Position
		local editor = s.edit()
		t.equal(s.hud().Enabled, false, "os botões de verdade somem")
		local finger = s.press("Basic", nil, editor, Vector2.new(677, 297))
		local held = editor.Basic.Position
		s.move({ UserInputType = Enum.UserInputType.Touch }, Vector2.new(5, 5))
		t.equal(editor.Basic.Position, held, "outro dedo não o leva")
		s.move(finger, Vector2.new(577, 197))
		s.lift(finger)
		s.move(finger, Vector2.new(0, 0)) -- já levantado
		t.equal(s.hud().Basic.Position, before, "ainda não vale")
		s.click("ButtonEditor", "Done")
		t.equal(s.gui("ButtonEditor"), nil)
		t.equal(s.hud().Enabled, true)
		local position = s.hud().Basic.Position
		-- Andou 100 para cada lado a partir do lugar padrão (o UDim guarda pixels inteiros).
		t.near(position.X.Scale * 800, 800 + before.X.Offset - 100, 0.01)
		t.near(position.Y.Scale * 360, 360 + before.Y.Offset - 100, 0.01)
		t.equal(position.X.Offset, 0)
		s.press("Basic")
		t.truthy(s.client().action, "o botão movido funciona")
	end)

	t.test("o botão não sai da tela, não entra embaixo da barra nem passa dos tamanhos permitidos", function()
		local s = boot()
		local editor = s.edit()
		local finger = s.press("Ability2", nil, editor, Vector2.new(500, 200))
		for _ = 1, 12 do
			s.click("ButtonEditor", "Bigger")
		end
		t.near(editor.Ability2.Size.X.Offset, 55 * 1.6, 0.01)
		for _, corner in { Vector2.new(-900, -900), Vector2.new(2000, 2000) } do
			s.move(finger, corner)
			local position, half = editor.Ability2.Position, 55 * 1.6 / 2
			local x, y = position.X.Scale * 800, position.Y.Scale * 360
			t.truthy(x >= half - 0.01 and x <= 800 - half + 0.01, `x {x}`)
			t.truthy(y >= 50 + half and y <= 360 - half + 0.01, `y {y}`)
		end
		s.lift(finger)
		for _ = 1, 12 do
			s.click("ButtonEditor", "Smaller")
		end
		t.near(editor.Ability2.Size.X.Offset, 44, 0.01)
		s.click("ButtonEditor", "Done")
		t.near(s.hud().Ability2.Size.X.Offset, 44, 0.01)
		t.equal(s.hud().Ability1.Size.X.Offset, 55, "só o escolhido muda")
	end)

	t.test("mover os botões do voo vale na próxima decolagem, e no chão eles não existem", function()
		local s = boot()
		local editor = s.edit()
		local before = editor.LockOn.Position
		local finger = s.press("LockOn", nil, editor, Vector2.new(600, 180))
		s.move(finger, Vector2.new(560, 120))
		s.lift(finger)
		s.click("ButtonEditor", "Done")
		t.equal(s.gui("FlightHud"), nil, "nada do voo aparece no chão")
		s.press("Flight")
		s.engine.run(0.3)
		local lock = s.gui("FlightHud").LockOn
		t.near(lock.Position.X.Scale * 800, 800 + before.X.Offset - 40, 0.01)
	end)

	t.test("restaurar devolve todos ao lugar padrão", function()
		local s = boot()
		local before = s.hud().Dash.Position
		s.engine.as("client", function()
			s.settings.set({ buttons = { Dash = { x = 0.5, y = 0.5, scale = 1.3 } } })
		end)
		t.equal(s.hud().Dash.Position.X.Scale, 0.5)
		s.edit()
		s.click("ButtonEditor", "Reset")
		s.click("ButtonEditor", "Done")
		t.equal(s.hud().Dash.Position, before)
		t.equal(s.hud().Dash.Size.X.Offset, 55)
	end)

	t.test("abrir e fechar o editor não deixa nada escutando", function()
		local s = boot()
		local ended, moved = #s.engine.touchEnded.listeners, #s.engine.touchMoved.listeners
		for _ = 1, 3 do
			s.edit()
			s.click("ButtonEditor", "Done")
		end
		t.equal(#s.engine.touchEnded.listeners, ended)
		t.equal(#s.engine.touchMoved.listeners, moved)
	end)
end
