--!nocheck
-- O script que só entra na versão para o Rustudio, junto com o cliente de verdade. Aqui a
-- câmera padrão é imitada: isto prova as regras da reserva, não o que o Rustudio faz.
return function(_, _, t, Engine)
	local SCRIPT = "tools/rustudio/Ajustes.client.luau"
	local FREE = Vector2.new(440, 120) -- lado direito, longe de botões
	local FRAME = 1 / 60

	-- options.turns: graus que a câmera padrão gira por pixel; 0 ou nil = não gira.
	local function boot(options)
		options = options or {}
		local engine = Engine.new()
		engine.spawn = Vector3.new(60, 3, 60)
		engine.start()
		engine.run(1)
		local input = engine.services.UserInputService
		local client = engine.clientTree
		engine.as("client", function()
			local home = { WaitForChild = function(_, name) return if name == "Client" then client else error(name) end }
			engine.client.run({ Parent = home }, SCRIPT)
		end)
		local s = { engine = engine, camera = engine.workspace.CurrentCamera, turns = options.turns or 0 }
		s.lock = engine.client.require(client.Controllers.LockOnController)
		s.menu = engine.client.require(client.Controllers.Menu)
		function s.gui(name) return engine.player.PlayerGui:FindFirstChild(name) end
		function s.readout() return s.gui("AjustesRustudio").Medidas.Text end
		function s.isAssisting()
			engine.run(0.6) -- o texto muda a cada meio segundo
			return s.readout():find("câmera reserva", 1, true) ~= nil
		end
		function s.look(yaw, pitch)
			local place = CFrame.new(s.camera.CFrame.Position)
			s.camera.CFrame = place * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch or 0), 0, 0)
		end
		-- Para onde a câmera olha, em graus: lado (cresce para a esquerda) e altura.
		function s.angles()
			local look = s.camera.CFrame.LookVector
			return math.deg(math.atan2(-look.X, -look.Z)), math.deg(math.asin(math.clamp(look.Y, -1, 1)))
		end
		function s.touch(point, processed)
			local finger = { UserInputType = Enum.UserInputType.Touch, Position = point }
			engine.as("client", function() input.InputBegan:Fire(finger, processed == true) end)
			return finger
		end
		-- Arrasta aos poucos, um passo por quadro.
		function s.move(finger, x, y)
			local steps = math.ceil(math.max(math.abs(x), math.abs(y or 0)) / 10)
			for _ = 1, steps do
				finger.Position += Vector2.new(x, y or 0) / steps
				engine.as("client", function() input.InputChanged:Fire(finger) end)
				if s.turns ~= 0 then
					local yaw, pitch = s.angles()
					s.look(yaw - x / steps * s.turns, pitch)
				end
				engine.run(FRAME)
			end
		end
		function s.lift(finger)
			engine.as("client", function() input.InputEnded:Fire(finger) end)
		end
		function s.drag(x, y, point, processed)
			local finger = s.touch(point or FREE, processed)
			s.move(finger, x, y)
			s.lift(finger)
		end
		-- Decola e trava no boneco mais perto do centro da tela.
		function s.toggleLock()
			if not s.gui("FlightHud") then
				engine.press("Flight", true)
				engine.press("Flight", false)
				engine.run(0.4)
			end
			engine.as("client", function() s.gui("FlightHud").LockOn.Activated:Fire() end)
		end
		s.look(20)
		engine.run(FRAME)
		return s
	end
	-- Uma câmera parada que já passou pela prova.
	local function assisted()
		local s = boot()
		s.drag(130)
		t.truthy(s.isAssisting(), "a reserva assumiu")
		s.drag((select(1, s.angles()) - 20) / 0.35) -- volta ao ângulo inicial
		t.near(select(1, s.angles()), 20, 0.1)
		return s
	end

	print("Rustudio: câmera de reserva")

	t.test("com a câmera parada, a reserva só assume depois de 120 pixels, somando arrastos", function()
		local s = boot()
		s.drag(50)
		s.drag(-60)
		t.equal(s.isAssisting(), false)
		t.near(select(1, s.angles()), 20, 0.01, "nada girou ainda")
		s.drag(0, 200)
		t.equal(s.isAssisting(), false, "na vertical não conta")
		s.drag(20)
		t.equal(s.isAssisting(), true)
	end)

	t.test("a reserva gira para o lado do dedo e mantém o foco e a distância", function()
		for _, pixels in { 100, -100 } do
			local s = assisted()
			s.drag(pixels)
			local yaw, pitch = s.angles()
			t.near(yaw, 20 - pixels * 0.35, 0.1, "dedo para a direita, câmera para a direita")
			t.near(pitch, 0, 0.1)
			t.near((s.camera.CFrame.Position - s.camera.Focus.Position).Magnitude, 12.5, 0.01)
			local toward = (s.camera.Focus.Position - s.camera.CFrame.Position).Unit
			t.truthy(toward:Dot(s.camera.CFrame.LookVector) > 0.9999, "olha para o foco")
		end
	end)

	t.test("se a câmera padrão volta ao mesmo ângulo a cada quadro, o giro da reserva não se perde", function()
		local s = boot()
		local run = s.engine.run
		function s.engine.run(seconds)
			run(seconds, function() s.look(20) end)
		end
		s.drag(120)
		t.truthy(s.isAssisting(), "assumiu")
		s.drag(-100, -40)
		s.engine.run(1)
		local yaw, pitch = s.angles()
		t.near(yaw, 55, 0.1)
		t.near(pitch, 14, 0.1)
	end)

	t.test("na vertical a reserva sobe e desce com o dedo, e para em 75 graus", function()
		for _, sign in { 1, -1 } do
			local s = assisted()
			s.drag(0, -60 * sign)
			t.near(select(2, s.angles()), 21 * sign, 0.1, "dedo para cima, câmera para cima")
			s.drag(0, -400 * sign)
			local yaw, pitch = s.angles()
			t.near(pitch, 75 * sign, 0.1)
			t.near(yaw, 20, 0.1)
			t.near(s.camera.CFrame.RightVector.Y, 0, 1e-3, "sem entortar")
			s.drag(0, 60 * sign)
			t.near(select(2, s.angles()), 54 * sign, 0.1, "volta assim que o dedo volta")
		end
	end)

	t.test("se a câmera padrão gira com o dedo, a reserva nunca assume nem mexe nela", function()
		for _, turns in { 1, 0.15 } do
			local s = boot({ turns = turns })
			for _, pixels in { 300, -500, 40, -40, 300 } do
				s.drag(pixels)
			end
			t.equal(s.isAssisting(), false)
			t.near(select(1, s.angles()), 20 - 100 * turns, 0.1)
		end
	end)

	t.test("girar quase nada, ou para o lado contrário, conta como câmera parada", function()
		for _, turns in { 0.05, -1 } do
			local s = boot({ turns = turns })
			s.drag(130)
			t.equal(s.isAssisting(), true, `{turns}`)
		end
	end)

	t.test("um toque marcado como processado, fora de botão, também vale", function()
		local s = boot()
		-- Como seria algo invisível segurando os toques da tela toda.
		local cover = s.engine.make("Frame")
		cover.Size, cover.Active, cover.BackgroundTransparency = UDim2.fromScale(1, 1), true, 1
		cover.Parent = s.gui("AjustesRustudio")
		s.drag(130, 0, FREE, true)
		t.equal(s.isAssisting(), true)
		local yaw = s.angles()
		s.drag(-100, 0, FREE, true)
		t.near(select(1, s.angles()), yaw + 35, 0.1)
		s.touch(Vector2.new(10, 10))
		s.engine.run(0.6)
		t.truthy(s.readout():find("toques 1/2", 1, true), s.readout())
	end)

	t.test("toque em botão, no editor de botões ou do lado do direcional não conta nem gira", function()
		local PLACES = { botao = Vector2.new(678, 298), direcional = Vector2.new(300, 120) }
		for name, point in PLACES do
			local s = boot()
			if name == "botao" then
				local found = s.engine.player.PlayerGui:GetGuiObjectsAtPosition(point.X, point.Y)
				t.equal(found[1] and found[1].Name, "Basic", "o ponto é mesmo de um botão")
			end
			s.drag(300, 0, point, true)
			t.equal(s.isAssisting(), false, name)
			s.drag(130)
			t.equal(s.isAssisting(), true)
			local yaw = s.angles()
			s.drag(-300, 50, point)
			t.near(select(1, s.angles()), yaw, 0.01, name)
		end
		local s = boot()
		s.engine.as("client", s.menu.open)
		for _, item in s.gui("Menu"):GetDescendants() do
			if item.Name == "Controles" then
				s.engine.as("client", function() item.Activated:Fire() end)
			end
		end
		s.drag(300, 0, Vector2.new(350, 200), true)
		t.equal(s.isAssisting(), false, "painel do menu")
		for _, item in s.gui("Menu"):GetDescendants() do
			if item.Name == "EditButtons" then
				s.engine.as("client", function() item.Activated:Fire() end)
			end
		end
		t.truthy(s.gui("ButtonEditor"), "editor aberto")
		s.drag(300, 0, FREE, true)
		t.equal(s.isAssisting(), false, "fundo do editor")
		s.engine.as("client", s.menu.close)
		s.drag(130, 0, Vector2.new(350, 200))
		t.equal(s.isAssisting(), true, "com o menu fechado o lugar dele volta a valer")
	end)

	t.test("os dois dedos da pinça não contam nem giram", function()
		local s = boot()
		local a, b = s.touch(FREE), s.touch(FREE + Vector2.new(60, 0))
		for _ = 1, 20 do
			s.move(a, -10)
			s.move(b, 10)
		end
		s.lift(a)
		s.lift(b)
		t.equal(s.isAssisting(), false)
		s = assisted()
		a, b = s.touch(FREE), s.touch(FREE + Vector2.new(60, 0))
		s.move(a, -100)
		s.move(b, 50)
		t.near(select(1, s.angles()), 20, 0.1)
		s.lift(a)
		s.lift(b)
		s.drag(-100)
		t.near(select(1, s.angles()), 55, 0.1, "depois da pinça um dedo volta a girar")
	end)

	t.test("com alvo travado quem gira é o Lock-on, e arrastar não conta como falha", function()
		local s = boot()
		s.toggleLock()
		t.truthy(s.lock.targetPosition(), "travou")
		s.engine.run(2)
		local yaw = s.angles()
		s.drag(400)
		t.truthy(s.lock.targetPosition(), "ainda travado")
		t.equal(s.isAssisting(), false)
		t.near(select(1, s.angles()), yaw, 1, "continua no alvo")
		s.toggleLock()
		s.drag(100)
		t.equal(s.isAssisting(), false, "o que foi arrastado com o alvo não sobra para depois")
		s.toggleLock()
		s.engine.run(0.2)
		s.toggleLock()
		s.drag(100)
		t.equal(s.isAssisting(), false, "travar um alvo recomeça a conta")
		s.drag(30)
		t.equal(s.isAssisting(), true)
	end)

	t.test("a reserva já ligada não briga com o Lock-on e continua de onde ele parou", function()
		local s = assisted()
		s.drag(300)
		local before = s.angles()
		s.toggleLock()
		s.engine.run(0.1)
		s.toggleLock()
		local midway = s.angles()
		t.truthy(math.abs(midway - before) > 5, "estava girando até o alvo")
		s.engine.run(FRAME)
		t.near(select(1, s.angles()), midway, 0.1, "sem salto ao soltar no meio do giro")
		s.toggleLock()
		s.engine.run(2)
		local offset = s.lock.targetPosition() - s.camera.Focus.Position
		local aimed = math.deg(math.atan2(-offset.X, -offset.Z))
		t.truthy(math.abs(aimed - before) > 10, "o alvo está em outra direção")
		s.drag(200)
		t.near(select(1, s.angles()), aimed, 2, "o dedo não tira a câmera do alvo")
		s.toggleLock()
		local yaw = s.angles()
		s.engine.run(0.5)
		t.near(select(1, s.angles()), yaw, 0.1, "sem salto ao soltar")
		s.drag(-100)
		t.near(select(1, s.angles()), yaw + 35, 0.1)
	end)

	t.test("soltar o dedo para o giro, e outro dedo não o continua", function()
		local s = assisted()
		local finger = s.touch(FREE)
		s.move(finger, 50)
		s.move({ UserInputType = Enum.UserInputType.Touch, Position = FREE }, 200)
		t.near(select(1, s.angles()), 2.5, 0.1, "só o dedo que começou")
		s.lift({ UserInputType = Enum.UserInputType.Touch }) -- o de outro lugar
		s.move(finger, 50)
		s.lift(finger)
		t.near(select(1, s.angles()), -15, 0.1)
		s.engine.run(1)
		s.move(finger, 200)
		t.near(select(1, s.angles()), -15, 0.1)
	end)

	t.test("fora do modo Custom a câmera não é tocada, e depois a reserva segue dali", function()
		local s = assisted()
		s.camera.CameraType = Enum.CameraType.Scriptable
		s.look(140)
		s.drag(200, 30)
		t.near(select(1, s.angles()), 140, 0.01)
		s.camera.CameraType = Enum.CameraType.Custom
		s.engine.run(0.2)
		t.near(select(1, s.angles()), 140, 0.01, "sem voltar ao ângulo antigo")
		s = boot()
		s.camera.CameraType = Enum.CameraType.Scriptable
		s.drag(400)
		t.equal(s.isAssisting(), false, "e o arrasto não conta como falha")
	end)

	t.test("as medidas mostram FPS, toques livres e segurados, e qual câmera está em uso", function()
		local s = boot()
		s.drag(10)
		s.drag(10)
		s.drag(10, 0, FREE, true)
		s.engine.run(0.6)
		t.equal(s.readout(), "FPS 60  toques 2/1  câmera normal")
		s.drag(130)
		s.engine.run(0.6)
		t.equal(s.readout(), "FPS 60  toques 3/1  câmera reserva")
	end)

	print("Rustudio: cópia do cenário")

	t.test("cada peça fixa tem uma cópia só, mesmo depois de sair e voltar", function()
		local s = boot()
		local world = s.engine.workspace
		local function copies()
			local count = 0
			for _, item in world:GetChildren() do
				count += if item.Name == "CopiaLocal" then 1 else 0
			end
			return count
		end
		local before = copies()
		local part = s.engine.make("Part")
		part.Anchored = true
		local idle = #part.AncestryChanged.listeners
		for _ = 1, 3 do
			part.Parent = world
			t.equal(copies(), before + 1)
			t.equal(#part.AncestryChanged.listeners, idle + 1, "sem acumular conexões")
			part.Parent = nil
			t.equal(copies(), before)
		end
	end)
end
