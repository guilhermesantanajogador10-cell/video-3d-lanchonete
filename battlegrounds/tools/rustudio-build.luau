--!nocheck
-- Gera Battlegrounds-Rustudio.rbxl a partir do Battlegrounds.rbxlx: o mesmo jogo mais
-- tools/rustudio/Ajustes.client.luau. Serve para testar no Rustudio, pelo celular.
-- Uso, na pasta do projeto e depois do rojo build:  lune run tools/rustudio-build

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local place = roblox.deserializePlace(fs.readFile("Battlegrounds.rbxlx"))
local script = roblox.Instance.new("LocalScript")
script.Name = "AjustesRustudio"
script.Source = fs.readFile("tools/rustudio/Ajustes.client.luau")
script.Parent = place:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
-- Não se sabe se o Rustudio avisa que o chão chegou: sem aviso, a espera é curta.
place:GetService("Workspace"):SetAttribute("MapPatience", 4)
fs.writeFile("Battlegrounds-Rustudio.rbxl", roblox.serializePlace(place))
print("Battlegrounds-Rustudio.rbxl")
