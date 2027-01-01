--!nocheck
-- Gera poses.html: folha de contato com as poses de cada clipe, montadas com a
-- mesma cadeia de juntas do Roblox. Serve para revisar animação fora do Studio.
-- Uso, na pasta do projeto:  lune run tools/pose-sheet [saida.html]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local harness = require("../tests/harness")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local shared, load = harness.load("src/shared")
local PoseMath = load(shared.Animation.PoseMath)
local Clips = load(shared.Animation.Clips)
local Joints = load(shared.Rig.Joints)

local COLORS = {
	["Torso"] = { 66, 76, 98 }, ["Head"] = { 214, 180, 154 },
	["Right Arm"] = { 236, 140, 96 }, ["Left Arm"] = { 214, 180, 154 },
	["Right Leg"] = { 120, 170, 226 }, ["Left Leg"] = { 176, 186, 198 },
}
local FACES = {
	{ Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1) },
	{ Vector3.new(0, 1, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0) },
	{ Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(0, 1, 0) },
}

-- Câmera em três quartos: o personagem olha para a esquerda e para a frente.
local camera = CFrame.Angles(0, math.rad(118), 0) * CFrame.Angles(math.rad(-14), 0, 0)
local inverse = camera:Inverse()
local light = Vector3.new(0.35, 0.8, 0.45).Unit

local function drawPose(pose)
	local parts = { HumanoidRootPart = CFrame.new(0, 3, 0) }
	local root = PoseMath.root(pose)
	local inverseRoot = root.Rotation:Inverse()
	for index, spec in Joints.list do
		local desired = if index == 1 then root else PoseMath.limb(pose, inverseRoot, index)
		parts[spec.part1] = parts[spec.part0] * spec.c0 * Joints.toTransform(spec, desired) * spec.c1:Inverse()
	end
	local polygons = {}
	for name, frame in parts do
		local color = COLORS[name]
		if color then
			local half = Joints.partSizes[name] / 2
			for _, axes in FACES do
				for _, sign in { 1, -1 } do
					local normal = (frame.Rotation * axes[1]) * sign
					local view = inverse * normal
					if view.Z > 0 then
						local corners, depth = {}, 0
						for _, uv in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
							local point = axes[1] * sign + axes[2] * uv[1] + axes[3] * uv[2]
							local p = inverse * (frame * (point * half))
							depth += p.Z / 4
							table.insert(corners, string.format("%.1f,%.1f", 80 + p.X * 21, 128 - p.Y * 21))
						end
						local shade = 0.55 + 0.45 * math.max(0, normal:Dot(light))
						table.insert(polygons, {
							depth = depth,
							svg = string.format(
								'<polygon points="%s" fill="rgb(%d,%d,%d)" stroke="#0b0d12" stroke-width=".8"/>',
								table.concat(corners, " "), color[1] * shade, color[2] * shade, color[3] * shade
							),
						})
					end
				end
			end
		end
	end
	table.sort(polygons, function(a, b) return a.depth < b.depth end)
	local out = {}
	for _, polygon in polygons do
		table.insert(out, polygon.svg)
	end
	return table.concat(out)
end

local rows = {}
local function row(name, frames)
	local cells = {}
	for _, frame in frames do
		table.insert(cells, `<figure><svg viewBox="0 0 160 150">{drawPose(frame.pose)}</svg><figcaption>{frame.label}</figcaption></figure>`)
	end
	table.insert(rows, `<section><h2>{name}</h2>{table.concat(cells)}</section>`)
end

for _, name in {
	"UltimateIdle", "AirHitLeft", "AirHitRight", "Hover", "Cruise", "TakeOff", "Land", "M1Air_1", "M1Air_2", "M1Air_3", "AirBlock",
	"ImpactRush", "RisingStrike", "PhantomStep", "BlueBurst", "DragonImpact", "DivineCounter",
	"DivineCounterStrike", "LimitlessRush", "SupremeWave", "Awaken",
	"RoyalAssault", "BulletStorm", "CrushingDrop", "PurpleCannon", "FinalJudgment", "RoyalExplosion",
	"DestructionSphere", "UltimateFlash", "ProudPrinceAwaken", "ProudPrinceUltimateIdle",
	"SavageGrip", "WildRush", "GroundBreaker", "EmeraldBurst", "PrimalRampage", "GiantCrusher",
	"OmegaRoar", "EmeraldCatastrophe", "UntamedFuryAwaken", "UntamedFuryUltimateIdle",
	"M1_1", "M1_2", "M1_3", "M1_4", "Uppercut", "Downslam", "DashFront", "DashBack", "DashLeft", "DashRight",
	"Block", "BlockImpact", "HitLeft", "HitRight", "Launched", "GetUp", "Jump", "Fall", "Idle",
} do
	local clip = Clips.clips[name]
	local frames = {}
	for index = 0, 7 do
		local pose = PoseMath.newPose()
		local time = clip.length * index / 7
		PoseMath.sample(clip, if clip.loop then math.min(time, clip.length - 0.001) else time, pose)
		table.insert(frames, { pose = pose, label = string.format("%.2fs", time) })
	end
	-- Quadros-chave exatos valem mais que amostras regulares nos golpes.
	if not clip.loop then
		frames = {}
		for index, key in clip.keys do
			if #clip.keys > 8 and #frames >= 11 then
				break
			end
			table.insert(frames, { pose = key.pose, label = string.format("%.2fs", key.time) })
			local after = clip.keys[index + 1]
			if after and #clip.keys <= 6 then
				local pose = PoseMath.newPose()
				local time = key.time + (after.time - key.time) * 0.35
				PoseMath.sample(clip, time, pose)
				table.insert(frames, { pose = pose, label = string.format("%.2fs", time) })
			end
		end
	end
	row(name, frames)
end
for _, run in { 0, 1 } do
	local frames = {}
	for index = 0, 7 do
		local pose = PoseMath.newPose()
		Clips.stride(index / 8 * 2 * math.pi, run, pose)
		table.insert(frames, { pose = pose, label = `{index}/8` })
	end
	row(if run == 0 then "Caminhada" else "Corrida", frames)
end

fs.writeFile(process.args[1] or "poses.html", [[<!doctype html><meta charset="utf-8"><title>Poses</title><style>
body{margin:16px;background:#151922;color:#dfe5ef;font:13px system-ui}
section{display:flex;align-items:center;border-top:1px solid #2a3040}
h2{width:100px;font-size:14px;margin:0}figure{margin:0;width:140px}svg{width:140px;display:block}
figcaption{text-align:center;color:#8d97aa;margin:-4px 0 6px}</style>]] .. table.concat(rows))
