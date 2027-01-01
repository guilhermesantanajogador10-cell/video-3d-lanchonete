--!strict
-- O personagem local vivo e suas peças. Avisa os controladores quando muda.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mover = require(ReplicatedStorage.Shared.Movement.Mover)

export type Body = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	mover: Mover.Mover,
}

local LocalFighter = {}

local player = Players.LocalPlayer
local current: Body? = nil
local listeners: { (Body) -> () } = {}
local despawnListeners: { () -> () } = {}

function LocalFighter.get(): Body?
	return current
end

function LocalFighter.onSpawn(listener: (Body) -> ())
	table.insert(listeners, listener)
	if current then
		listener(current)
	end
end

-- Avisa antes de o corpo deixar de valer.
function LocalFighter.onDespawn(listener: () -> ())
	table.insert(despawnListeners, listener)
end

local function clear()
	if current then
		for _, listener in despawnListeners do
			listener()
		end
		Mover.destroy(current.mover)
		current = nil
	end
end

local function onCharacter(model: Model)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local humanoid = model:WaitForChild("Humanoid", 10)
	local attachment = root and root:WaitForChild("RootAttachment", 10)
	if not root or not humanoid or not attachment or player.Character ~= model then
		return
	end
	local body: Body = {
		model = model,
		root = root :: BasePart,
		humanoid = humanoid :: Humanoid,
		mover = Mover.new(root :: BasePart, attachment :: Attachment, "ClientMover"),
	}
	clear()
	current = body
	for _, listener in listeners do
		listener(body)
	end
end

function LocalFighter.start()
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function(model)
		if current and current.model == model then
			clear()
		end
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return LocalFighter
