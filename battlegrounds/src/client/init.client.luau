--!strict
-- Único LocalScript do jogo. A ordem importa: quem escuta vem antes de quem avisa.

local LocalFighter = require(script.LocalFighter)
local Settings = require(script.Settings)
local TouchLayout = require(script.TouchLayout)
local AnimationController = require(script.Controllers.AnimationController)
local EffectsController = require(script.Controllers.EffectsController)
local MovementController = require(script.Controllers.MovementController)
local CombatController = require(script.Controllers.CombatController)
local InputController = require(script.Controllers.InputController)
local HudController = require(script.Controllers.HudController)
local MapController = require(script.Controllers.MapController)
local DevOverlayController = require(script.Controllers.DevOverlayController)

Settings.start()
TouchLayout.start()
AnimationController.start()
EffectsController.start()
MovementController.start()
CombatController.start()
InputController.start()
LocalFighter.start()
-- Não mexem no lutador. À parte: um erro na tela não pode impedir o combate.
task.spawn(MapController.start)
task.spawn(HudController.start)
task.spawn(DevOverlayController.start)
