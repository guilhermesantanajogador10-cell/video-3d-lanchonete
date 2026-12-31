--!strict
-- Grupos de colisão. Lutadores não colidem entre si: evita arremessos de física,
-- bloqueio de corpo e o atacante "surfar" na vítima.

local PhysicsService = game:GetService("PhysicsService")

local GROUP = "Fighters"

local Collision = {}

function Collision.init()
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
end

function Collision.apply(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = GROUP
		end
	end
end

return Collision
