--!strict
-- O que o mapa deixa de mostrar conforme a qualidade. Nada aqui tem colisão, então
-- esconder não muda nada na luta.
--   Baixa: sem os enfeites de etiqueta "MapDetail" (posta pelo gerador, em tools/map).
--   Baixa e média: sem brilho e sem raios de sol, que custam um passe de tela cada.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Settings = require(script.Parent.Parent.Settings)

local MapController = {}

local TAG = "MapDetail"
local DETAIL_QUALITY = 2
local GLOW_QUALITY = 3

local isHidden = false

local function update(detail: Instance)
	(detail :: BasePart).LocalTransparencyModifier = if isHidden then 1 else 0
end

function MapController.start()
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
