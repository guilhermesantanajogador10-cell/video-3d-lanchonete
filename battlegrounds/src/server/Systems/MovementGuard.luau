--!strict
-- Validação de movimento dos jogadores (ver Shared/Combat/MovementBudget).
-- Mede deslocamento por amostra e puxa de volta quem acumula excesso.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local MovementBudget = require(ReplicatedStorage.Shared.Combat.MovementBudget)
local Types = require(ReplicatedStorage.Shared.Types)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local limits = require(ServerStorage.ServerConfig).Movement

type Record = FighterRegistry.Record

local MovementGuard = {}

local GRANT_TOLERANCE = 1.35

-- Esquece o passado: a próxima amostra parte da posição atual.
function MovementGuard.rebase(record: Record)
	MovementBudget.reset(record.budget)
	record.lastPosition = record.root.Position
	record.lastGood = record.root.CFrame
end

function MovementGuard.grantDash(record: Record, direction: Types.DashDirection)
	local spec = Config.Dash[direction]
	local distance = (spec.speed + spec.exitSpeed) / 2 * spec.duration
	MovementBudget.grant(record.budget, distance * GRANT_TOLERANCE, 0)
end

function MovementGuard.grantMotion(record: Record, motion: Types.MotionSpec)
	MovementBudget.grant(
		record.budget,
		motion.speed * motion.duration * GRANT_TOLERANCE,
		math.max(0, motion.lift) * motion.duration * GRANT_TOLERANCE
	)
end

local function check(record: Record, dt: number)
	local root = record.root
	local position = root.Position
	local moved = position - record.lastPosition
	record.lastPosition = position
	-- Morto ou sob custódia: quem move é o servidor.
	if record.inCustody or not record.player then
		return
	end
	local horizontal = math.sqrt(moved.X * moved.X + moved.Z * moved.Z)
	local pullBack = MovementBudget.sample(record.budget, limits, dt, Config.WalkSpeed, horizontal, moved.Y)
	if pullBack then
		root.CFrame = record.lastGood
		root.AssemblyLinearVelocity = Vector3.zero
		MovementGuard.rebase(record)
	elseif record.budget.violations == 0 then
		record.lastGood = root.CFrame
	end
end

function MovementGuard.start()
	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulated += dt
		if accumulated < limits.SampleInterval then
			return
		end
		for _, record in FighterRegistry.all() do
			check(record, accumulated)
		end
		accumulated = 0
	end)
end

return MovementGuard
