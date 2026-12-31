--!strict
-- Validação de movimento dos jogadores (ver Shared/Combat/MovementBudget).
-- Soma o caminho percorrido quadro a quadro: ir e voltar dentro da mesma amostra
-- conta como dois deslocamentos, não como zero.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local MovementBudget = require(ReplicatedStorage.Shared.Combat.MovementBudget)
local Ground = require(ReplicatedStorage.Shared.Movement.Ground)
local Types = require(ReplicatedStorage.Shared.Types)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local limits = require(ServerStorage.ServerConfig).Movement

type Record = FighterRegistry.Record

local MovementGuard = {}

local GRANT_TOLERANCE = 1.35

-- Esquece o passado: a próxima amostra parte da posição atual.
function MovementGuard.rebase(record: Record)
	MovementBudget.reset(record.budget)
	record.travelled = 0
	record.climbed = 0
	record.lastPosition = record.root.Position
	record.lastGood = record.root.CFrame
end

-- Bater e defender deixam mais lento, e o servidor cobra isso. A velocidade
-- anterior vale mais um instante, porque o corpo ainda está freando.
function MovementGuard.setState(record: Record, state: Types.FighterState, now: number)
	local speed = Config.WalkSpeed * Config.StateSpeed[state]
	if speed < record.speedLimit then
		record.previousSpeed = if now < record.previousSpeedUntil
			then math.max(record.previousSpeed, record.speedLimit)
			else record.speedLimit
		record.previousSpeedUntil = now + limits.StateGrace
	end
	record.speedLimit = speed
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

local function pullBack(record: Record)
	record.root.CFrame = record.lastGood
	record.root.AssemblyLinearVelocity = Vector3.zero
	MovementGuard.rebase(record)
end

local sinceSample = 0

-- Chamado pelo CombatService no começo do quadro, antes de qualquer acerto:
-- quem saltou até a vítima já voltou quando a hitbox é avaliada.
function MovementGuard.step(dt: number, now: number)
	sinceSample += dt
	local isSample = sinceSample >= limits.SampleInterval
	for _, record in FighterRegistry.all() do
		-- Bonecos, mortos e quem está sob custódia são movidos pelo servidor.
		if record.player and not record.inCustody then
			local position = record.root.Position
			local moved = position - record.lastPosition
			record.lastPosition = position
			record.travelled += math.sqrt(moved.X * moved.X + moved.Z * moved.Z)
			record.climbed += moved.Y
			local speed = record.speedLimit
			if now < record.previousSpeedUntil then
				speed = math.max(speed, record.previousSpeed)
			end
			if now < record.graceUntil then
				-- Acabou de nascer: o Roblox ainda está posicionando o corpo.
				MovementGuard.rebase(record)
			elseif
				MovementBudget.isGross(record.budget, limits, sinceSample, speed, record.travelled, record.climbed)
			then
				pullBack(record)
			elseif isSample then
				local grounded = not Ground.isAirborne(record.root)
				if
					MovementBudget.sample(
						record.budget,
						limits,
						sinceSample,
						speed,
						record.travelled,
						record.climbed,
						grounded
					)
				then
					pullBack(record)
				elseif record.budget.violations == 0 and grounded then
					record.lastGood = record.root.CFrame
				end
				record.travelled = 0
				record.climbed = 0
			end
		end
	end
	if isSample then
		sinceSample = 0
	end
end

return MovementGuard
