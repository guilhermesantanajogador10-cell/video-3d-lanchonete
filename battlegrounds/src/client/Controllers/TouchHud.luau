--!strict
-- Botões de toque: golpe, defesa, dash, voo, as quatro habilidades e a Ultimate. Os do
-- voo (Lock-on e Descer) são do FlightHud, que só os cria no ar.

local UserInputService = game:GetService("UserInputService")

local FighterView = require(script.Parent.Parent.FighterView)
local Theme = require(script.Parent.Parent.Theme)
local TouchButton = require(script.Parent.Parent.TouchButton)
local TouchLayout = require(script.Parent.Parent.TouchLayout)

export type Handler = { began: () -> (), ended: () -> () }

local TouchHud = {}

local TITLES = {
	{ id = "Basic", title = "Golpe" },
	{ id = "Block", title = "Defesa" },
	{ id = "Dash", title = "Dash" },
	{ id = "Flight", title = "Voar" },
	{ id = "Ability1", title = "" },
	{ id = "Ability2", title = "" },
	{ id = "Ability3", title = "" },
	{ id = "Ability4", title = "" },
	{ id = "Ultimate", title = "Ultimate" },
}

local faces: { [string]: TouchButton.Face } = {}
local tinted = ""

function TouchHud.start(handlers: { [string]: Handler })
	if not UserInputService.TouchEnabled then
		return
	end
	local screen = TouchLayout.screen("TouchHud", true)
	for _, item in TITLES do
		local face = TouchButton.new(item.id, item.title, screen)
		local handler = handlers[item.id]
		TouchButton.hold(face.button, handler.began, handler.ended)
		TouchLayout.track(item.id, face)
		faces[item.id] = face
	end
end

local function setTitle(face: TouchButton.Face, name: string)
	face.title.Text = (string.gsub(name, " ", "\n"))
end

function TouchHud.update(view: FighterView.View)
	local ultimate = faces.Ultimate
	if not ultimate then
		return
	end
	if tinted ~= view.kitId then
		tinted = view.kitId
		-- Só os poderes levam a cor da energia; golpe, defesa, dash e voo ficam neutros.
		TouchButton.tint(ultimate, Theme.energy(view.kitId))
		for index in view.slots do
			TouchButton.tint(faces[`Ability{index}`], Theme.energy(view.kitId))
		end
	end
	for index, slot in view.slots do
		local face = faces[`Ability{index}`]
		local isReady = slot.left <= 0
		setTitle(face, slot.name)
		TouchButton.show(face, if isReady then nil else slot.share, isReady, FighterView.seconds(slot.left))
	end
	local dash = view.dash
	TouchButton.show(faces.Dash, if dash.left > 0 then dash.share else nil, false, FighterView.seconds(dash.left))
	local label = if view.isUltimate then `{math.ceil(view.ultimateLeft)}s` else `{math.floor(view.meter * 100)}%`
	TouchButton.show(ultimate, view.meter, view.isReady or view.isUltimate, label)
end

return TouchHud
