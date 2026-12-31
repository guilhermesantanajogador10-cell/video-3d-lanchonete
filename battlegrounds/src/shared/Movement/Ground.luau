--!strict
-- "Está no ar?" medido do mesmo jeito no servidor e no cliente. Se cada lado
-- usasse um critério, o 4º golpe seria downslam em um e M1 no outro.
-- Usa uma caixa, não um raio: na beirada o centro do corpo já passou do apoio.

local Workspace = game:GetService("Workspace")

local SIZE = Vector3.new(1.6, 1, 1.6)
local REACH = Vector3.new(0, -3.4, 0) -- a caixa termina 3,9 studs abaixo do centro

local params = RaycastParams.new()
params.CollisionGroup = "Fighters" -- lutadores não servem de chão

local Ground = {}

function Ground.isAirborne(root: BasePart): boolean
	return Workspace:Blockcast(CFrame.new(root.Position), SIZE, REACH, params) == nil
end

return Ground
