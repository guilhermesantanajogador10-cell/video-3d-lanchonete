--!strict
-- Geometria dos acertos: caixa orientada do atacante contra cápsula da vítima.
-- Matemática pura em vez de consulta física: mesmo resultado em qualquer
-- máquina, custo desprezível para dezenas de lutadores e possível de voltar no
-- tempo (rewind), já que só precisa de posições.

local Types = require(script.Parent.Parent.Types)
local Aim = require(script.Parent.Aim)

local Hitbox = {}

Hitbox.BODY_RADIUS = 1.3 -- cobre tronco e braços do rig R6
Hitbox.BODY_HALF_HEIGHT = 1.5 -- meia-altura do segmento da cápsula

-- No chão, inclinar o corpo não inclina o golpe; em voo, inclina (ver Aim).
function Hitbox.boxCFrame(root: CFrame, offset: Vector3, flying: boolean?): CFrame
	local back = -Aim.direction(root, flying == true)
	local right = Vector3.new(back.Z, 0, -back.X).Unit
	return CFrame.fromMatrix(root.Position, right, back:Cross(right), back) * CFrame.new(offset)
end

-- Onde a caixa de um acerto fica no mundo.
function Hitbox.frameOf(root: CFrame, hit: Types.HitSpec, flying: boolean?): CFrame
	local box = Hitbox.boxCFrame(root, hit.offset, flying)
	return if hit.upright then CFrame.fromMatrix(box.Position, box.RightVector, Vector3.yAxis) else box
end

local function squaredDistance(p: Vector3, half: Vector3): number
	local dx = math.max(math.abs(p.X) - half.X, 0)
	local dy = math.max(math.abs(p.Y) - half.Y, 0)
	local dz = math.max(math.abs(p.Z) - half.Z, 0)
	return dx * dx + dy * dy + dz * dz
end

-- Caixa inclinada: a distância ao longo do segmento é uma função convexa, então
-- a busca ternária acha o mínimo sem casos especiais.
local function tiltedOverlaps(box: CFrame, half: Vector3, center: Vector3): boolean
	local middle = box:PointToObjectSpace(center)
	local axis = box:VectorToObjectSpace(Vector3.new(0, Hitbox.BODY_HALF_HEIGHT, 0))
	local low, high = -1, 1
	for _ = 1, 16 do
		local a, b = low + (high - low) / 3, high - (high - low) / 3
		if squaredDistance(middle + axis * a, half) < squaredDistance(middle + axis * b, half) then
			high = b
		else
			low = a
		end
	end
	local best = squaredDistance(middle + axis * ((low + high) / 2), half)
	return best <= Hitbox.BODY_RADIUS * Hitbox.BODY_RADIUS
end

-- A cápsula da vítima está sempre em pé. Se a caixa também está, a vertical
-- continua vertical no espaço dela, cada eixo se resolve sozinho e o resultado
-- é exato.
function Hitbox.capsuleOverlaps(box: CFrame, size: Vector3, center: Vector3): boolean
	local half = size / 2
	if box.UpVector.Y < 0.9999 then
		return tiltedOverlaps(box, half, center)
	end
	local p = box:PointToObjectSpace(center)
	local dx = math.max(math.abs(p.X) - half.X, 0)
	local dz = math.max(math.abs(p.Z) - half.Z, 0)
	local dy = math.max(math.abs(p.Y) - half.Y - Hitbox.BODY_HALF_HEIGHT, 0)
	return dx * dx + dy * dy + dz * dz <= Hitbox.BODY_RADIUS * Hitbox.BODY_RADIUS
end

-- O acerto pega quem está em "center"? "frame" vem de frameOf.
function Hitbox.touches(frame: CFrame, hit: Types.HitSpec, center: Vector3): boolean
	if hit.round then
		local away = (center - frame.Position) * Vector3.new(1, 0, 1)
		if away.Magnitude > hit.size.X / 2 + Hitbox.BODY_RADIUS then
			return false
		end
	end
	return Hitbox.capsuleOverlaps(frame, hit.size, center)
end

function Hitbox.isFacing(victim: CFrame, attackerPosition: Vector3, minDot: number): boolean
	local look = victim.LookVector
	local toward = attackerPosition - victim.Position
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local flatToward = Vector3.new(toward.X, 0, toward.Z)
	if flatLook.Magnitude < 1e-3 or flatToward.Magnitude < 1e-3 then
		return true
	end
	return flatLook.Unit:Dot(flatToward.Unit) >= minDot
end

return Hitbox
