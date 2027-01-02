--!strict
-- Bonecos da área de treino. Usam o mesmo núcleo e as mesmas entradas dos
-- jogadores: o que funciona contra eles funciona contra gente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local CombatCore = require(ReplicatedStorage.Shared.Combat.CombatCore)
local Kits = require(ReplicatedStorage.Shared.Characters.Kits)
local RigBuilder = require(script.Parent.Parent.Rig.RigBuilder)
local Collision = require(script.Parent.Parent.Collision)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local CombatService = require(script.Parent.CombatService)
local ReactionService = require(script.Parent.ReactionService)

type Record = FighterRegistry.Record
type Behavior = "Idle" | "Block" | "Attack" | "Fly"
type Dummy = { behavior: Behavior, title: string, home: CFrame, record: Record?, returningSince: number? }

local DummyService = {}

local THINK_INTERVAL = 0.12
local CHASE_RADIUS = 45 -- a partir da casa dele, para a perseguição não sair do treino
local HOME_RADIUS = 6
local RETURN_PATIENCE = 6 -- segundos: o caminho de volta é reto, e uma mureta o prende
local STRIKE_RADIUS = 5.5
local FLY_SPEED = 16

local dummies: { Dummy } = {
	{ behavior = "Idle", title = "Parado", home = CFrame.new(-14, 4, -24) * CFrame.Angles(0, math.pi, 0), record = nil },
	{ behavior = "Block", title = "Bloqueando", home = CFrame.new(0, 4, -24) * CFrame.Angles(0, math.pi, 0), record = nil },
	{ behavior = "Attack", title = "Atacando", home = CFrame.new(30, 4, -36) * CFrame.Angles(0, math.pi, 0), record = nil },
	{ behavior = "Fly", title = "Voando", home = CFrame.new(-50, 26, -40) * CFrame.Angles(0, math.pi, 0), record = nil },
}

local function spawnDummy(dummy: Dummy)
	local model = RigBuilder.build(Kits.DEFAULT)
	model.Name = `Boneco ({dummy.title})`
	Collision.apply(model)
	model:PivotTo(dummy.home)
	model.Parent = Workspace
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)

	dummy.record = CombatService.register(model, Kits.DEFAULT, nil, function()
		task.wait(Config.RespawnTime)
		DummyService.reset(dummy)
	end)
end

function DummyService.reset(dummy: Dummy)
	local record = dummy.record
	dummy.returningSince = nil
	if record then
		dummy.record = nil
		CombatService.unregister(record)
		record.model:Destroy()
	end
	spawnDummy(dummy)
end

-- O mais perto do boneco, entre os que estão perto da casa dele.
local function nearestPlayer(origin: Vector3, home: Vector3): (Record?, number)
	local best: Record?, bestDistance = nil, math.huge
	for _, record in FighterRegistry.all() do
		if record.player and record.humanoid.Health > 0 then
			local distance = (record.root.Position - origin).Magnitude
			if distance < bestDistance and (record.root.Position - home).Magnitude < CHASE_RADIUS then
				best, bestDistance = record, distance
			end
		end
	end
	return best, bestDistance
end

local function goHome(dummy: Dummy, record: Record)
	local home = dummy.home.Position
	if (record.root.Position - home).Magnitude <= HOME_RADIUS then
		dummy.returningSince = nil
		return
	end
	local since = dummy.returningSince or os.clock()
	dummy.returningSince = since
	if os.clock() - since > RETURN_PATIENCE then
		DummyService.reset(dummy)
	else
		record.humanoid:MoveTo(home)
	end
end

-- Paira no lugar; derrubado, decola e volta para lá.
local function hoverHome(dummy: Dummy, record: Record, fighter: CombatCore.Fighter)
	if fighter.state ~= "Free" then
		return
	elseif not fighter.flying then
		CombatService.request(record, { kind = "Flight", on = true })
	end
	local offset = dummy.home.Position - record.root.Position
	local speed = math.min(FLY_SPEED, offset.Magnitude * 2)
	ReactionService.setDrift(record, if offset.Magnitude > 0.5 then offset.Unit * speed else Vector3.zero)
end

local function think(dummy: Dummy)
	local record = dummy.record
	local fighter = record and CombatService.fighter(record)
	if not record or not fighter or fighter.state == "Dead" then
		return
	end
	if dummy.behavior == "Fly" then
		hoverHome(dummy, record, fighter)
	elseif dummy.behavior == "Block" then
		if not fighter.blockHeld then
			CombatService.request(record, { kind = "Block", held = true })
		end
	elseif dummy.behavior == "Attack" and (fighter.state == "Free" or fighter.state == "Attacking") then
		local target, distance = nearestPlayer(record.root.Position, dummy.home.Position)
		if not target then
			goHome(dummy, record)
			return
		end
		dummy.returningSince = nil
		if distance > STRIKE_RADIUS then
			record.humanoid:MoveTo(target.root.Position)
		else
			record.humanoid:MoveTo(record.root.Position)
			local toward = (target.root.Position - record.root.Position) * Vector3.new(1, 0, 1)
			if toward.Magnitude > 0.1 then
				record.root.CFrame = CFrame.lookAlong(record.root.Position, toward.Unit)
			end
			if not fighter.buffered then
				CombatService.request(record, { kind = "Basic", jumpHeld = false, airborne = false })
			end
		end
	end
end

function DummyService.resetAll()
	for _, dummy in dummies do
		DummyService.reset(dummy)
	end
end

function DummyService.start()
	DummyService.resetAll()
	while true do
		task.wait(THINK_INTERVAL)
		for _, dummy in dummies do
			think(dummy)
		end
	end
end

return DummyService
