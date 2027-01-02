--!strict
-- O aviso de carregamento e o que o mapa deixa de mostrar conforme a qualidade. Nada aqui tem colisão, então
-- esconder não muda nada na luta.
--   Baixa: sem os enfeites de etiqueta "MapDetail" (posta pelo gerador, em tools/map).
--   Baixa e média: sem brilho e sem raios de sol, que custam um passe de tela cada.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Settings = require(script.Parent.Parent.Settings)
local Theme = require(script.Parent.Parent.Theme)

local MapController = {}

local TAG = "MapDetail"
local DETAIL_QUALITY = 2
local GLOW_QUALITY = 3

local isHidden = false

local function update(detail: Instance)
	(detail :: BasePart).LocalTransparencyModifier = if isHidden then 1 else 0
end

-- O servidor espera o chão chegar antes de criar o corpo. Até lá a tela diz por quê.
local function showLoading()
	local player = Players.LocalPlayer
	if player.Character then
		return
	end
	local screen = Theme.screen("Carregando", 50)
	screen.IgnoreGuiInset = true
	local cover = Theme.block("Fundo", Theme.INK, 0, screen)
	cover.Size = UDim2.fromScale(1, 1)
	local label = Theme.label("Texto", "CARREGANDO O MAPA", 24, cover)
	label.Size = UDim2.fromScale(1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Center
	screen.Parent = player:WaitForChild("PlayerGui")
	local connection: RBXScriptConnection
	local function finish()
		connection:Disconnect()
		screen:Destroy()
	end
	connection = player.CharacterAdded:Connect(finish)
	if player.Character then -- nasceu enquanto a tela era montada
		finish()
	end
end

function MapController.start()
	task.spawn(showLoading)
	-- Com StreamingEnabled as peças chegam durante a partida inteira.
	CollectionService:GetInstanceAddedSignal(TAG):Connect(update)
	Settings.onChange(function(preferences)
		local quality: number = (preferences :: any)[Settings.QUALITY]
		for _, effect in Lighting:GetChildren() do
			if effect:IsA("BloomEffect") or effect:IsA("SunRaysEffect") then
				effect.Enabled = quality >= GLOW_QUALITY
			end
		end
		local hide = quality < DETAIL_QUALITY
		if hide ~= isHidden then
			isHidden = hide
			for _, detail in CollectionService:GetTagged(TAG) do
				update(detail)
			end
		end
	end)
end

return MapController
