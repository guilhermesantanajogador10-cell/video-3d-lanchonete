--!strict
-- Quem está lutando agora e as instâncias de cada um. Só o CombatService
-- registra e remove; os outros sistemas consultam.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PositionHistory = require(ReplicatedStorage.Shared.Combat.PositionHistory)
local MovementBudget = require(ReplicatedStorage.Shared.Combat.MovementBudget)
local Mover = require(ReplicatedStorage.Shared.Movement.Mover)
local RigBuilder = require(script.Parent.Rig.RigBuilder)

export type Record = {
	id: number,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	player: Player?,
	history: PositionHistory.History,
	mover: Mover.Mover,
	ragdoll: RigBuilder.RagdollRig,
	isRagdolled: boolean,
	inCustody: boolean, -- o servidor simula a física deste corpo
	budget: MovementBudget.Budget,
	lastPosition: Vector3,
	lastGood: CFrame,
	travelled: number, -- caminho percorrido desde a última amostra
	climbed: number,
	speedLimit: number, -- velocidade permitida no estado atual
	previousSpeed: number,
	previousSpeedUntil: number,
	graceUntil: number,
	anchor: CFrame?, -- chegada do último teletransporte, até o dono confirmar
	anchorUntil: number,
	flying: boolean, -- cópia do que o núcleo decidiu
	launched: boolean, -- lançado em voo: a gravidade age até o próximo golpe ou o fim do stun
	drift: Vector3, -- velocidade de voo dos bonecos
	stateScale: number, -- fração da velocidade permitida pelo estado
}

local FighterRegistry = {}

local records: { [number]: Record } = {}
local byModel: { [Model]: Record } = {}
local nextId = 0

function FighterRegistry.create(model: Model, player: Player?): Record
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local attachment = root:FindFirstChild("RootAttachment") :: Attachment
	nextId += 1
	local record: Record = {
		id = nextId,
		model = model,
		root = root,
		humanoid = humanoid,
		player = player,
		history = PositionHistory.new(),
		mover = Mover.new(root, attachment, "ServerMover"),
		ragdoll = RigBuilder.ragdollRig(model),
		isRagdolled = false,
		inCustody = false,
		budget = MovementBudget.new(),
		lastPosition = root.Position,
		lastGood = root.CFrame,
		travelled = 0,
		climbed = 0,
		speedLimit = 0,
		previousSpeed = 0,
		previousSpeedUntil = 0,
		graceUntil = 0,
		anchor = nil,
		anchorUntil = 0,
		flying = false,
		launched = false,
		drift = Vector3.zero,
		stateScale = 1,
	}
	records[record.id] = record
	byModel[model] = record
	return record
end

function FighterRegistry.remove(record: Record)
	records[record.id] = nil
	byModel[record.model] = nil
	Mover.destroy(record.mover)
end

function FighterRegistry.get(id: number): Record?
	return records[id]
end

function FighterRegistry.fromModel(model: Model): Record?
	return byModel[model]
end

function FighterRegistry.fromPlayer(player: Player): Record?
	local character = player.Character
	return if character then byModel[character] else nil
end

-- Onde o lutador está para o combate. Logo após um teletransporte o corpo, que é
-- do cliente, ainda aparece no lugar antigo: vale a chegada decidida aqui.
function FighterRegistry.frame(record: Record): CFrame
	return record.anchor or record.root.CFrame
end

function FighterRegistry.all(): { [number]: Record }
	return records
end

return FighterRegistry
