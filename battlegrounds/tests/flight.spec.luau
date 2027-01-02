--!nocheck
-- Fase 3: voo, combate aéreo e Lock-on.
return function(shared, load, t, Engine)
	local Core = load(shared.Combat.CombatCore)
	local Aim = load(shared.Combat.Aim)
	local Hitbox = load(shared.Combat.Hitbox)
	local Kits = load(shared.Characters.Kits)
	local Config = load(shared.Config.Combat)

	local STEP = 1 / 60
	local BASIC = { kind = "Basic", jumpHeld = false, airborne = false }

	---------------------------------------------------------------- regras puras
	local function arena()
		local self = { now = 100, events = {}, inRange = true }
		self.core = Core.new({
			findTargets = function(attacker)
				return if self.inRange then { { id = 3 - attacker, facingAttacker = true } } else {}
			end,
		}, function(event)
			table.insert(self.events, event)
		end)
		local kit = Kits.get(Kits.DEFAULT)
		self.a, self.b = Core.add(self.core, 1, kit, self.now), Core.add(self.core, 2, kit, self.now)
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
		function self.fly(id, on)
			return self.ask(id, { kind = "Flight", on = on })
		end
		function self.actions()
			local ids = {}
			for _, event in self.events do
				if event.kind == "Action" then
					table.insert(ids, (event.attack.id:gsub("^.-%.", "")))
				end
			end
			return table.concat(ids, " ")
		end
		Core.tick(self.core, self.now)
		return self
	end

	print("Voo: regras")

	t.test("liga só com o lutador livre; desliga também durante um golpe", function()
		local s = arena()
		s.ask(1, { kind = "Block", held = true })
		t.equal(s.fly(1, true), "Rejected")
		s.ask(1, { kind = "Block", held = false })
		t.equal(s.fly(1, true), "Started")
		t.equal(s.a.flying, true)
		s.ask(1, BASIC)
		t.equal(s.fly(1, false), "Started")
		t.equal(s.a.flying, false)
	end)

	t.test("stun não encerra o voo, e desligá-lo não serve de fuga", function()
		local s = arena()
		s.fly(1, true)
		s.fly(2, true)
		s.ask(1, BASIC)
		s.run(0.2)
		t.equal(s.b.state, "Stunned")
		t.equal(s.b.flying, true)
		t.truthy(s.fly(2, false) ~= "Started")
		t.equal(s.b.flying, true)
	end)

	t.test("derrubada e morte encerram o voo", function()
		for _, how in { "queda", "morte" } do
			local s = arena()
			s.fly(2, true)
			if how == "morte" then
				Core.kill(s.core, 2, s.now)
			else
				s.run(1.4, function() s.ask(1, BASIC) end)
				t.equal(s.b.state, "Ragdolled")
			end
			t.equal(s.b.flying, false, how)
		end
	end)

	t.test("tocar o chão encerra o voo, mas só depois de ter decolado", function()
		local s = arena()
		s.fly(1, true)
		Core.reportAirborne(s.core, 1, false, s.now + 0.1)
		t.equal(s.a.flying, true, "ainda decolando")
		Core.reportAirborne(s.core, 1, true, s.now + 0.2)
		for _, start in { 0.3, 0.45 } do -- dois raspões seguidos não se somam
			Core.reportAirborne(s.core, 1, false, s.now + start)
			Core.reportAirborne(s.core, 1, false, s.now + start + Config.Flight.LandTime - 0.01)
			t.equal(s.a.flying, true, "raspão")
			Core.reportAirborne(s.core, 1, true, s.now + start + Config.Flight.LandTime)
		end
		Core.reportAirborne(s.core, 1, false, s.now + 0.6)
		Core.reportAirborne(s.core, 1, false, s.now + 0.6 + Config.Flight.LandTime + 0.001)
		t.equal(s.a.flying, false, "pousou")
		s.fly(1, true)
		Core.reportAirborne(s.core, 1, false, s.now + Config.Flight.LiftTimeout + 0.01)
		t.equal(s.a.flying, false, "nunca saiu do chão")
	end)

	t.test("repetir o pedido de voo não perde a decolagem nem segura ninguém no chão", function()
		local s = arena()
		s.fly(1, true)
		Core.reportAirborne(s.core, 1, true, s.now + 0.1)
		s.now += 0.2
		local asked = s.now
		s.fly(1, true) -- pousou e decolou de novo antes de o servidor ver o pouso
		Core.reportAirborne(s.core, 1, false, s.now + 0.1)
		Core.reportAirborne(s.core, 1, false, s.now + 0.1 + Config.Flight.LandTime + 0.01)
		t.equal(s.a.flying, true, "não perde a decolagem")
		s.now += 0.6
		s.fly(1, true) -- parado no chão, insistindo
		Core.reportAirborne(s.core, 1, false, asked + Config.Flight.LiftTimeout + 0.01)
		t.equal(s.a.flying, false, "o prazo não recomeça")
	end)

	t.test("em voo a sequência é a aérea, termina em downslam e não tem brecha", function()
		local s = arena()
		s.fly(1, true)
		s.fly(2, true)
		s.run(0.2, function() s.ask(1, BASIC) end)
		s.run(1.05, function()
			s.ask(1, { kind = "Basic", jumpHeld = true, airborne = false })
			t.truthy(s.b.state ~= "Free", "vítima ficou livre no meio")
		end)
		t.equal(s.actions(), "M1Air_1 M1Air_2 M1Air_3 Downslam")
		t.equal(s.b.state, "Ragdolled")
	end)

	t.test("decolar no meio da sequência continua a contagem", function()
		local s = arena()
		s.inRange = false
		s.ask(1, BASIC)
		s.run(0.42)
		s.fly(1, true)
		s.ask(1, BASIC)
		t.equal(s.actions(), "M1_1 M1Air_2")
	end)

	t.test("o voo viaja na correção, e o golpe aéreo forçado avança a sequência", function()
		local s = arena()
		s.fly(1, true)
		Core.applySnapshot(s.core, 2, Core.snapshot(s.a), s.now)
		t.equal(s.b.flying, true)
		Core.forceAction(s.core, 2, s.b.kit.basics.air[2], s.now, s.now)
		t.equal(s.b.chainStep, 2)
	end)

	---------------------------------------------------------------- geometria
	print("Voo: mira")

	t.test("no chão a mira é horizontal; em voo acompanha o corpo, com limite", function()
		local function look(pitch)
			return CFrame.new(0, 10, 0) * CFrame.Angles(math.rad(pitch), 0, 0)
		end
		t.near(Aim.direction(look(40), false).Y, 0, 1e-6)
		t.near(Aim.direction(look(40), true).Y, math.sin(math.rad(40)), 1e-4)
		t.near(Aim.direction(look(85), true).Y, math.sin(math.rad(Config.Flight.MaxPitch)), 1e-4)
		for _, pitch in { 90, -90 } do
			local aim = Aim.direction(look(pitch), true)
			t.near(aim.Magnitude, 1, 1e-4, "nunca NaN")
		end
	end)

	t.test("caixa inclinada acerta na diagonal, e só em voo", function()
		local size, offset = Vector3.new(5, 5, 6), Vector3.new(0, 0, -3)
		local root = CFrame.new(0, 30, 0) * CFrame.Angles(math.rad(50), 0, 0)
		local above = Vector3.new(0, 36, -5)
		t.truthy(Hitbox.capsuleOverlaps(Hitbox.boxCFrame(root, offset, true), size, above))
		t.truthy(not Hitbox.capsuleOverlaps(Hitbox.boxCFrame(root, offset, false), size, above))
		local below = Vector3.new(0, 24, -5)
		t.truthy(not Hitbox.capsuleOverlaps(Hitbox.boxCFrame(root, offset, true), size, below))
	end)

	t.test("propriedade: caixa inclinada concorda com a força bruta", function()
		local seed = 7
		local function random(low, high)
			seed = (seed * 16807) % 2147483647
			return low + (high - low) * seed / 2147483647
		end
		local size, checked = Vector3.new(5, 6, 9), { [true] = 0, [false] = 0 }
		for _ = 1, 400 do
			local root = CFrame.new(0, 50, 0) * CFrame.Angles(0, random(-3, 3), 0) * CFrame.Angles(random(-1, 1), 0, 0)
			local box = Hitbox.boxCFrame(root, Vector3.new(0, 0, -4.5), true)
			local center = Vector3.new(random(-10, 10), 50 + random(-10, 10), random(-10, 10))
			local best = math.huge
			for step = -50, 50 do
				local p = box:PointToObjectSpace(center + Vector3.new(0, Hitbox.BODY_HALF_HEIGHT * step / 50, 0))
				local d = Vector3.new(
					math.max(math.abs(p.X) - size.X / 2, 0),
					math.max(math.abs(p.Y) - size.Y / 2, 0),
					math.max(math.abs(p.Z) - size.Z / 2, 0)
				)
				best = math.min(best, d.Magnitude)
			end
			if math.abs(best - Hitbox.BODY_RADIUS) > 0.05 then
				local expected = best < Hitbox.BODY_RADIUS
				t.equal(Hitbox.capsuleOverlaps(box, size, center), expected, `distância {best}`)
				checked[expected] += 1
			end
		end
		t.truthy(checked[true] > 40 and checked[false] > 40, "casos dos dois tipos")
	end)

	---------------------------------------------------------------- servidor + cliente
	local AIR = CFrame.new(-50, 26, -35.5) -- na altura do boneco voador, de frente para ele

	local function boot(options)
		options = options or {}
		if options.latency and options.latency > 0 then
			options.split = true
		end
		local engine = Engine.new(options)
		engine.spawn = Vector3.new(60, 3, 60)
		engine.start()
		engine.run(1)
		local s = { engine = engine, camera = engine.workspace.CurrentCamera }
		local registry = engine.server.require(engine.serverTree.FighterRegistry)
		s.registry = registry
		s.service = engine.server.require(engine.serverTree.Systems.CombatService)
		local guard = engine.server.require(engine.serverTree.Systems.MovementGuard)
		local controllers = engine.clientTree.Controllers
		s.lock = engine.client.require(controllers.LockOnController)
		s.combat = engine.client.require(controllers.CombatController)
		function s.me() return registry.fromPlayer(engine.player) end
		function s.dummy(text)
			for _, record in registry.all() do
				if record.model.Name:find(text, 1, true) then
					return record
				end
			end
		end
		function s.server(record) return s.service.fighter(record or s.me()) end
		function s.client() return s.combat.fighter() end
		function s.place(frame)
			local me = s.me()
			engine.setBody(me.root, frame)
			me.root.AssemblyLinearVelocity = Vector3.zero
			engine.as("server", function() guard.rebase(me) end)
		end
		function s.tap(name)
			engine.press(name, true)
			engine.press(name, false)
		end
		function s.takeOff(frame)
			if frame then
				s.place(frame)
			end
			s.tap("Flight")
			engine.run(0.35)
		end
		function s.marker() return engine.player.PlayerGui:FindFirstChild("LockMarker") end
		function s.dummyHits(dummy)
			engine.as("server", function()
				s.service.request(dummy, { kind = "Basic", jumpHeld = false, airborne = false })
			end)
		end
		function s.hud() return engine.player.PlayerGui:FindFirstChild("FlightHud") end
		function s.lockButton()
			local hud = s.hud()
			return hud and hud:FindFirstChild("LockOn")
		end
		function s.toggleLock()
			engine.as("client", function() s.lockButton().Activated:Fire() end)
		end
		function s.look(pitch, yaw)
			s.camera.CFrame = CFrame.new(s.camera.CFrame.Position) * CFrame.Angles(0, yaw or 0, 0) * CFrame.Angles(pitch, 0, 0)
		end
		return s
	end

	print("Voo: Lock-on na tela")

	t.test("no chão o botão não existe, e a tecla não faz nada", function()
		local s = boot()
		t.equal(s.lockButton(), nil)
		s.tap("LockOn")
		s.engine.run(0.1)
		t.equal(s.lock.targetPosition(), nil)
		t.equal(s.lockButton(), nil)
	end)

	local exits = {
		["o botão de voo"] = function(s) s.tap("Flight") end,
		["pousar"] = function(s)
			s.engine.press("Descend", true)
			s.engine.run(1.5)
			s.engine.press("Descend", false)
		end,
		["ser derrubado"] = function(s)
			local dummy = s.dummy("Voando")
			s.engine.as("server", function()
				s.engine.setBody(s.me().root, dummy.root.CFrame * CFrame.new(0, 0, -4))
			end)
			s.engine.run(1.5, function()
				s.engine.as("server", function()
					s.service.request(dummy, { kind = "Basic", jumpHeld = false, airborne = false })
				end)
			end)
		end,
		["morrer"] = function(s)
			s.engine.as("server", function() s.me().humanoid.Health = 0 end)
			s.engine.run(0.3)
		end,
		["renascer sem morrer"] = function(s)
			s.engine.as("server", function() s.engine.player:LoadCharacterAsync() end)
		end,
	}
	for name, leave in exits do
		for _, latency in { 0, 0.12 } do
			t.test(`o botão aparece ao voar e some com o alvo: {name} ({latency * 2000} ms de ping)`, function()
				local s = boot({ latency = latency })
				s.takeOff(AIR)
				t.truthy(s.lockButton(), "aparece em voo")
				s.toggleLock()
				s.engine.run(0.2)
				t.truthy(s.lock.targetPosition(), "travou")
				t.truthy(s.marker())
				leave(s)
				s.engine.run(0.6)
				t.equal(s.marker(), nil, "sem marca no alvo")
				t.equal(s.hud(), nil, "sumiu da tela")
				t.equal(s.lock.targetPosition(), nil, "soltou o alvo")
				t.equal(s.client().flying, false)
				t.equal(s.server().flying, false)
				t.equal(s.me().model:GetAttribute("Flying"), false)
				-- Voar de novo funciona e começa sem alvo.
				s.engine.run(5)
				s.takeOff()
				t.truthy(s.lockButton(), "volta no próximo voo")
				t.equal(s.lock.targetPosition(), nil)
			end)
		end
	end

	t.test("sem toque, o botão Descer não aparece", function()
		for _, touch in { true, false } do
			local s = boot({ touch = touch })
			s.takeOff(AIR)
			t.equal(s.engine.player.PlayerGui:FindFirstChild("FlightTouch") ~= nil, touch)
			s.tap("Flight")
			s.engine.run(0.1)
			t.equal(s.engine.player.PlayerGui:FindFirstChild("FlightTouch"), nil, "some com o voo")
		end
	end)

	t.test("Descer para quando o dedo sai da tela, mesmo fora do botão", function()
		local s = boot()
		local root, listeners = s.me().root, #s.engine.touchEnded.listeners
		s.takeOff(CFrame.new(60, 90, 60))
		local finger = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin }
		local other = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.End }
		local before = root.Position.Y
		s.engine.as("client", function() s.engine.player.PlayerGui.FlightTouch.Descend.InputBegan:Fire(finger) end)
		s.engine.run(0.5)
		t.truthy(root.Position.Y < before - 10, "desce")
		before = root.Position.Y
		s.engine.as("client", function() s.engine.touchEnded:Fire(other) end)
		s.engine.run(0.3)
		t.truthy(root.Position.Y < before - 8, "outro dedo não interfere")
		s.engine.as("client", function() s.engine.touchEnded:Fire(finger) end)
		s.engine.run(0.6)
		before = root.Position.Y
		s.engine.run(0.5)
		t.near(root.Position.Y, before, 0.5, "parou")
		s.tap("Flight")
		t.equal(#s.engine.touchEnded.listeners, listeners, "nada fica escutando")
	end)

	t.test("pousar segurando Descer não atrapalha o próximo voo", function()
		local s = boot()
		s.takeOff()
		s.engine.press("Descend", true)
		s.engine.run(1.5)
		t.equal(s.client().flying, false)
		s.takeOff()
		s.engine.run(1)
		t.equal(s.client().flying, true)
		t.truthy(s.me().root.Position.Y > 6)
	end)

	t.test("em voo, R3 é só do Lock-on; no chão continua sendo da câmera", function()
		local s = boot()
		local function press()
			return s.engine.as("client", function()
				return s.engine.actions.LockOn("LockOn", Enum.UserInputState.Begin)
			end)
		end
		t.equal(press(), Enum.ContextActionResult.Pass)
		s.takeOff()
		t.equal(press(), Enum.ContextActionResult.Sink)
	end)

	print("Voo: movimento")

	t.test("decolar caindo perto do chão não acaba na hora", function()
		local s = boot()
		s.place(CFrame.new(60, 7.5, 60))
		s.me().root.AssemblyLinearVelocity = Vector3.new(0, -34, 0)
		s.tap("Flight")
		s.engine.run(0.8)
		t.equal(s.client().flying, true)
		t.equal(s.server().flying, true)
		t.truthy(s.me().root.Position.Y > 6, `parou a {s.me().root.Position.Y}`)
	end)

	for _, move in { "Dash", "Ability1", "Ability3" } do
		t.test(`{move} para cima junto do teto não passa dele nem é puxado de volta`, function()
			local s = boot()
			local root = s.me().root
			s.takeOff(CFrame.new(60, Config.Flight.Ceiling - 3, 60))
			s.look(math.rad(70))
			s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
			s.engine.run(0.5)
			s.tap(move)
			local last, highest, drop = root.Position.Y, 0, 0
			s.engine.run(1.5, function()
				drop = math.max(drop, last - root.Position.Y)
				last = root.Position.Y
				highest = math.max(highest, last)
			end)
			t.truthy(highest < Config.Flight.Ceiling + 3, `subiu a {highest}`)
			t.truthy(drop < 1, `caiu {drop} num quadro`)
		end)
	end

	t.test("quem vai parar acima do teto desce e continua no controle", function()
		for _, height in { 8, 40 } do
			local s = boot()
			local root = s.me().root
			s.takeOff(CFrame.new(60, Config.Flight.Ceiling + height, 60))
			s.engine.run(1.5)
			t.truthy(root.Position.Y < Config.Flight.Ceiling + 1, `ficou a {root.Position.Y}`)
			local before = root.Position.Y
			s.engine.press("Descend", true)
			s.engine.run(0.6)
			t.truthy(root.Position.Y < before - 15, "ainda dá para descer")
		end
	end)

	t.test("ligar e desligar o voo sem parar não libera velocidade", function()
		for _, step in { Vector3.new(0, 0, 2.4), Vector3.new(0, 2.4, 0) } do
			local s = boot()
			local me = s.me()
			s.takeOff(CFrame.new(60, 20, 60))
			local start, frame = me.root.Position, 0
			s.engine.run(1.2, function()
				frame += 1
				if frame % 3 == 0 then
					s.engine.as("server", function()
						s.service.request(me, { kind = "Flight", on = not s.server().flying })
					end)
				end
				me.root.CFrame += step
			end)
			local moved = (me.root.Position - start).Magnitude
			t.truthy(moved < 115, `avançou {moved}`)
		end
	end)

	t.test("derrubado ou atordoado, o Humanoid não fica preso em Physics", function()
		local s = boot()
		local me, dummy = s.me(), s.dummy("Voando")
		local physics = Enum.HumanoidStateType.Physics
		s.place(dummy.root.CFrame * CFrame.new(0, 0, -4))
		me.humanoid:ChangeState(physics) -- sobra de um stun anterior, no ar
		s.dummyHits(dummy)
		local stunned = false
		s.engine.run(0.4, function()
			if not stunned and s.server().state == "Stunned" then
				stunned = true
				t.truthy(me.humanoid:GetState() ~= physics, "o servidor recuperou o corpo")
				me.humanoid:ChangeState(physics)
			end
		end)
		t.truthy(stunned)
		s.engine.run(1.5)
		t.equal(s.client().state, "Free")
		t.truthy(me.humanoid:GetState() ~= physics, "o cliente recuperou o corpo")
	end)

	t.test("decola do chão, sobe, avança, desce e pousa", function()
		local s = boot()
		local root = s.me().root
		s.takeOff()
		t.truthy(root.Position.Y > 6, `decolou a {root.Position.Y}`)
		local hoverY = root.Position.Y
		s.engine.run(1)
		t.near(root.Position.Y, hoverY, 2.5, "paira sem cair")
		s.engine.keys.Space = true
		s.engine.run(1)
		s.engine.keys.Space = false
		t.truthy(root.Position.Y > hoverY + 25, "subiu")
		local before = root.Position
		s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
		s.engine.run(1)
		t.near(root.Position.Z, before.Z - 40, 6, "avançou na velocidade de voo")
		s.look(math.rad(-50))
		before = root.Position
		s.engine.run(0.5)
		t.truthy(root.Position.Y < before.Y - 8, "olhar para baixo mergulha")
		s.me().humanoid.MoveDirection = Vector3.zero
		s.engine.press("Descend", true)
		s.engine.run(2)
		t.equal(s.server().flying, false, "pousou")
		t.near(root.Position.Y, 3, 0.1)
		t.equal(s.me().humanoid:GetState() == Enum.HumanoidStateType.Physics, false)
	end)

	t.test("câmera pouco inclinada não faz descer ao avançar", function()
		local s = boot()
		s.takeOff(CFrame.new(60, 40, 60))
		s.look(math.rad(-11))
		s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
		local y = s.me().root.Position.Y
		s.engine.run(1)
		t.near(s.me().root.Position.Y, y, 0.5)
	end)

	for _, latency in { 0, 0.05, 0.12 } do
		t.test(`voar normalmente nunca é puxado de volta ({latency * 2000} ms de ping)`, function()
			local s = boot({ latency = latency })
			local me = s.me()
			s.takeOff(CFrame.new(60, 60, 60))
			local last, frame, flips = me.root.Position, 0, 0
			local wasFlying = true
			s.engine.run(25, function()
				frame += 1
				local angle = frame / 90
				me.humanoid.MoveDirection = Vector3.new(math.cos(angle), 0, math.sin(angle))
				s.look(math.sin(frame / 50) * 0.9, frame / 70)
				s.engine.keys.Space = frame % 200 < 60
				if frame % 400 > 385 and frame % 5 == 0 and not s.client().flying then
					s.tap("Flight") -- insiste: no meio de um golpe a decolagem é recusada
				elseif frame % 70 == 0 then
					s.engine.press("Dash", true)
				elseif frame % 130 == 0 and frame % 400 < 300 then
					s.engine.press("Basic", true)
				elseif frame % 130 == 80 then
					s.engine.press("Basic", false)
				elseif frame % 300 == 200 then
					s.engine.press("Block", true)
				elseif frame % 300 == 230 then
					s.engine.press("Block", false)
				elseif frame % 400 == 350 then
					s.tap("Flight")
				end
				-- Todo deslocamento tem de vir da própria velocidade; o que sobra é
				-- correção do servidor. Encostar no chão encurta só a descida.
				local moved = me.root.Position - last
				local extra = moved - me.root.AssemblyLinearVelocity / 60
				local flat = math.sqrt(extra.X ^ 2 + extra.Z ^ 2)
				t.truthy(flat < 0.6 and math.abs(moved.Y) < 6 and (moved.Y <= 0 or extra.Y < 0.6), `salto no quadro {frame}: {extra}`)
				last = me.root.Position
				if s.client().flying ~= wasFlying then
					wasFlying = not wasFlying
					flips += 1
				end
			end)
			t.truthy(flips >= 4, `ligou e desligou {flips} vezes`)
			s.engine.run(0.6)
			t.equal(s.client().flying, s.server().flying, "os dois lados concordam")
		end)
	end

	t.test("rápido demais ou acima do teto volta", function()
		local s = boot()
		local me = s.me()
		s.takeOff(CFrame.new(60, 60, 60))
		local start = me.root.Position
		s.engine.run(1.2, function() me.root.CFrame += Vector3.new(0, 0, 2.4) end) -- 144 studs/s
		t.truthy((me.root.Position - start).Magnitude < 110, `avançou {(me.root.Position - start).Magnitude}`)
		s.place(CFrame.new(60, Config.Flight.Ceiling - 5, 60))
		s.engine.keys.Space = true
		s.engine.run(2)
		t.truthy(me.root.Position.Y < Config.Flight.Ceiling + 1, "o voo legítimo para no teto")
		local highest = 0
		s.engine.run(1, function()
			-- Sobe devagar e anula o freio do voo legítimo: só o servidor pode impedir.
			local brake = math.max(0, me.root.Position.Y - Config.Flight.Ceiling) * 4 / 60
			me.root.CFrame += Vector3.new(0, 0.6 + brake, 0)
			highest = math.max(highest, me.root.Position.Y)
		end)
		t.truthy(highest < Config.Flight.Ceiling + 20, `subiu a {highest}`)
		s = boot()
		me = s.me()
		s.takeOff(CFrame.new(60, 10, 60))
		start = me.root.Position
		s.engine.run(1.2, function() me.root.CFrame += Vector3.new(0, 2.4, 0) end)
		t.truthy((me.root.Position - start).Magnitude < 115, `na vertical, {(me.root.Position - start).Magnitude}`)
	end)

	t.test("subir sem voo autorizado continua sendo pego", function()
		local s = boot()
		local me = s.me()
		local highest = 0
		s.engine.run(4, function()
			me.root.AssemblyLinearVelocity = Vector3.new(0, 30, 0)
			highest = math.max(highest, me.root.Position.Y)
		end)
		t.truthy(highest < 45, `chegou a {highest}`)
	end)

	t.test("pousar e decolar em seguida não perde a decolagem", function()
		for _, latency in { 0, 0.12 } do
			local s = boot({ latency = latency })
			s.takeOff(CFrame.new(60, 7, 60))
			s.engine.press("Descend", true)
			local landed = false
			s.engine.run(1, function()
				if not landed and not s.client().flying then
					landed = true
					s.engine.press("Descend", false)
					s.tap("Flight")
				end
			end)
			t.truthy(landed)
			s.engine.run(1)
			t.equal(s.client().flying, true, `cliente, {latency}`)
			t.equal(s.server().flying, true, `servidor, {latency}`)
		end
	end)

	t.test("raspar numa beira não desliga o voo; ficar nela desliga, dos dois lados", function()
		for _, latency in { 0, 0.05 } do
			local s = boot({ latency = latency })
			s.takeOff(CFrame.new(60, 30, 60))
			s.engine.run(0.5)
			local height = s.me().root.Position.Y
			local ledge = Engine.ramp(Vector3.new(0, height - 3.5, 1000), Vector3.new(0, 0, -1), 0)
			local function touch(seconds)
				s.engine.cast = ledge
				s.engine.run(seconds)
				s.engine.cast = nil
			end
			for _, seconds in { 1 / 60, 0.1 } do
				touch(seconds)
				s.engine.run(0.5)
				t.equal(s.client().flying, true, `cliente, {seconds} s`)
				t.equal(s.server().flying, true, `servidor, {seconds} s`)
			end
			touch(0.2)
			t.equal(s.client().flying, false, "cliente pousou")
			t.equal(s.server().flying, false, "servidor pousou")
		end
	end)

	t.test("o servidor decide: recusa e encerramento chegam ao cliente", function()
		local s = boot({ latency = 0.05 })
		s.engine.as("server", function()
			s.service.request(s.me(), { kind = "Block", held = true })
		end)
		s.tap("Flight")
		local refusedAt
		s.engine.run(0.3, function()
			local height = s.me().root.Position.Y
			if s.client().flying then
				return
			end
			refusedAt = refusedAt or height
			t.truthy(height < refusedAt + 0.6, `subiu no embalo de {refusedAt} para {height}`)
		end)
		t.equal(s.client().flying, false, "recusado")
		t.truthy(refusedAt > 4, `recusado ainda no chão, a {refusedAt}`)
		t.equal(s.lockButton(), nil)
		s.engine.as("server", function()
			s.service.request(s.me(), { kind = "Block", held = false })
			s.service.request(s.me(), { kind = "Flight", on = true })
		end)
		s.engine.run(0.6)
		t.equal(s.client().flying, true, "adota o que só o servidor sabia")
	end)

	print("Voo: combate aéreo")

	for _, latency in { 0, 0.05, 0.12 } do
		t.test(`segurar M1 em voo acerta a sequência aérea inteira ({latency * 2000} ms de ping)`, function()
			local s = boot({ latency = latency })
			local target = s.dummy("Voando")
			s.takeOff(AIR)
			local lowest = math.huge
			s.engine.press("Basic", true)
			s.engine.run(1.7, function()
				if s.server(target).state == "Stunned" then
					lowest = math.min(lowest, target.root.Position.Y)
				end
			end)
			s.engine.press("Basic", false)
			t.near(target.humanoid.Health, 100 - 3.5 - 3.5 - 4 - 6, 0.01, "vida")
			t.truthy(lowest > 22, `a vítima atordoada não cai: {lowest}`)
			t.equal(s.server(target).state, "Ragdolled")
			t.equal(target.flying, false)
			s.engine.run(6)
			t.equal(target.flying, true, "o boneco volta a voar")
		end)
	end

	t.test("apanhar em voo: paira atordoado e continua voando depois", function()
		for _, latency in { 0, 0.12 } do
			local s = boot({ latency = latency })
			local me, dummy = s.me(), s.dummy("Voando")
			s.takeOff(dummy.root.CFrame * CFrame.new(0, 0, -4.5))
			local height = me.root.Position.Y
			local stunned, lowest = false, math.huge
			s.engine.as("server", function()
				s.service.request(dummy, { kind = "Basic", jumpHeld = false, airborne = false })
			end)
			s.engine.run(1.2, function()
				stunned = stunned or s.client().state == "Stunned"
				lowest = math.min(lowest, me.root.Position.Y)
			end)
			t.truthy(stunned and me.humanoid.Health < 100)
			t.truthy(lowest > height - 2, `caiu de {height} a {lowest}`)
			t.equal(s.client().flying, true)
			t.equal(s.server().flying, true)
			t.equal(me.inCustody, false)
			s.engine.keys.Space = true
			s.engine.run(0.5)
			t.truthy(me.root.Position.Y > height + 8, "voltou a controlar o voo")
		end
	end)

	t.test("bloqueio em voo protege de frente; sem ele o mesmo golpe acerta", function()
		for _, blocks in { true, false } do
			local s = boot()
			local me, dummy = s.me(), s.dummy("Voando")
			s.takeOff(dummy.root.CFrame * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0)) -- frente a frente
			if blocks then
				s.engine.press("Block", true)
			end
			s.engine.run(0.2)
			s.dummyHits(dummy)
			s.engine.run(0.5)
			t.equal(me.humanoid.Health == 100, blocks)
			t.equal(s.server().flying, true)
		end
	end)

	t.test("investida em voo segue a mira para cima", function()
		local s = boot()
		s.takeOff(CFrame.new(60, 60, 60))
		s.look(math.rad(57))
		s.engine.run(0.4)
		local y = s.me().root.Position.Y
		s.tap("Ability1")
		s.engine.run(0.4)
		t.truthy(s.me().root.Position.Y > y + 5, `subiu {s.me().root.Position.Y - y}`)
	end)

	t.test("Phantom Step em voo não escolhe quem está muito acima ou abaixo da mira", function()
		local s = boot()
		s.takeOff(CFrame.new(-50, 46, -35))
		s.look(0)
		s.tap("Ability3")
		s.engine.run(0.3)
		t.near(s.me().root.Position.Y, 46, 2)
	end)

	t.test("Phantom Step em voo sem alvo avança reto, e a parede o para antes dela", function()
		for _, case in { { advance = 14 }, { advance = 5, wall = 107 } } do
			local s = boot()
			s.takeOff(CFrame.new(100, 30, 100) * CFrame.Angles(0, math.rad(-90), 0))
			s.look(0, math.rad(-90))
			local start = s.me().root.Position
			s.engine.wall = case.wall
			s.tap("Ability3")
			s.engine.run(0.7)
			t.near(s.me().root.Position.X - start.X, case.advance, 0.6, `parede em {case.wall}`)
			t.near(s.me().root.Position.Y, start.Y, 2, "altura")
		end
	end)

	t.test("com alvo travado, o golpe já começado não persegue; o seguinte mira de novo", function()
		local s = boot()
		local me, dummy = s.me(), s.dummy("Voando")
		s.takeOff(CFrame.new(-50, 26, -22))
		s.toggleLock()
		s.engine.run(0.6)
		s.tap("Ability4")
		s.engine.run(0.1)
		local look = me.root.CFrame.LookVector
		s.engine.setBody(dummy.root, dummy.root.CFrame + Vector3.new(15, 0, 0))
		s.engine.run(0.8)
		t.equal(s.client().state, "Attacking")
		t.truthy(me.root.CFrame.LookVector:Dot(look) > 0.999, "não acompanhou")
		t.equal(dummy.humanoid.Health, 100, "o raio passou longe")
		s.engine.run(0.6)
		local toward = (s.lock.targetPosition() - me.root.Position).Unit
		t.truthy(me.root.CFrame.LookVector:Dot(toward) > 0.98, "livre, volta a mirar")
	end)

	t.test("na sequência de M1 travada, cada golpe mira de novo", function()
		local s = boot()
		local me, dummy = s.me(), s.dummy("Voando")
		s.takeOff(CFrame.new(-50, 26, -22))
		s.toggleLock()
		s.engine.run(0.6)
		s.engine.press("Basic", true)
		s.engine.run(0.1)
		s.engine.setBody(dummy.root, dummy.root.CFrame + Vector3.new(15, 0, 0))
		s.engine.run(0.5)
		local toward = (s.lock.targetPosition() - me.root.Position).Unit
		t.truthy(me.root.CFrame.LookVector:Dot(toward) > 0.95)
	end)

	t.test("dash em voo segue a mira para cima, e o lateral mantém a altura", function()
		local s = boot()
		local root = s.me().root
		s.takeOff(CFrame.new(60, 60, 60))
		s.look(math.rad(52))
		s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
		s.engine.run(1 / 60)
		local start = root.Position
		s.engine.press("Dash", true)
		s.engine.run(0.3)
		local moved = root.Position - start
		t.truthy(moved.Y > 8 and moved.Z < -8, `{moved}`)
		s.me().humanoid.MoveDirection = Vector3.new(1, 0, 0)
		s.engine.run(1 / 60)
		start = root.Position
		s.engine.press("Dash", true)
		t.equal(s.client().state, "Dashing")
		s.engine.run(0.24)
		moved = root.Position - start
		t.truthy(moved.X > 8, `{moved}`)
		t.near(moved.Y, 0, 0.5)
	end)

	t.test("lançado em voo sobe, cai com a gravidade, e o golpe seguinte o segura", function()
		local s = boot()
		local target = s.dummy("Voando")
		s.takeOff(AIR)
		local top = 0
		s.tap("Ability2")
		s.engine.run(0.5, function() top = math.max(top, target.root.Position.Y) end)
		t.truthy(top > 32, `subiu a {top}`)
		t.equal(target.launched, true)
		s.tap("Ability3")
		s.engine.run(0.42)
		t.equal(target.launched, false, "Phantom Step o segurou")
		local held = target.root.Position.Y
		s.engine.run(0.3)
		t.near(target.root.Position.Y, held, 1.5)
	end)

	for _, latency in { 0, 0.12 } do
		t.test(`habilidades acertam na diagonal com o alvo travado ({latency * 2000} ms de ping)`, function()
			for slot, distance in { 5, 4, 20, 26 } do
				local s = boot({ latency = latency })
				local target = s.dummy("Voando")
				-- Acima e à frente do alvo, a 45 graus.
				local offset = distance / math.sqrt(2)
				s.takeOff(CFrame.new(-50, 26 + offset, -40 + offset))
				s.toggleLock()
				s.engine.run(0.6)
				local look = s.me().root.CFrame.LookVector
				t.truthy(look.Y < -0.5, `o corpo mira o alvo: {look}`)
				s.tap(`Ability{slot}`)
				s.engine.run(1.4)
				t.truthy(target.humanoid.Health < 100, `habilidade {slot} errou`)
			end
		end)
	end

	t.test("Phantom Step em voo chega atrás e na altura do alvo", function()
		local s = boot({ latency = 0.05 })
		local me, target = s.me(), s.dummy("Voando")
		s.takeOff(CFrame.new(-50, 40, -26))
		s.toggleLock()
		s.engine.run(0.6)
		s.tap("Ability3")
		s.engine.run(0.3)
		t.near(me.root.Position.Y, target.root.Position.Y, 2)
		t.truthy(me.root.Position.Z < target.root.Position.Z, "às costas dele")
		s.engine.run(0.8)
		t.equal(s.client().flying, true)
	end)

	print("Lock-on: câmera e alvo")

	t.test("a câmera gira até o alvo aos poucos, sem salto, e soltar não a move", function()
		local s = boot()
		s.takeOff(CFrame.new(-50, 26, 0))
		s.look(0, math.rad(170)) -- de costas para o alvo
		s.engine.run(1 / 60)
		s.toggleLock()
		local last, biggest = s.camera.CFrame.LookVector, 0
		s.engine.run(1.5, function()
			local look = s.camera.CFrame.LookVector
			biggest = math.max(biggest, math.acos(math.clamp(look:Dot(last), -1, 1)))
			last = look
		end)
		t.truthy(math.deg(biggest) < 5, `maior giro num quadro: {math.deg(biggest)} graus`)
		local toward = (s.lock.targetPosition() - s.camera.Focus.Position).Unit
		t.truthy(last:Dot(toward) > 0.95, "terminou no alvo")
		t.near(s.camera.CFrame.RightVector.Y, 0, 1e-3, "sem entortar")
		s.toggleLock()
		t.equal(s.lock.targetPosition(), nil)
		s.engine.run(0.3)
		t.truthy(s.camera.CFrame.LookVector:Dot(last) > 0.999, "ficou onde estava")
	end)

	t.test("escolhe quem está no centro da tela", function()
		local s = boot()
		s.takeOff(CFrame.new(-14, 14, 0))
		for _, case in { { "Parado", CFrame.new(-14, 3, -24) }, { "Voando", CFrame.new(-50, 26, -40) } } do
			local target = s.dummy(case[1])
			local offset = target.root.Position - s.camera.Focus.Position
			s.look(math.atan2(offset.Y, math.sqrt(offset.X ^ 2 + offset.Z ^ 2)), math.atan2(-offset.X, -offset.Z))
			s.toggleLock()
			t.truthy((s.lock.targetPosition() - target.root.Position).Magnitude < 0.1, case[1])
			s.toggleLock()
		end
	end)

	t.test("solta quem morreu, quem sumiu e quem ficou longe", function()
		for _, how in { "morreu", "sumiu", "longe" } do
			local s = boot()
			local target = s.dummy("Voando")
			s.takeOff(AIR)
			s.toggleLock()
			s.engine.run(0.1)
			t.truthy(s.lock.targetPosition())
			if how == "morreu" then
				target.humanoid.Health = 0
			elseif how == "sumiu" then
				target.model:Destroy()
			else
				target.root.CFrame = CFrame.new(-50, 26, 400)
			end
			s.engine.run(0.1)
			t.equal(s.lock.targetPosition(), nil, how)
			t.equal(s.marker(), nil, how)
			t.truthy(s.lockButton(), "ainda voando")
		end
	end)

	-- De frente, e quase na vertical, acima da inclinação que o corpo alcança.
	for _, from in { CFrame.new(-50, 26, -10), CFrame.new(-50, 90, -28) } do
		t.test(`travado e avançando de {from.Position}, chega no alvo sem tremer nem dar voltas`, function()
			local s = boot()
			local root = s.me().root
			s.takeOff(from)
			s.toggleLock()
			s.me().humanoid.MoveDirection = Vector3.new(0, 0, -1)
			local target = s.dummy("Voando").root
			local turned = 1
			local function watch()
				turned = math.min(turned, -root.CFrame.LookVector.Z / math.max(0.01, 1 - root.CFrame.LookVector.Y ^ 2) ^ 0.5)
			end
			s.engine.run(4, watch)
			local walked, last = 0, root.Position
			s.engine.run(1, function()
				watch()
				walked += (root.Position - last).Magnitude
				last = root.Position
			end)
			t.truthy(turned > 0.9, `o corpo virou: {turned}`)
			t.truthy(walked < 1.5, `tremeu {walked} studs em um segundo`)
			local distance = (root.Position - target.Position).Magnitude
			t.truthy(distance < 5 and distance > 2.5, `parou a {distance}`)
		end)
	end

	t.test("a câmera gira pelo lado mais curto", function()
		local s = boot()
		local dummy = s.dummy("Voando").root.Position
		s.takeOff(CFrame.new(dummy - Vector3.new(math.sin(math.rad(10)), 0, math.cos(math.rad(10))) * 20))
		s.look(0, math.rad(170)) -- o alvo está a 190 graus, ou seja, 20 de distância
		s.engine.run(1 / 60)
		s.toggleLock()
		t.truthy((s.lock.targetPosition() - dummy).Magnitude < 3, "travou no boneco certo")
		local last, total = s.camera.CFrame.LookVector, 0
		s.engine.run(1, function()
			local look = s.camera.CFrame.LookVector
			total += math.acos(math.clamp(look:Dot(last), -1, 1))
			last = look
		end)
		t.truthy(math.deg(total) < 45, `girou {math.deg(total)} graus`)
	end)

	t.test("perto do alvo a câmera espera, e volta a girar aos poucos", function()
		for flat, limit in { [2] = 0.1, [4.3] = 1 } do
			local s = boot()
			local dummy = s.dummy("Voando").root.Position
			s.takeOff(CFrame.new(dummy + Vector3.new(0, 0, flat)))
			s.look(0, math.rad(170))
			s.engine.run(1 / 60)
			s.toggleLock()
			t.truthy((s.lock.targetPosition() - dummy).Magnitude < 3, "travou no boneco certo")
			local before = s.camera.CFrame.LookVector
			s.engine.run(1 / 60)
			local turn = math.deg(math.acos(math.clamp(s.camera.CFrame.LookVector:Dot(before), -1, 1)))
			t.truthy(turn < limit, `a {flat} studs girou {turn} graus num quadro`)
		end
	end)

	t.test("quem assiste vê o voo pelos atributos", function()
		local s = boot()
		t.equal(s.dummy("Voando").model:GetAttribute("Flying"), true)
		t.equal(s.dummy("Parado").model:GetAttribute("Flying"), false)
	end)
end
