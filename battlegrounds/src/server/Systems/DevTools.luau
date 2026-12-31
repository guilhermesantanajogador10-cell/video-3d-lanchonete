--!strict
-- Comandos de teste. A trava é no servidor: fora do Studio nada é aceito, mesmo
-- que alguém dispare o remote na mão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Net = require(ReplicatedStorage.Shared.Network.Net)
local RateLimiter = require(ReplicatedStorage.Shared.Network.RateLimiter)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local CombatService = require(script.Parent.CombatService)
local DummyService = require(script.Parent.DummyService)
local limits = require(ServerStorage.ServerConfig).Dev

local DevTools = {}

local commands: { [string]: (FighterRegistry.Record) -> () } = {
	FillMeter = CombatService.fillMeter,
	ResetDummies = function()
		DummyService.resetAll()
	end,
}

function DevTools.init()
	if not RunService:IsStudio() then
		return
	end
	local limiter = RateLimiter.new(limits.ratePerSecond, limits.burst)
	Net.get("Dev").OnServerEvent:Connect(function(player: Player, name: unknown)
		if typeof(name) ~= "string" or not RateLimiter.allow(limiter, player, os.clock()) then
			return
		end
		local command = commands[name]
		local record = FighterRegistry.fromPlayer(player)
		if command and record then
			command(record)
		end
	end)
end

return DevTools
