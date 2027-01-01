--!strict
-- Único Script do servidor. Duas fases: todos se preparam, depois todos começam.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Network.Net)
local Collision = require(script.Collision)
local CombatService = require(script.Systems.CombatService)
local CharacterService = require(script.Systems.CharacterService)
local DummyService = require(script.Systems.DummyService)
local DevTools = require(script.Systems.DevTools)
local SettingsService = require(script.Systems.SettingsService)

Net.createAll()
Collision.init()
SettingsService.init()
CombatService.init()
CharacterService.init()
DevTools.init()

CombatService.start()
CharacterService.start()
task.spawn(DummyService.start)
