--!strict
-- Geometria dos acertos: caixa orientada do atacante contra cápsula da vítima.
-- Matemática pura em vez de consulta física: mesmo resultado em qualquer
-- máquina, custo desprezível para dezenas de lutadores e possível de voltar no
-- tempo (rewind), já que só precisa de posições.

local Hitbox = {}

Hitbox.BODY_RADIUS = 1.3 -- cobre tronco e braços do rig R6
Hitbox.BODY_HALF_HEIGHT = 1.5 -- meia-altura do segmento da cápsula

function Hitbox.boxCFrame(root: CFrame, offset: Vector3): CFrame
	-- Usa só a rotação horizontal: inclinar o corpo não inclina o golpe.
	local look = root.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(0, 0, -1)
	end
	local back = -flat.Unit
	local right = Vector3.new(back.Z, 0, -back.X)
	return CFrame.fromMatrix(root.Position, right, Vector3.new(0, 1, 0), back) * CFrame.new(offset)
end

-- Distância ao quadrado entre um segmento vertical e uma caixa orientada só em Y.
-- Com a caixa girando apenas em Y, a vertical continua vertical no espaço dela,
-- então cada eixo se resolve sozinho e o resultado é exato.
function Hitbox.capsuleOverlaps(box: CFrame, size: Vector3, center: Vector3): boolean
	local p = box:PointToObjectSpace(center)
	local half = size / 2
	local dx = math.max(math.abs(p.X) - half.X, 0)
	local dz = math.max(math.abs(p.Z) - half.Z, 0)
	local dy = math.max(math.abs(p.Y) - half.Y - Hitbox.BODY_HALF_HEIGHT, 0)
	return dx * dx + dy * dy + dz * dz <= Hitbox.BODY_RADIUS * Hitbox.BODY_RADIUS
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
