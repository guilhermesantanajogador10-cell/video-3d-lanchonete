--!strict
-- O que a HUD mostra do lutador local, lido da previsão: a recarga aparece no mesmo
-- quadro do toque. A tabela devolvida é reaproveitada; não a guarde.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.Combat)
local Roster = require(Shared.Characters.Roster)
local CombatController = require(script.Parent.Controllers.CombatController)
local LocalFighter = require(script.Parent.LocalFighter)

export type Slot = {
	name: string,
	left: number, -- segundos até poder usar de novo
	share: number, -- 0 acabou de usar, 1 pronta
}

export type View = {
	kitId: string,
	health: number, -- 0 a 1
	healthPoints: number,
	slots: { Slot },
	dash: Slot,
	ultimateName: string,
	isUltimate: boolean,
	isReady: boolean, -- a Ultimate pode ser ativada
	meter: number, -- 0 a 1; durante a Ultimate, o tempo que resta
	ultimateLeft: number,
}

local FighterView = {}

local function slot(name: string): Slot
	return { name = name, left = 0, share = 1 }
end

local view: View = {
	kitId = "",
	health = 0,
	healthPoints = 0,
	slots = { slot(""), slot(""), slot(""), slot("") },
	dash = slot("Dash"),
	ultimateName = "",
	isUltimate = false,
	isReady = false,
	meter = 0,
	ultimateLeft = 0,
}

function FighterView.roster(kitId: string): Roster.RosterEntry
	for _, entry in Roster do
		if entry.id == kitId then
			return entry
		end
	end
	error(`personagem fora do elenco: {kitId}`)
end

local function setLeft(item: Slot, left: number, total: number)
	item.left = math.max(0, left)
	item.share = if total > 0 then math.clamp(1 - left / total, 0, 1) else 1
end

function FighterView.read(): View?
	local fighter, body = CombatController.fighter(), LocalFighter.get()
	if not fighter or not body then
		return nil
	end
	local now = Workspace:GetServerTimeNow()
	local kit = fighter.kit
	local entry = FighterView.roster(kit.id)
	local isUltimate = fighter.ultimateEnds > now
	local names = if isUltimate then entry.ultimate else entry.normal
	local attacks = if isUltimate then kit.ultimate else kit.abilities
	for index, item in view.slots do
		local attack = attacks[index]
		item.name = names[index]
		setLeft(item, (fighter.cooldowns[attack.id] or 0) - now, attack.cooldown)
	end
	-- O dash tem duas recargas, para frente e para os lados: vale a que volta antes.
	local front, side = Config.Dash.Front, Config.Dash.Left
	local frontLeft = (fighter.cooldowns[front.cooldownKey] or 0) - now
	local sideLeft = (fighter.cooldowns[side.cooldownKey] or 0) - now
	if frontLeft < sideLeft then
		setLeft(view.dash, frontLeft, front.cooldown)
	else
		setLeft(view.dash, sideLeft, side.cooldown)
	end

	local health = body.humanoid.Health
	view.kitId = kit.id
	view.healthPoints = math.ceil(health)
	view.health = math.clamp(health / math.max(1, body.humanoid.MaxHealth), 0, 1)
	view.ultimateName = entry.ultimateName
	view.isUltimate = isUltimate
	view.isReady = not isUltimate and fighter.meter >= Config.Meter.Max
	view.ultimateLeft = if isUltimate then fighter.ultimateEnds - now else 0
	view.meter = if isUltimate
		then math.clamp(view.ultimateLeft / Config.Meter.UltimateDuration, 0, 1)
		else math.clamp(fighter.meter / Config.Meter.Max, 0, 1)
	return view
end

-- "3.2" enquanto falta tempo; vazio quando está pronta.
function FighterView.seconds(left: number): string
	return if left > 0 then string.format("%.1f", math.max(0.1, left)) else ""
end

return FighterView
