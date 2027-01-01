--!strict
-- Para onde um lutador bate. No chão a inclinação do corpo não conta; em voo ela
-- é a mira, com um limite para nenhum golpe sair reto para cima ou para baixo.
-- Servidor (hitbox), movimento e efeitos usam a mesma conta.

local Config = require(script.Parent.Parent.Config.Combat)

local Aim = {}

local MAX_PITCH = math.rad(Config.Flight.MaxPitch)

function Aim.fromVector(look: Vector3, flying: boolean): Vector3
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		return Vector3.new(0, 0, -1)
	end
	if not flying then
		return flat.Unit
	end
	local pitch = math.clamp(math.atan2(look.Y, flat.Magnitude), -MAX_PITCH, MAX_PITCH)
	return flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
end

function Aim.direction(frame: CFrame, flying: boolean): Vector3
	return Aim.fromVector(frame.LookVector, flying)
end

return Aim
