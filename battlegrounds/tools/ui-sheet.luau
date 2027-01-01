--!nocheck
-- Desenha a interface em HTML a partir das instâncias que o próprio jogo cria no
-- simulador. Serve para conferir lugar, tamanho e cor sem o Studio; fonte e
-- transparências são aproximadas.
-- Uso, na pasta do projeto:  lune run tools/ui-sheet saida.html

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Engine = require("../tests/engine")

local Vector2, Enum = roblox.Vector2, roblox.Enum
local TOPBAR = 48
local out = {}

local function color(value, transparency)
	return string.format(
		"rgba(%d,%d,%d,%.3f)",
		math.round(value.R * 255),
		math.round(value.G * 255),
		math.round(value.B * 255),
		1 - (transparency or 0)
	)
end

local function length(udim)
	return `calc({udim.Scale * 100}% + {udim.Offset}px)`
end

local function draw(item)
	if not (item:IsA("Frame") or item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("ScrollingFrame")) then
		return
	end
	if item.Visible == false then
		return
	end
	local size, position, anchor = item.Size, item.Position, item.AnchorPoint or Vector2.new()
	local style = { "position:absolute", "box-sizing:border-box" }
	local function add(text) table.insert(style, text) end
	local list = item.Parent:FindFirstChild("UIListLayout")
	if list then
		style[1] = "position:relative"
	elseif position then
		add(`left:{length(position.X)}`)
		add(`top:{length(position.Y)}`)
	end
	if size then
		add(`width:{length(size.X)}`)
		add(`height:{if list then `{size.Y.Offset}px` else length(size.Y)}`)
	end
	add(`transform:translate({-anchor.X * 100}%,{-anchor.Y * 100}%) rotate({item.Rotation or 0}deg)`)
	if item.ZIndex then
		add(`z-index:{item.ZIndex}`)
	end
	local gradient = item:FindFirstChild("UIGradient")
	if gradient and gradient.Enabled then
		local keys = gradient.Color.Keypoints
		local edge = (0.5 + gradient.Offset.Y) * 100
		local opacity = item.BackgroundTransparency
		add(`background:linear-gradient({color(keys[1].Value, opacity)} {edge}%,{color(keys[4].Value, opacity)} {edge}%)`)
	elseif item.BackgroundColor3 and (item.BackgroundTransparency or 0) < 1 then
		add(`background:{color(item.BackgroundColor3, item.BackgroundTransparency)}`)
	end
	if item:FindFirstChild("UICorner") then
		add("border-radius:50%")
	end
	local stroke = item:FindFirstChild("UIStroke")
	if stroke then
		add(`box-shadow:0 0 0 {stroke.Thickness}px {color(stroke.Color, stroke.Transparency)}`)
	end
	local text = ""
	if item.Text and item.Text ~= "" then
		local align = if item:IsA("TextButton") or item.TextXAlignment == Enum.TextXAlignment.Center
			then "center"
			elseif item.TextXAlignment == Enum.TextXAlignment.Right then "flex-end"
			else "flex-start"
		local vertical = if item.TextYAlignment == Enum.TextYAlignment.Top then "flex-start" else "center"
		-- No Roblox o texto ocupa toda a altura da linha: TextSize é a linha, não a letra.
		text = `<span style="position:absolute;inset:0;display:flex;justify-content:{align};align-items:{vertical};`
			.. `font-size:{item.TextSize * 0.72}px;line-height:{item.TextSize * 1.05 * (item.LineHeight or 1)}px;`
			.. `color:{color(item.TextColor3, item.TextTransparency)};`
			.. `text-align:{if align == "center" then "center" else "left"};`
			.. `white-space:{if item.TextWrapped then "pre-wrap" else "pre"}">{item.Text}</span>`
	end
	table.insert(out, `<div data-n="{item.Name}" style="{table.concat(style, ";")}">{text}`)
	for _, child in item:GetChildren() do
		draw(child)
	end
	table.insert(out, "</div>")
end

local function shot(title, size, options, prepare)
	local engine = Engine.new(options)
	engine.workspace.CurrentCamera.ViewportSize = size
	engine.start()
	engine.run(1)
	local s = { engine = engine }
	s.menu = engine.client.require(engine.clientTree.Controllers.Menu)
	s.registry = engine.server.require(engine.serverTree.FighterRegistry)
	s.service = engine.server.require(engine.serverTree.Systems.CombatService)
	function s.tap(name)
		engine.press(name, true)
		engine.press(name, false)
	end
	function s.open(tab)
		engine.as("client", s.menu.open)
		s.click("Menu", tab)
		engine.run(0.1)
	end
	function s.click(gui, name)
		for _, item in engine.player.PlayerGui:FindFirstChild(gui):GetDescendants() do
			if item.Name == name and item:IsA("TextButton") then
				engine.as("client", function() item.Activated:Fire() end)
				return
			end
		end
		error(name)
	end
	prepare(s)
	table.insert(out, `<h2>{title}</h2><section style="width:{size.X}px;height:{size.Y}px">`)
	local screens = engine.player.PlayerGui:GetChildren()
	table.sort(screens, function(a, b) return (a.DisplayOrder or 0) < (b.DisplayOrder or 0) end)
	for _, screen in screens do
		if screen:IsA("ScreenGui") and screen.Enabled and screen.Name ~= "DevOverlay" and screen.Name ~= "Cinematic" then
			local isTop = screen.Name == "Topbar"
			table.insert(out, `<div style="position:absolute;left:{if isTop then 130 else 0}px;right:0;`
				.. (if isTop then `top:0;height:{TOPBAR}px` else `top:{TOPBAR}px;bottom:0`) .. `">`)
			for _, child in screen:GetChildren() do
				draw(child)
			end
			table.insert(out, "</div>")
		end
	end
	table.insert(out, "</section>")
end

local PHONE, TABLET, DESKTOP = Vector2.new(800, 360), Vector2.new(1024, 768), Vector2.new(1280, 720)
local PC = { touch = false }

local function fight(s)
	local me = s.registry.fromPlayer(s.engine.player)
	s.service.fillMeter(me)
	s.engine.run(0.1)
	s.tap("Ability1")
	s.engine.run(0.9)
	me.humanoid.Health = 58
	s.engine.run(0.2)
end

shot("celular: lutando, Ultimate pronta, em voo", PHONE, {}, function(s)
	s.tap("Flight")
	s.engine.run(0.5)
	fight(s)
end)
shot("celular: Ultimate ativa, pouca vida", PHONE, {}, function(s)
	s.service.fillMeter(s.registry.fromPlayer(s.engine.player))
	s.engine.run(0.1)
	s.tap("Ultimate")
	s.engine.run(8)
	s.registry.fromPlayer(s.engine.player).humanoid.Health = 22
	s.engine.run(0.3)
end)
shot("celular: personagens", PHONE, {}, function(s) s.open("Personagem") end)
shot("celular: ajustes", PHONE, {}, function(s) s.open("Ajustes") end)
shot("celular: mover botões", PHONE, {}, function(s)
	s.open("Controles")
	s.click("Menu", "EditButtons")
	s.engine.run(0.1)
end)
shot("tablet: em voo", TABLET, {}, function(s)
	s.tap("Flight")
	s.engine.run(0.5)
	fight(s)
end)
shot("computador: em voo", DESKTOP, PC, function(s)
	s.tap("Flight")
	s.engine.run(0.5)
	fight(s)
end)
shot("console: controles", DESKTOP, { touch = false, device = "Gamepad" }, function(s) s.open("Controles") end)

fs.writeFile(
	process.args[1] or "interface.html",
	[[<meta charset="utf-8"><style>@font-face{font-family:Oswald;src:url(oswald.woff2);font-weight:500}
body{background:#333;color:#ddd;font-family:Oswald,sans-serif;font-weight:500;margin:20px}
section{position:relative;overflow:hidden;background:linear-gradient(#7fb4d8 0 45%,#8d9a7c 45%)}h2{font-size:16px}</style>]]
		.. table.concat(out)
)
