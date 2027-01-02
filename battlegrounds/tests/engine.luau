--!nocheck
-- Simulador mínimo do Roblox para testar o servidor e o cliente de ponta a ponta
-- fora do Studio: instâncias, sinais, task, relógio virtual, remotes com
-- latência e uma física de brinquedo (chão plano, gravidade, LinearVelocity).
--
-- NÃO substitui o Studio. Ele pega erro de lógica, de ordem e de API usada
-- errado no nosso código; não diz nada sobre a física, a rede ou o visual reais.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Vector3, RealCFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum

local Engine = {}

-- lookAt/lookAlong do Lune invertem o eixo; aqui seguem a convenção do Roblox.
local CFrameApi = setmetatable({}, { __index = RealCFrame })
function CFrameApi.lookAlong(position, direction, up)
	local back = -direction.Unit
	local right = (up or Vector3.new(0, 1, 0)):Cross(back).Unit
	return RealCFrame.fromMatrix(position, right, back:Cross(right), back)
end
function CFrameApi.lookAt(from, to)
	return CFrameApi.lookAlong(from, to - from)
end

function Engine.new(options)
	options = options or {}
	local latency = options.latency or 0
	local engine = { now = 1000, warnings = {}, traffic = { toServer = 0, toClient = 0 } }

	---------------------------------------------------------------- agendador
	local scheduled = {}
	local function resume(thread, ...)
		local ok, message = coroutine.resume(thread, ...)
		if not ok then
			error(`{message}\n{debug.traceback(thread)}`, 0)
		end
	end
	-- Com options.split, o corpo do jogador tem duas versões, como no Roblox: a do
	-- dono (cliente) e a que o servidor conhece, atrasada pela rede. "side" diz de
	-- que lado o código está rodando; tarefas agendadas herdam o lado.
	local function at(time, callback)
		local side = engine.side
		table.insert(scheduled, { time = time, callback = function()
			local before = engine.side
			engine.side = side
			callback()
			engine.side = before
		end })
	end
	function engine.as(side, callback)
		local before = engine.side
		engine.side = side
		local result = callback()
		engine.side = before
		return result
	end
	local task = {}
	function task.spawn(callback, ...)
		local thread = if type(callback) == "thread" then callback else coroutine.create(callback)
		resume(thread, ...)
		return thread
	end
	function task.defer(callback, ...)
		local arguments = table.pack(...)
		at(engine.now, function()
			task.spawn(callback, table.unpack(arguments, 1, arguments.n))
		end)
	end
	function task.delay(seconds, callback, ...)
		local arguments = table.pack(...)
		at(engine.now + seconds, function()
			task.spawn(callback, table.unpack(arguments, 1, arguments.n))
		end)
	end
	function task.wait(seconds)
		local thread = coroutine.running()
		at(engine.now + (seconds or 0), function()
			resume(thread, seconds)
		end)
		return coroutine.yield()
	end

	---------------------------------------------------------------- sinais
	local function newSignal()
		local signal = { listeners = {} }
		function signal:Connect(callback)
			local connection = { Connected = true }
			local entry = { connection, callback }
			table.insert(signal.listeners, entry) -- lista: a ordem não pode variar entre execuções
			function connection:Disconnect()
				if connection.Connected then
					connection.Connected = false
					table.remove(signal.listeners, table.find(signal.listeners, entry))
				end
			end
			return connection
		end
		function signal:Once(callback)
			local connection
			connection = signal:Connect(function(...)
				connection:Disconnect()
				callback(...)
			end)
			return connection
		end
		function signal:Wait()
			local thread = coroutine.running()
			signal:Once(function(...)
				resume(thread, ...)
			end)
			return coroutine.yield()
		end
		function signal:Fire(...)
			for _, entry in table.clone(signal.listeners) do
				if entry[1].Connected then
					task.spawn(entry[2], ...)
				end
			end
		end
		return signal
	end

	---------------------------------------------------------------- instâncias
	local PARENT_CLASS = {
		Part = "BasePart", BasePart = "PVInstance", Model = "PVInstance", SpawnLocation = "Part",
		TextButton = "GuiButton", GuiButton = "GuiObject", ScreenGui = "LayerCollector",
		LinearVelocity = "Constraint", AlignOrientation = "Constraint", BallSocketConstraint = "Constraint", Motor6D = "JointInstance",
	}
	local EVENTS = {
		RemoteEvent = { "OnServerEvent", "OnClientEvent" },
		Humanoid = { "Died" },
		Player = { "CharacterAdded", "CharacterRemoving" },
		TextButton = { "Activated", "InputBegan", "InputEnded" },
	}
	local DEFAULTS = {
		Part = function(p)
			p.Size, p.CFrame = Vector3.new(4, 1, 2), RealCFrame.new()
			p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			p.CanCollide, p.Anchored = true, false
		end,
		Attachment = function(p) p.CFrame, p.Position = RealCFrame.new(), Vector3.zero end,
		Humanoid = function(p)
			p.Health, p.MaxHealth, p.WalkSpeed, p.JumpPower = 100, 100, 16, 50
			p.MoveDirection, p.Jump, p.PlatformStand, p.AutoRotate = Vector3.zero, false, false, true
			p.CameraOffset = Vector3.zero
			p.FloorMaterial = Enum.Material.Grass
		end,
		Motor6D = function(p) p.Enabled, p.Transform = true, RealCFrame.new() end,
		LinearVelocity = function(p) p.VectorVelocity, p.MaxAxesForce = Vector3.zero, Vector3.zero end,
		ScreenGui = function(p)
			p.AbsoluteSize = engine.workspace.CurrentCamera.ViewportSize
			p.Enabled = true
		end,
		Frame = function(p) p.Visible = true end,
		TextButton = function(p) p.Visible, p.Active, p.BackgroundTransparency = true, true, 0 end,
	}

	local Instance = {}
	local tagSignals, tagged = { added = {}, removed = {} }, {}
	-- Como no Roblox, cada etiqueta tem o seu sinal.
	local function tagSignal(kind, tag)
		tagSignals[kind][tag] = tagSignals[kind][tag] or newSignal()
		return tagSignals[kind][tag]
	end
	local methods = {}
	local meta = {}

	local function isA(class, wanted)
		while class do
			if class == wanted then
				return true
			end
			class = PARENT_CLASS[class]
		end
		return wanted == "Instance"
	end
	local function raw(instance)
		return rawget(instance, "__state")
	end

	function meta.__index(self, key)
		local state = raw(self)
		if methods[key] then
			return methods[key]
		end
		if key == "Parent" then
			return state.parent
		elseif key == "ClassName" then
			return state.class
		elseif state.split and engine.side == "server" and state.owner ~= "server" and (key == "CFrame" or key == "Position") then
			return if key == "CFrame" then state.serverFrame else state.serverFrame.Position
		elseif key == "Position" and isA(state.class, "BasePart") then
			return state.properties.CFrame.Position
		end
		local value = state.properties[key]
		if value ~= nil then
			return value
		end
		if state.events[key] then
			return state.events[key]
		end
		for _, child in state.children do
			if raw(child).properties.Name == key then
				return child
			end
		end
		return nil
	end
	local function inWorkspace(instance)
		while instance do
			if instance == engine.workspace then
				return true
			end
			instance = raw(instance).parent
		end
		return false
	end
	function meta.__newindex(self, key, value)
		local state = raw(self)
		if key == "Parent" then
			local old = state.parent
			if old then
				table.remove(raw(old).children, table.find(raw(old).children, self))
			end
			state.parent = value
			if value then
				table.insert(raw(value).children, self)
			end
			state.events.AncestryChanged:Fire(self, value)
			local added = engine.workspace and engine.workspace.DescendantAdded
			if added and #added.listeners > 0 and inWorkspace(self) then
				added:Fire(self)
				for _, item in methods.GetDescendants(self) do
					added:Fire(item)
				end
			end
			return
		elseif key == "Position" and isA(state.class, "BasePart") then
			state.properties.CFrame = RealCFrame.new(value) * state.properties.CFrame.Rotation
			return
		end
		if key == "CFrame" and state.split then
			if engine.side == "server" and state.owner ~= "server" then
				state.serverFrame = value
				at(engine.now + latency, function()
					-- Não está documentado que o dono sempre obedece a esta escrita:
					-- engine.ignoreServerFrames imita o caso em que não obedece.
					if state.owner ~= "server" and not engine.ignoreServerFrames then
						state.properties.CFrame = value
					end
				end)
				return
			elseif engine.side == "client" and state.owner == "server" then
				return -- o cliente não manda em corpo do servidor
			end
		end
		local before = state.properties[key]
		state.properties[key] = value
		if state.propertySignals[key] and before ~= value then
			state.propertySignals[key]:Fire()
		end
		if state.class == "Humanoid" and key == "Health" and value <= 0 and before > 0 then
			state.events.Died:Fire()
		end
	end

	function Instance.new(class)
		local self = setmetatable({
			__state = {
				class = class, parent = nil, children = {}, attributes = {}, attributeSignals = {}, propertySignals = {},
				properties = { Name = class }, events = { AncestryChanged = newSignal() },
			},
		}, meta)
		local state = raw(self)
		for _, name in EVENTS[class] or {} do
			state.events[name] = newSignal()
		end
		local default = DEFAULTS[if class == "SpawnLocation" then "Part" else class]
		if default then
			default(state.properties)
		end
		if class == "RemoteEvent" then
			engine.setupRemote(self)
		end
		return self
	end

	engine.make = Instance.new
	function methods:IsA(class) return isA(raw(self).class, class) end
	function methods:GetChildren() return table.clone(raw(self).children) end
	function methods:GetDescendants()
		local all = {}
		local function visit(node)
			for _, child in raw(node).children do
				table.insert(all, child)
				visit(child)
			end
		end
		visit(self)
		return all
	end
	function methods:FindFirstChild(name)
		for _, child in raw(self).children do
			if raw(child).properties.Name == name then
				return child
			end
		end
		return nil
	end
	function methods:FindFirstChildOfClass(class)
		for _, child in raw(self).children do
			if raw(child).class == class then
				return child
			end
		end
		return nil
	end
	function methods:FindFirstAncestorWhichIsA(class)
		local node = raw(self).parent
		while node and not isA(raw(node).class, class) do
			node = raw(node).parent
		end
		return node
	end
	function methods:WaitForChild(name)
		return rawget(self, name) or methods.FindFirstChild(self, name) or error(`WaitForChild travaria: {raw(self).properties.Name}.{name}`)
	end
	function methods:IsDescendantOf(ancestor)
		local node = raw(self).parent
		while node do
			if node == ancestor then
				return true
			end
			node = raw(node).parent
		end
		return false
	end
	function methods:SetAttribute(name, value)
		local state = raw(self)
		if state.attributes[name] ~= value then
			state.attributes[name] = value
			if state.attributeSignals[name] then
				state.attributeSignals[name]:Fire()
			end
		end
	end
	function methods:GetAttribute(name) return raw(self).attributes[name] end
	function methods:GetAttributeChangedSignal(name)
		local signals = raw(self).attributeSignals
		signals[name] = signals[name] or newSignal()
		return signals[name]
	end
	function methods:GetPropertyChangedSignal(name)
		local signals = raw(self).propertySignals
		signals[name] = signals[name] or newSignal()
		return signals[name]
	end
	function methods:Destroy()
		for tag, tagList in tagged do
			if tagList[self] then
				tagList[self] = nil
				tagSignal("removed", tag):Fire(self)
			end
		end
		for _, child in methods.GetChildren(self) do
			methods.Destroy(child)
		end
		self.Parent = nil
	end
	function methods:PivotTo(frame)
		local pivot = self.PrimaryPart.CFrame:Inverse()
		for _, part in methods.GetDescendants(self) do
			if methods.IsA(part, "BasePart") then
				part.CFrame = frame * (pivot * part.CFrame)
			end
		end
	end
	function methods:Clone()
		local map = {}
		local function copy(node)
			local state = raw(node)
			local clone = Instance.new(state.class)
			map[node] = clone
			for key, value in state.properties do
				raw(clone).properties[key] = value
			end
			for key, value in state.attributes do
				raw(clone).attributes[key] = value
			end
			for _, child in state.children do
				copy(child).Parent = clone
			end
			return clone
		end
		local result = copy(self)
		for _, clone in map do
			for key, value in raw(clone).properties do
				if map[value] then
					raw(clone).properties[key] = map[value]
				end
			end
		end
		return result
	end
	-- BasePart
	function methods:CanSetNetworkOwnership()
		return inWorkspace(self) and not self.Anchored
	end
	function methods:SetNetworkOwner(owner)
		assert(inWorkspace(self), "SetNetworkOwner fora do Workspace")
		local state = raw(self)
		local new = owner or "server"
		if state.split and state.owner ~= new then
			-- Quem assume parte da versão que conhece; pacotes em viagem são descartados.
			if new == "server" then
				state.properties.CFrame = state.serverFrame
			else
				state.serverFrame = state.properties.CFrame
			end
			state.epoch += 1
		end
		state.owner = new
	end
	-- Humanoid
	function methods:ChangeState(state) raw(self).humanoidState = state end
	function methods:GetState() return raw(self).humanoidState or Enum.HumanoidStateType.Running end
	function methods:MoveTo(target) raw(self).moveTarget = target end
	-- Efeitos
	function methods:Emit() end
	engine.played = {} -- todo som tocado, na ordem
	function methods:Play()
		self.IsPlaying = true
		table.insert(engine.played, { sound = self, id = self.SoundId, region = self.PlaybackRegion, at = engine.now })
	end
	function methods:Stop() self.IsPlaying = false end

	---------------------------------------------------------------- rede
	local function survives(value)
		-- Instância destruída chega como nil do outro lado.
		return if type(value) == "table" and getmetatable(value) == meta and not value.Parent then nil else value
	end
	function engine.setupRemote(remote)
		local events = raw(remote).events
		rawset(remote, "FireServer", function(_, ...)
			engine.traffic.toServer += 1
			local arguments = table.pack(...)
			task.delay(latency, function()
				engine.side = "server"
				events.OnServerEvent:Fire(engine.player, table.unpack(arguments, 1, arguments.n))
			end)
		end)
		rawset(remote, "FireClient", function(_, _, ...)
			engine.traffic.toClient += 1
			local arguments = table.pack(...)
			task.delay(latency, function()
				for index = 1, arguments.n do
					arguments[index] = survives(arguments[index])
				end
				engine.side = "client"
				events.OnClientEvent:Fire(table.unpack(arguments, 1, arguments.n))
			end)
		end)
	end

	---------------------------------------------------------------- serviços
	local heartbeat, preSimulation, preRender = newSignal(), newSignal(), newSignal()
	engine.preRender = preRender
	local services = {}
	local function service(name, members)
		local instance = Instance.new(name)
		for key, value in members or {} do
			rawset(instance, key, value)
		end
		services[name] = instance
		return instance
	end

	engine.workspace = service("Workspace", {
		PersistentLoaded = newSignal(),
		DescendantAdded = newSignal(),
		GetServerTimeNow = function() return engine.now end,
		Raycast = function(_, origin, direction)
			-- O chão em y = 0, a parede opcional em x = engine.wall e o que engine.cast, se
			-- houver, devolver (ver Engine.ramp). Vale o mais perto.
			local hits = { engine.cast and engine.cast(origin, direction) or nil }
			if direction.Y < 0 and origin.Y >= 0 and origin.Y + direction.Y <= 0 then
				table.insert(hits, { Position = Vector3.new(origin.X, 0, origin.Z), Normal = Vector3.new(0, 1, 0) })
			end
			local wall = engine.wall
			if wall and (origin.X - wall) * (origin.X + direction.X - wall) < 0 then
				table.insert(hits, {
					Position = Vector3.new(wall, origin.Y, origin.Z),
					Normal = Vector3.new(math.sign(origin.X - wall), 0, 0),
				})
			end
			table.sort(hits, function(a, b)
				return (a.Position - origin).Magnitude < (b.Position - origin).Magnitude
			end)
			return hits[1]
		end,
	})
	rawset(engine.workspace, "Blockcast", function(self, frame, size, direction)
		return self:Raycast(frame.Position, direction - Vector3.new(0, size.Y / 2, 0))
	end)
	local camera = Instance.new("Camera")
	camera.ViewportSize = roblox.Vector2.new(800, 360)
	camera.CFrame = RealCFrame.new(0, 10, 20)
	camera.Focus = RealCFrame.new()
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	-- A câmera padrão: segue o personagem e parte da direção em que já estava.
	local renderSteps = {}
	local function stepOf(name)
		for index, step in renderSteps do
			if step.name == name then
				return index
			end
		end
		return nil
	end
	local function updateCamera(dt)
		local character = engine.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local focus = root.Position + Vector3.new(0, 1.5, 0)
			camera.Focus = RealCFrame.new(focus)
			camera.CFrame = RealCFrame.new(focus) * camera.CFrame.Rotation * RealCFrame.new(0, 0, 12.5)
		end
		for _, step in table.clone(renderSteps) do -- em ordem de prioridade
			step.callback(dt)
		end
	end
	camera.Parent = engine.workspace
	engine.workspace.CurrentCamera = camera

	service("ReplicatedStorage")
	service("ServerStorage")
	service("ContentProvider", { PreloadAsync = function() end })
	local starterPlayer = service("StarterPlayer")
	service("PhysicsService", {
		RegisterCollisionGroup = function() end,
		CollisionGroupSetCollidable = function() end,
	})
	service("Debris", { AddItem = function(_, item, seconds)
		task.delay(seconds, function() item:Destroy() end)
	end })
	service("CollectionService", {
		AddTag = function(_, instance, tag)
			tagged[tag] = tagged[tag] or {}
			tagged[tag][instance] = true
			tagSignal("added", tag):Fire(instance)
		end,
		RemoveTag = function(_, instance, tag)
			tagged[tag][instance] = nil
			tagSignal("removed", tag):Fire(instance)
		end,
		GetTagged = function(_, tag)
			local list = {}
			for instance in tagged[tag] or {} do
				table.insert(list, instance)
			end
			return list
		end,
		GetInstanceAddedSignal = function(_, tag) return tagSignal("added", tag) end,
		GetInstanceRemovedSignal = function(_, tag) return tagSignal("removed", tag) end,
	})
	engine.actions = {}
	service("ContextActionService", {
		BindAction = function(_, name, callback) engine.actions[name] = callback end,
	})
	engine.keys = {}
	-- options.device: "Touch" (padrão), "KeyboardAndMouse" ou "Gamepad".
	local device = options.device or (if options.touch == false then "KeyboardAndMouse" else "Touch")
	service("UserInputService", {
		InputBegan = newSignal(),
		InputChanged = newSignal(),
		InputEnded = newSignal(),
		PreferredInput = if options.noPreferredInput then nil else { Name = device },
		TouchEnabled = options.touch ~= false,
		KeyboardEnabled = options.keyboard or device == "KeyboardAndMouse",
		GamepadEnabled = device == "Gamepad",
		IsKeyDown = function(_, key) return engine.keys[key.Name] == true end,
		IsGamepadButtonDown = function(_, _, key) return engine.keys[key.Name] == true end,
		GamepadDisconnected = newSignal(),
		LastInputTypeChanged = newSignal(),
	})
	engine.touchEnded = services.UserInputService.InputEnded
	engine.touchMoved = services.UserInputService.InputChanged
	function engine.setDevice(name)
		rawset(services.UserInputService, "PreferredInput", { Name = name })
		rawset(services.UserInputService, "GamepadEnabled", name == "Gamepad")
		services.UserInputService:GetPropertyChangedSignal("PreferredInput"):Fire()
	end
	service("StarterGui", { SetCoreGuiEnabled = function() end })
	service("GuiService")
	service("Lighting").GlobalShadows = true
	-- options.saved é o que já estava guardado; engine.saved, o que foi gravado.
	-- options.store: "sem acesso" ou "instável" (toda chamada falha).
	engine.saved = options.saved
	engine.loadDelay = options.loadDelay
	service("DataStoreService", {
		GetDataStore = function()
			assert(options.store ~= "sem acesso", "sem acesso às APIs")
			return {
				GetAsync = function()
					if engine.loadDelay then
						task.wait(engine.loadDelay)
					end
					assert(options.store ~= "instável", "falha simulada")
					return engine.saved
				end,
				SetAsync = function(_, _, value)
					assert(options.store ~= "instável", "falha simulada")
					engine.saved = value
				end,
			}
		end,
	})

	local player = Instance.new("Player")
	player.Name = "Tester"
	player.UserId = 7
	engine.player = player
	rawset(player, "GetNetworkPing", function() return latency * 2 end)
	local playerGui = Instance.new("PlayerGui")
	playerGui.Parent = player
	-- Retângulo de cada objeto, sem UIListLayout. Devolve também os de telas desligadas: a
	-- documentação não diz que ficam de fora.
	local function rectOf(object)
		local parent = raw(object).parent
		if object.ClassName == "ScreenGui" then
			return roblox.Vector2.zero, object.AbsoluteSize
		elseif not parent or not object.Size then
			return nil, nil
		end
		local corner, area = rectOf(parent)
		if not corner then
			return nil, nil
		end
		local function inside(udim)
			return roblox.Vector2.new(udim.X.Scale * area.X + udim.X.Offset, udim.Y.Scale * area.Y + udim.Y.Offset)
		end
		local size = inside(object.Size)
		local place = if object.Position then inside(object.Position) else roblox.Vector2.zero
		return corner + place - size * (object.AnchorPoint or roblox.Vector2.zero), size
	end
	rawset(playerGui, "GetGuiObjectsAtPosition", function(_, x, y)
		local found = {}
		for _, object in playerGui:GetDescendants() do
			local corner, size = rectOf(object)
			if corner and object.ClassName ~= "ScreenGui" then
				local from = roblox.Vector2.new(x, y) - corner
				if from.X >= 0 and from.Y >= 0 and from.X <= size.X and from.Y <= size.Y then
					table.insert(found, object)
				end
			end
		end
		return found
	end)
	local overlay = Instance.new("ScreenGui")
	overlay.Name = "DevOverlay"
	overlay.Parent = playerGui
	local readout = Instance.new("TextLabel")
	readout.Name = "Readout"
	readout.Parent = overlay
	engine.readout = readout

	local failures = options.failSpawns or 0
	rawset(player, "LoadCharacterAsync", function()
		if failures > 0 then
			failures -= 1
			error("falha simulada")
		end
		local old = player.Character
		if old then
			player.CharacterRemoving:Fire(old)
			player.Character = nil
			old:Destroy()
		end
		local character = starterPlayer:FindFirstChild("StarterCharacter"):Clone()
		character.Name = player.Name
		character:PivotTo(RealCFrame.new(engine.spawn or Vector3.new(0, 3, 24)))
		character.Parent = engine.workspace
		player.Character = character
		player.CharacterAdded:Fire(character)
	end)
	service("Players", {
		LocalPlayer = player,
		PlayerAdded = newSignal(),
		PlayerRemoving = newSignal(),
		GetPlayers = function() return { player } end,
	})
	player.Parent = services.Players
	engine.services = services
	engine.players = services.Players

	---------------------------------------------------------------- contextos
	local function buildTree(path, name, parent)
		local node = setmetatable({ Name = name, Parent = parent, __path = path }, {
			__index = function(_, key) error(`{path}: não existe filho "{key}"`) end,
		})
		if fs.isDir(path) then
			for _, entry in fs.readDir(path) do
				local child = entry:gsub("%.luau$", "")
				rawset(node, child, buildTree(`{path}/{entry}`, child, node))
			end
		end
		return node
	end

	local function context(isServer)
		local cache = {}
		local sharedTree = buildTree("src/shared", "Shared", nil)
		local localServices = table.clone(services)
		-- Mesmos filhos nos dois lados, mas cada lado carrega seus próprios módulos.
		localServices.ReplicatedStorage =
			setmetatable({ Shared = sharedTree, WaitForChild = function(self, name) return self[name] end, __state = raw(services.ReplicatedStorage) }, meta)
		if isServer then
			localServices.ServerStorage = { ServerConfig = buildTree("src/serverStorage/ServerConfig.luau", "ServerConfig", nil) }
		end
		localServices.RunService = {
			Heartbeat = heartbeat, PreSimulation = preSimulation, PreRender = preRender,
			BindToRenderStep = function(_, name, priority, callback)
				assert(priority > 200, "tem de rodar depois da câmera padrão")
				assert(not stepOf(name), `{name} ligado duas vezes`)
				table.insert(renderSteps, { name = name, priority = priority, callback = callback })
				table.sort(renderSteps, function(a, b) return a.priority < b.priority end)
			end,
			UnbindFromRenderStep = function(_, name)
				table.remove(renderSteps, stepOf(name) or error(`{name} não estava ligado`))
			end,
			IsServer = function() return isServer end,
			IsStudio = function() return options.studio ~= false end,
		}
		local requireNode
		local function run(node, path)
			local environment = {
				script = node, require = requireNode, task = task, Instance = Instance,
				Vector3 = Vector3, Vector2 = roblox.Vector2, CFrame = CFrameApi, Color3 = roblox.Color3,
				UDim = roblox.UDim, UDim2 = roblox.UDim2, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
				NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence,
				Enum = Enum, workspace = engine.workspace, typeof = typeof,
				warn = function(text) table.insert(engine.warnings, text) end,
				RaycastParams = { new = function() return {} end },
				os = { clock = function() return engine.now end },
				Font = roblox.Font, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
				game = {
					GetService = function(_, name)
						return localServices[name] or error(`serviço não simulado: {name}`)
					end,
					BindToClose = function(_, callback) engine.close = callback end,
				},
			}
			return luau.load(fs.readFile(path), { debugName = path, environment = environment, injectGlobals = true })()
		end
		function requireNode(node)
			if cache[node.__path] == nil then
				cache[node.__path] = { run(node, node.__path) }
			end
			return cache[node.__path][1]
		end
		return {
			require = requireNode,
			run = run, -- um script de fora da árvore, com a instância "script" que ele verá
			shared = sharedTree,
			boot = function(directory, entry)
				local tree = buildTree(directory, "root", nil)
				run(tree, `{directory}/{entry}`)
				return tree
			end,
		}
	end

	engine.server = context(true)
	engine.client = context(false)

	---------------------------------------------------------------- física
	local GRAVITY = 196.2
	local function standingHeight(position)
		local top = position + Vector3.new(0, 6, 0)
		local hit = engine.cast and engine.cast(top, Vector3.new(0, -top.Y, 0))
		return 3 + (if hit then math.max(0, hit.Position.Y) else 0)
	end
	local function simulate(dt)
		for model in tagged.Fighter or {} do
			local root = model:FindFirstChild("HumanoidRootPart")
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if root and humanoid and inWorkspace(root) then
				local velocity = root.AssemblyLinearVelocity
				local position = root.CFrame.Position
				local grounded = position.Y <= standingHeight(position) + 0.001 and position.Y > 0
				local vx, vy, vz = velocity.X, velocity.Y - GRAVITY * dt, velocity.Z
				-- Em Physics o Humanoid não anda, não pula e não sai sozinho do estado.
				local passive = humanoid:GetState() == Enum.HumanoidStateType.Physics
				local rotation = root.CFrame.Rotation
				if grounded and not humanoid.PlatformStand and not passive then
					local move = humanoid.MoveDirection
					local target = raw(humanoid).moveTarget
					if target then
						local offset = (target - position) * Vector3.new(1, 0, 1)
						move = if offset.Magnitude > 1 then offset.Unit else Vector3.zero
					end
					vx, vz = move.X * humanoid.WalkSpeed, move.Z * humanoid.WalkSpeed
					if humanoid.Jump and humanoid.JumpPower > 0 then
						vy = humanoid.JumpPower
					end
				end
				for _, child in root:GetChildren() do
					-- O que o cliente cria só age enquanto ele é dono do corpo.
					local acts = child.Enabled and (raw(root).owner ~= "server" or not child.Name:find("^ClientMover"))
					if acts and raw(child).class == "AlignOrientation" then
						rotation = child.CFrame.Rotation
					elseif acts and raw(child).class == "LinearVelocity" then
						local drive, force = child.VectorVelocity, child.MaxAxesForce
						vx, vz = drive.X, drive.Z
						if force.Y > 0 then
							vy = drive.Y
						end
					end
				end
				local y = position.Y + vy * dt
				local stand = standingHeight(Vector3.new(position.X + vx * dt, math.max(y, position.Y), position.Z + vz * dt))
				if y <= stand and position.Y > 0 then -- abaixo do chão é queda no vazio
					y, vy = stand, math.max(vy, 0)
				end
				root.AssemblyLinearVelocity = Vector3.new(vx, vy, vz)
				root.CFrame = RealCFrame.new(position.X + vx * dt, y, position.Z + vz * dt) * rotation
				humanoid.FloorMaterial = if y <= stand + 0.001 then Enum.Material.Grass else Enum.Material.Air
			end
		end
	end

	function engine.run(seconds, each)
		local stop = engine.now + seconds - 1e-6
		local dt = 1 / 60
		while engine.now < stop do
			engine.now += dt
			local due = {}
			for index = #scheduled, 1, -1 do
				if scheduled[index].time <= engine.now then
					table.insert(due, 1, table.remove(scheduled, index))
				end
			end
			for _, entry in due do
				entry.callback()
			end
			if each then
				each()
			end
			engine.side = "client"
			updateCamera(dt)
			preRender:Fire(dt)
			preSimulation:Fire(dt)
			engine.side = nil
			simulate(dt)
			if options.split then
				engine.sendBody()
			end
			engine.side = "server"
			heartbeat:Fire(dt)
			engine.side = nil
		end
	end

	-- Pacote de física do dono. engine.fakeFrame imita um cliente que mente.
	function engine.sendBody()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local state = raw(root)
		if not state.split then
			state.split, state.serverFrame, state.epoch = true, state.properties.CFrame, 0
		end
		if state.owner ~= "server" then
			local frame, epoch = engine.fakeFrame or state.properties.CFrame, state.epoch
			at(engine.now + latency, function()
				if state.owner ~= "server" and state.epoch == epoch then
					state.serverFrame = frame
				end
			end)
		end
	end

	-- Muda o corpo de lugar nas duas versões, sem passar pela rede.
	function engine.setBody(root, frame)
		local state = raw(root)
		state.properties.CFrame = frame
		if state.split then
			state.serverFrame = frame
			state.epoch += 1
		end
	end

	function engine.press(name, down)
		engine.as("client", function()
			engine.actions[name](name, if down then Enum.UserInputState.Begin else Enum.UserInputState.End)
		end)
	end

	function engine.start()
		engine.serverTree = engine.server.boot("src/server", "init.server.luau")
		-- options.mapDelay: segundos até o chão chegar ao cliente; false = o aviso nunca vem.
		if options.mapDelay ~= false then
			task.delay(options.mapDelay or 0, function()
				engine.workspace.PersistentLoaded:Fire(player)
			end)
		end
		if options.clientDelay then -- aparelho lento: o servidor já roda há estes segundos
			engine.run(options.clientDelay)
		end
		engine.clientTree = engine.client.boot("src/client", "init.client.luau")
		engine.run(0.5)
	end
	return engine
end

-- Para engine.cast: plano que começa em "foot" e sobe "grade" studs por stud na direção
-- "uphill" (unitária, horizontal). Com grade 0 é um piso na altura de foot.
function Engine.ramp(foot, uphill, grade)
	local normal = (Vector3.new(0, 1, 0) - uphill * grade).Unit
	return function(origin, direction)
		local height = (origin - foot):Dot(normal)
		local slope = direction:Dot(normal)
		if height < 0 or height + slope > 0 or slope == 0 then
			return nil
		end
		local point = origin - direction * (height / slope)
		return if (point - foot):Dot(uphill) >= 0 then { Position = point, Normal = normal } else nil
	end
end

return Engine
