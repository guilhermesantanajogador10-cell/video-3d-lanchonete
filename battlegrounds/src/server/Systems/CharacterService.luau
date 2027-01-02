--!strict
-- Ciclo de vida dos jogadores: entrar, nascer, morrer, renascer, sair.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local Kits = require(ReplicatedStorage.Shared.Characters.Kits)
local RigBuilder = require(script.Parent.Parent.Rig.RigBuilder)
local Collision = require(script.Parent.Parent.Collision)
local FighterRegistry = require(script.Parent.Parent.FighterRegistry)
local CombatService = require(script.Parent.CombatService)
local SettingsService = require(script.Parent.SettingsService)

local CharacterService = {}

local SPAWN_ATTEMPTS = 5
local LOAD_PATIENCE = 3 -- segundos: sem resposta do DataStore, nasce com o padrão
-- O chão é Persistent: chega inteiro, mas só depois de o jogador entrar. Nascer antes
-- seria cair no vazio. Conta desde a entrada, e o celular ainda está baixando o jogo:
-- por isso a folga. Sem o aviso neste prazo, nasce assim mesmo.
-- O atributo encurta a espera na versão para o Rustudio (tools/rustudio-build).
local MAP_PATIENCE = (Workspace:GetAttribute("MapPatience") :: number?) or 20

local hasMap: { [Player]: boolean } = {}
local mapDeadline: { [Player]: number } = {}

local function waitForMap(player: Player)
	while not hasMap[player] and player.Parent == Players and os.clock() < (mapDeadline[player] or 0) do
		task.wait(0.1)
	end
end

local function spawnPlayer(player: Player)
	waitForMap(player) -- também ao renascer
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
	-- A escolha vale a partir deste nascimento: trocar no meio da luta curaria.
	local kitId = SettingsService.character(player)
	RigBuilder.dress(character, kitId)
	Collision.apply(character)
	-- A física só pode ser atribuída com o modelo já no Workspace.
	if not character:IsDescendantOf(Workspace) then
		character.AncestryChanged:Wait()
	end
	if player.Character ~= character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	CombatService.register(character, kitId, player, function()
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
	mapDeadline[player] = os.clock() + MAP_PATIENCE
	task.spawn(SettingsService.load, player)
	SettingsService.waitFor(player, LOAD_PATIENCE)
	spawnPlayer(player)
end

function CharacterService.init()
	Players.CharacterAutoLoads = false
	local starter = RigBuilder.build(Kits.DEFAULT)
	starter.Name = "StarterCharacter"
	starter.Parent = StarterPlayer
end

function CharacterService.start()
	Workspace.PersistentLoaded:Connect(function(player)
		if player.Parent == Players then -- quem já saiu não volta para a tabela
			hasMap[player] = true
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		hasMap[player] = nil
		mapDeadline[player] = nil
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return CharacterService
