--!strict
-- Monta a HUD e a mantém em dia com um laço só. Cuida também da faixa de cima: o botão
-- do menu e os indicadores de FPS e ping.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FighterView = require(script.Parent.Parent.FighterView)
local Settings = require(script.Parent.Parent.Settings)
local Theme = require(script.Parent.Parent.Theme)
local CombatHud = require(script.Parent.CombatHud)
local Menu = require(script.Parent.Menu)
local TouchHud = require(script.Parent.TouchHud)

local HudController = {}

local INTERVAL = 1 / 20
local STATS_INTERVAL = 0.5
local LOW_FPS = 30

local player = Players.LocalPlayer
local stats: TextLabel

local function buildTopbar()
	local screen = Theme.screen("Topbar", 2)
	-- A faixa livre ao lado dos botões do Roblox.
	screen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	local open = Theme.button("MenuButton", "Menu", 17, screen)
	open.AnchorPoint = Vector2.new(0, 0.5)
	open.Position = UDim2.new(0, 10, 0.5, 0)
	open.Size = UDim2.new(0, 72, 1, -8)
	open.BackgroundColor3 = Theme.INK
	open.BackgroundTransparency = 0.3
	open.Selectable = false -- no controle o menu abre pelo direcional
	open.Activated:Connect(Menu.toggle)
	stats = Theme.label("Stats", "", 15, screen)
	stats.AnchorPoint = Vector2.new(0, 0.5)
	stats.Position = UDim2.new(0, 94, 0.5, 0)
	stats.Size = UDim2.new(0, 150, 1, 0)
	stats.TextStrokeTransparency = 0.6
	screen.Parent = player:WaitForChild("PlayerGui")
	Settings.onChange(function(preferences)
		stats.Visible = preferences.stats
	end)
end

function HudController.start()
	CombatHud.start()
	buildTopbar()
	local elapsed = 0
	local frames, statsElapsed = 0, 0
	RunService.PreRender:Connect(function(dt)
		frames += 1
		statsElapsed += dt
		if statsElapsed >= STATS_INTERVAL then
			local fps = math.round(frames / statsElapsed)
			stats.Text = `{fps} FPS   {math.round(player:GetNetworkPing() * 1000)} ms`
			stats.TextColor3 = if fps < LOW_FPS then Theme.DANGER else Theme.BONE
			frames, statsElapsed = 0, 0
		end
		elapsed += dt
		if elapsed >= INTERVAL then
			CombatHud.avoid(Menu.covers())
			local view = FighterView.read()
			if view then
				CombatHud.update(view, elapsed)
				TouchHud.update(view)
			end
			elapsed = 0
		end
	end)
end

return HudController
