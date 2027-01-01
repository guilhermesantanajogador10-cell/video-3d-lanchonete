--!strict
-- Tamanho de tela para posicionar botões de toque.

local Workspace = game:GetService("Workspace")

local Screen = {}

-- Mesmo critério do botão de pulo do Roblox.
function Screen.isSmall(): boolean
	local camera = Workspace.CurrentCamera
	return camera == nil or math.min(camera.ViewportSize.X, camera.ViewportSize.Y) <= 500
end

return Screen
