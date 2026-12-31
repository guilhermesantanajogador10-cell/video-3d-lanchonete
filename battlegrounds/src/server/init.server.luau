--!strict
-- Único Script do servidor. Duas fases: todos se preparam, depois todos começam.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Network.Net)
local Collision = require(script.Collision)
local MovementGuard = require(script.Systems.MovementGuard)
local CombatService = require(script.Systems.CombatService)
local CharacterService = require(script.Systems.CharacterService)
local DummyService = require(script.Systems.DummyService)
local DevTools = require(script.Systems.DevTools)

Net.createAll()
Collision.init()
CombatService.init()
CharacterService.init()
DevTools.init()

CombatService.start()
MovementGuard.start()
CharacterService.start()
task.spawn(DummyService.start)
