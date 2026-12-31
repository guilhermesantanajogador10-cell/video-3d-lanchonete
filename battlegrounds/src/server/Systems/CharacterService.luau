--!strict
-- Ciclo de vida dos jogadores: entrar, nascer, morrer, renascer, sair.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Kits = require(ReplicatedStorage.Shared.Characters.Kits)
local RigBuilder = require(script.Parent.Parent.Rig.RigBuilder)
local Collision = require(script.Parent.Parent.Collision)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local CombatService = require(script.Parent.CombatService)

local CharacterService = {}

local SPAWN_ATTEMPTS = 5

local function spawnPlayer(player: Player)
	-- CharacterAutoLoads está desligado: se esta chamada falhar, ninguém tenta de novo.
	for attempt = 1, SPAWN_ATTEMPTS do
		if player.Parent ~= Players then
			return
		end
		local ok, message = pcall(function()
			player:LoadCharacterAsync()
		end)
		if ok then
			return
		end
		warn(`não foi possível criar o personagem ({attempt}/{SPAWN_ATTEMPTS}): {message}`)
		task.wait(attempt)
	end
end

local function onCharacter(player: Player, character: Model)
	Collision.apply(character)
	-- A física só pode ser atribuída com o modelo já no Workspace.
	if not character:IsDescendantOf(workspace) then
		character.AncestryChanged:Wait()
	end
	if player.Character ~= character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	CombatService.register(character, Kits.DEFAULT, player, function()
		task.wait(Config.RespawnTime)
		if player.Character == character then
			spawnPlayer(player)
		end
	end)
end

local function onCharacterRemoving(character: Model)
	local record = FighterRegistry.fromModel(character)
	if record then
		CombatService.unregister(record)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(onCharacterRemoving)
	spawnPlayer(player)
end

function CharacterService.init()
	Players.CharacterAutoLoads = false
	local starter = RigBuilder.build(Kits.DEFAULT)
	starter.Name = "StarterCharacter"
	starter.Parent = StarterPlayer
end

function CharacterService.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return CharacterService
