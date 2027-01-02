--!nocheck
-- Gera src/world/Map.rbxm a partir de layout.luau.
-- Uso, na pasta do projeto:  lune run tools/map/build [pecas.json]
-- O segundo arquivo é opcional e serve para desenhar o mapa fora do Studio.

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local layout = require("./layout")

local Instance, Enum, UDim2, Vector2 = roblox.Instance, roblox.Enum, roblox.UDim2, roblox.Vector2

-- Chão, limite, arena e treino ficam sempre carregados: sem eles o corpo cairia. As
-- montanhas são o horizonte, e quem decola logo ao nascer chega às ilhas em segundos. O
-- resto pode sair da memória quando está longe.
local PERSISTENT = { Terreno = true, Montanhas = true, Limite = true, Arena = true, Treino = true, Ilhas = true }

local function sign(part, text)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Texto"
	gui.Face = Enum.NormalId.Back -- virada para quem chega
	gui.CanvasSize = Vector2.new(800, 200)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = roblox.Color3.fromRGB(227, 218, 202)
	label.FontFace = roblox.Font.fromEnum(Enum.Font.Oswald)
	label.Parent = gui
	gui.Parent = part
end

local function instanceOf(item)
	local part = Instance.new(item.class)
	part.Name = item.name
	part.Anchored = true
	part.Size = item.size
	part.CFrame = item.frame
	part.Color = item.color
	part.Material = Enum.Material[item.material]
	part.Transparency = item.transparency
	part.CastShadow = item.shadow
	part.CanCollide = not item.ghost
	part.CanQuery = not item.ghost
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if item.shape then
		part.Shape = Enum.PartType[item.shape]
	end
	if item.class == "SpawnLocation" then
		part.Neutral = true
		part.Duration = 0
	end
	if item.detail then
		part:AddTag("MapDetail")
	end
	if item.text then
		sign(part, item.text)
	end
	return part
end

local parts = layout()
local map = Instance.new("Folder")
map.Name = "Map"
local groups, counts = {}, {}
for _, item in parts do
	local group = groups[item.group]
	if not group then
		group = Instance.new(if PERSISTENT[item.group] then "Model" else "Folder")
		group.Name = item.group
		if PERSISTENT[item.group] then
			group.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
		group.Parent = map
		groups[item.group], counts[item.group] = group, 0
	end
	instanceOf(item).Parent = group
	counts[item.group] += 1
end
fs.writeFile("src/world/Map.rbxm", roblox.serializeModel({ map }))

print(`{#parts} peças`)
for name, count in counts do
	print(`  {name}: {count}`)
end

if process.args[1] then
	local list = {}
	for _, item in parts do
		table.insert(list, {
			kind = if item.shape == "Cylinder" then "cylinder" elseif item.class == "WedgePart" then "wedge" else "box",
			group = item.group,
			size = { item.size.X, item.size.Y, item.size.Z },
			frame = { item.frame:GetComponents() },
			color = { item.color.R, item.color.G, item.color.B },
			alpha = 1 - item.transparency,
			shadow = item.shadow,
			material = item.material,
		})
	end
	fs.writeFile(process.args[1], serde.encode("json", list))
end
