--!strict
-- Painel de leitura para testes. Só existe no Studio; não é a HUD.
--   H  mostra o painel e as hitboxes    K  enche a barra    L  reinicia os bonecos

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Hitbox = require(Shared.Combat.Hitbox)
local Kits = require(Shared.Characters.Kits)
local Net = require(Shared.Network.Net)
local CombatController = require(script.Parent.CombatController)
local EffectsController = require(script.Parent.EffectsController)

local DevOverlayController = {}

local INTERVAL = 0.1
local player = Players.LocalPlayer
local showHitboxes = false

local function cooldownText(cooldowns: { [string]: number }, key: string, now: number): string
	local left = (cooldowns[key] or 0) - now
	return if left > 0 then string.format("%.1fs", left) else "ok"
end

local function readout(fps: number): string
	local fighter = CombatController.fighter()
	local character = player.Character
	if not fighter or not character then
		return "aguardando personagem"
	end
	local now = Workspace:GetServerTimeNow()
	local meter = (character:GetAttribute("Meter") :: number?) or 0
	return table.concat({
		string.format("FPS %d   ping %d ms", fps, player:GetNetworkPing() * 1000),
		`estado (previsto) {fighter.state}   servidor {character:GetAttribute("State")}`,
		`M1 {fighter.chainStep}/4   barra {meter}%   voo {if fighter.flying then "ligado" else "desligado"}`,
		`dash frente/trás {cooldownText(fighter.cooldowns, "DashFront", now)}   lados {cooldownText(fighter.cooldowns, "DashSide", now)}`,
		`H hitboxes [{if showHitboxes then "x" else " "}]   K barra cheia   L reinicia bonecos`,
	}, "\n")
end

local function onAction(code: number, model: Model?, attackNumber: number, startedAt: number)
	if not showHitboxes or code ~= Net.Code.Action or not model then
		return
	end
	local attack = Kits.attackFromNumber(attackNumber)
	if not attack then
		return
	end
	for _, hit in attack.hits do
		task.delay(math.max(0, startedAt + hit.at - Workspace:GetServerTimeNow()), function()
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local flying = model:GetAttribute("Flying") == true
				EffectsController.showBox(Hitbox.boxCFrame(root.CFrame, hit.offset, flying), hit.size, hit.active + 0.1)
			end
		end)
	end
end

function DevOverlayController.start()
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("DevOverlay") :: ScreenGui
	gui.Enabled = false
	if not RunService:IsStudio() then
		return
	end
	local label = gui:WaitForChild("Readout") :: TextLabel

	Net.get("Combat").OnClientEvent:Connect(onAction)
	local dev = Net.get("Dev")
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		elseif input.KeyCode == Enum.KeyCode.H then
			showHitboxes = not showHitboxes
			gui.Enabled = showHitboxes
		elseif input.KeyCode == Enum.KeyCode.K then
			dev:FireServer("FillMeter")
		elseif input.KeyCode == Enum.KeyCode.L then
			dev:FireServer("ResetDummies")
		end
	end)

	local frames, elapsed = 0, 0
	RunService.PreRender:Connect(function(dt)
		frames += 1
		elapsed += dt
		if elapsed >= INTERVAL then
			if gui.Enabled then
				label.Text = readout(math.round(frames / elapsed))
			end
			frames, elapsed = 0, 0
		end
	end)
end

return DevOverlayController
