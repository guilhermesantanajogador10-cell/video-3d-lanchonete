--!strict
-- Teletransporte das habilidades. O cliente só pede a habilidade: alvo, ponto de
-- chegada e validade são decididos aqui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local MovementGuard = require(script.Parent.MovementGuard)
local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Aim = require(ReplicatedStorage.Shared.Combat.Aim)
local PositionHistory = require(ReplicatedStorage.Shared.Combat.PositionHistory)

type Record = FighterRegistry.Record

local BlinkService = {}

local BEHIND = 3.4 -- distância do alvo na chegada
local EMPTY_DISTANCE = 14 -- sem alvo: avança isto
local WALL_MARGIN = 2
local STRIDE = 2 -- passo de medida desse avanço no chão
local WALKABLE = 0.7 -- altura da normal: abaixo disto é parede, não ladeira
local STAND_HEIGHT = 3 -- centro do HumanoidRootPart acima do chão, em pé
local MIN_AIM = 0.35 -- cosseno: ~70 graus para cada lado
local ANCHOR_TIME = 0.15 -- somado ao ping do jogador

local params = RaycastParams.new()
params.CollisionGroup = "Fighters"

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function lookOf(frame: CFrame): Vector3
	return Aim.direction(frame, false)
end

local function isBlocked(from: Vector3, to: Vector3): boolean
	return Workspace:Raycast(from, to - from, params) ~= nil
end

-- Quem está na mira: perto e à frente, com o ângulo pesando mais que a distância.
-- Quem está caído fica de fora: o golpe da chegada não acerta quem está no chão.
-- Em voo a mira tem altura; no chão só a direção horizontal conta.
local function findTarget(record: Record, range: number): Record?
	local frame = FighterRegistry.frame(record)
	local origin = frame.Position
	local look = Aim.direction(frame, record.flying)
	local best: Record?, bestScore = nil, math.huge
	for _, other in FighterRegistry.all() do
		if other ~= record and other.humanoid.Health > 0 and not other.isRagdolled then
			local position = FighterRegistry.frame(other).Position
			local offset = position - origin
			local distance = offset.Magnitude
			local toward = if record.flying then offset else flat(offset)
			local aim = if toward.Magnitude > 1e-3 then toward.Unit:Dot(look) else 1
			local score = distance * (2 - aim)
			if distance <= range and aim >= MIN_AIM and score < bestScore and not isBlocked(origin, position) then
				best, bestScore = other, score
			end
		end
	end
	return best
end

-- Sobe o ponto se o chão ali for mais alto que o do alvo (rampa, degrau).
local function aboveGround(spot: Vector3): Vector3
	local ground = Workspace:Raycast(spot + Vector3.new(0, 2, 0), Vector3.new(0, -5.5, 0), params)
	return if ground then Vector3.new(spot.X, math.max(spot.Y, ground.Position.Y + STAND_HEIGHT), spot.Z) else spot
end

local function arrivalAt(record: Record, target: Record): CFrame
	local frame = FighterRegistry.frame(target)
	local center = frame.Position
	local back = -lookOf(frame)
	local offset = back * BEHIND
	if isBlocked(center, center + back * (BEHIND + WALL_MARGIN)) then
		-- Costas na parede: chega pelo lado de onde veio, que está livre até o alvo.
		local side = flat(FighterRegistry.frame(record).Position - center)
		if side.Magnitude > 1e-3 then
			offset = side.Unit * math.min(BEHIND, side.Magnitude)
		else
			offset = -back * BEHIND
		end
	end
	return CFrame.lookAlong(aboveGround(center + offset), -offset.Unit)
end

-- No chão, sem alvo: avança aos poucos acompanhando a ladeira. Uma reta só tomaria a
-- própria subida por parede e quase não sairia do lugar.
local function walkAhead(origin: Vector3, look: Vector3): Vector3
	local spot = origin
	for _ = 1, EMPTY_DISTANCE / STRIDE do
		local wall = Workspace:Raycast(spot, look * (STRIDE + WALL_MARGIN), params)
		if wall and wall.Normal.Y < WALKABLE then
			return aboveGround(spot + look * math.clamp((wall.Position - spot).Magnitude - WALL_MARGIN, 0, STRIDE))
		end
		spot = aboveGround(spot + look * STRIDE)
	end
	return spot
end

local function arrivalAhead(record: Record): CFrame
	local frame = FighterRegistry.frame(record)
	local origin = frame.Position
	local look = Aim.direction(frame, record.flying)
	if not record.flying then
		return CFrame.lookAlong(walkAhead(origin, look), look)
	end
	local distance = EMPTY_DISTANCE
	local wall = Workspace:Raycast(origin, look * (EMPTY_DISTANCE + WALL_MARGIN), params)
	if wall then
		distance = math.max(0, (wall.Position - origin).Magnitude - WALL_MARGIN)
	end
	local spot = origin + look * distance
	local highest = math.max(origin.Y, Config.Flight.Ceiling)
	spot = Vector3.new(spot.X, math.min(spot.Y, highest), spot.Z)
	return CFrame.lookAlong(aboveGround(spot), lookOf(frame))
end

-- "seek" procura alguém na mira. Sem ele vale só "certain", o alvo já definido
-- pelo contra-ataque: se ele saiu ou está longe demais, ninguém o substitui.
function BlinkService.perform(record: Record, range: number, certain: Record?, seek: boolean): CFrame
	local target = if seek then findTarget(record, range) else certain
	if target then
		local distance = (FighterRegistry.frame(target).Position - FighterRegistry.frame(record).Position).Magnitude
		if target.humanoid.Health <= 0 or distance > range then
			target = nil
		end
	end
	local arrival = if target then arrivalAt(record, target) else arrivalAhead(record)

	local root = record.root
	root.CFrame = arrival
	root.AssemblyLinearVelocity = Vector3.zero
	-- Ninguém pode ser atingido no meio do caminho entre a saída e a chegada.
	PositionHistory.clear(record.history)
	local player = record.player
	if player then
		local ping = player:GetNetworkPing()
		local wait = if ping == ping then math.clamp(ping, 0, 0.35) else 0
		MovementGuard.anchor(record, arrival, Workspace:GetServerTimeNow() + wait + ANCHOR_TIME)
	end
	return arrival
end

return BlinkService
