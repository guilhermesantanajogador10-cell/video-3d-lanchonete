--!strict
-- Único LocalScript do jogo. A ordem importa: quem escuta vem antes de quem avisa.

local LocalFighter = require(script.LocalFighter)
local AnimationController = require(script.Controllers.AnimationController)
local EffectsController = require(script.Controllers.EffectsController)
local MovementController = require(script.Controllers.MovementController)
local CombatController = require(script.Controllers.CombatController)
local InputController = require(script.Controllers.InputController)
local DevOverlayController = require(script.Controllers.DevOverlayController)

AnimationController.start()
EffectsController.start()
MovementController.start()
CombatController.start()
InputController.start()
LocalFighter.start()
task.spawn(DevOverlayController.start)
