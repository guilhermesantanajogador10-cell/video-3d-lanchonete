--!strict
-- Guarda as preferências e o personagem escolhido. Sem DataStore (Studio sem acesso às
-- APIs, lugar não publicado) tudo funciona, mas só vale até o jogador sair.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Shared
local Kits = require(Shared.Characters.Kits)
local Preferences = require(Shared.Interface.Preferences)
local Net = require(Shared.Network.Net)
local RateLimiter = require(Shared.Network.RateLimiter)
local ServerConfig = require(ServerStorage.ServerConfig)

type Entry = {
	preferences: Preferences.Preferences,
	edited: Preferences.Change, -- o que o jogador mudou nesta partida
	settled: boolean, -- a primeira leitura terminou, bem ou mal
	canSave: boolean, -- a leitura deu certo: gravar não apaga algo que não vimos
	changed: boolean,
}

local SettingsService = {}

local STORE_NAME = "Preferences_v1"
local ATTEMPTS = 3
local RETRY_WAIT = 1 -- segundos, vezes o número da tentativa

local entries: { [Player]: Entry } = {}
local limiter = RateLimiter.new(ServerConfig.Settings.ratePerSecond, ServerConfig.Settings.burst)
local store: DataStore? = nil
local remote: RemoteEvent

local function keyOf(player: Player): string
	return `p{player.UserId}`
end

-- Conjunto completo e válido, com a mudança por cima.
local function build(base: unknown, change: unknown): Preferences.Preferences
	local preferences = Preferences.merge(Preferences.sanitize(base), change)
	if not Kits.has(preferences.character) then
		preferences.character = Kits.DEFAULT
	end
	return preferences
end

local function save(player: Player)
	local entry, target = entries[player], store
	if not target or not entry or not entry.changed or not entry.canSave then
		return
	end
	for attempt = 1, ATTEMPTS do
		local ok, message = pcall(function()
			target:SetAsync(keyOf(player), entry.preferences)
		end)
		if ok then
			entry.changed = false
			return
		end
		warn(`preferências não salvas ({attempt}/{ATTEMPTS}): {message}`)
		if attempt < ATTEMPTS then
			task.wait(RETRY_WAIT * attempt)
		end
	end
end

-- Pode demorar: espera o DataStore.
function SettingsService.load(player: Player)
	local entry: Entry = {
		preferences = build(nil, nil),
		edited = {},
		settled = false,
		canSave = false,
		changed = false,
	}
	entries[player] = entry
	local target = store
	if target then
		for attempt = 1, ATTEMPTS do
			local ok, value = pcall(function()
				return target:GetAsync(keyOf(player))
			end)
			if ok then
				entry.canSave = true
				if value ~= nil then
					entry.preferences = build(value, entry.edited)
					remote:FireClient(player, entry.preferences)
				end
				break
			end
			warn(`preferências não carregadas ({attempt}/{ATTEMPTS}): {value}`)
			entry.settled = true -- as outras tentativas não seguram o nascimento
			if attempt < ATTEMPTS then
				task.wait(RETRY_WAIT * attempt)
			end
			if entries[player] ~= entry then
				return -- saiu do jogo
			end
		end
	end
	entry.settled = true
end

function SettingsService.waitFor(player: Player, seconds: number)
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local entry = entries[player]
		if not entry or entry.settled then
			return
		end
		task.wait(0.1)
	end
end

function SettingsService.character(player: Player): string
	local entry = entries[player]
	return if entry then entry.preferences.character else Kits.DEFAULT
end

-- Chega só o que mudou. O resto pode ainda nem ter sido lido.
local function onReceive(player: Player, value: unknown)
	local entry = entries[player]
	if entry and RateLimiter.allow(limiter, player, os.clock()) then
		for key, item in Preferences.change(value) do
			entry.edited[key] = item
		end
		entry.preferences = build(entry.preferences, entry.edited)
		entry.changed = true
	end
end

function SettingsService.init()
	remote = Net.get("Settings")
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn(`preferências só valem nesta partida: {result}`)
	end
	remote.OnServerEvent:Connect(onReceive)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		entries[player] = nil
		RateLimiter.forget(limiter, player)
	end)
	game:BindToClose(function()
		local pending = 0
		for player in entries do
			pending += 1
			task.spawn(function()
				save(player)
				pending -= 1
			end)
		end
		while pending > 0 do
			task.wait()
		end
	end)
end

return SettingsService
