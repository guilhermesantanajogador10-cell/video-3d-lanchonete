--!strict
-- Toca os sons do jogo em um conjunto fixo de vozes reaproveitadas.
--
-- Todos moram em um arquivo só: cada som é um trecho dele (SoundPack). Enquanto o
-- pacote não tem ID (Config/Audio), entram no lugar os sons embutidos do Roblox.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Audio = require(ReplicatedStorage.Shared.Config.Audio)
local SoundPack = require(script.Parent.SoundPack)

type Definition = {
	mix: number, -- volume com o pacote
	spare: { file: string, pitch: number, volume: number }?, -- reserva; sem ela, fica mudo
	sustained: boolean?, -- acompanha a ação: para se ela for interrompida
}
type Voice = { attachment: Attachment, sound: Sound, owner: Model? }

local SoundPlayer = {}

local JUMP = "rbxasset://sounds/action_jump.mp3"
local LAND = "rbxasset://sounds/action_jump_land.mp3"
local SHORT_VOICES = 12
local SUSTAINED_VOICES = 8

local DEFINITIONS: { [string]: Definition } = {
	Swing = { mix = 0.35, spare = { file = JUMP, pitch = 1.7, volume = 0.25 } },
	HeavySwing = { mix = 0.5, spare = { file = JUMP, pitch = 1.15, volume = 0.35 } },
	Hit = { mix = 0.75, spare = { file = LAND, pitch = 1.5, volume = 0.9 } },
	HeavyHit = { mix = 1.15, spare = { file = LAND, pitch = 0.85, volume = 1.2 } },
	Block = { mix = 0.5, spare = { file = LAND, pitch = 2.3, volume = 0.5 } },
	Dash = { mix = 0.45, spare = { file = JUMP, pitch = 1.15, volume = 0.35 } },
	Burst = { mix = 0.55, spare = { file = JUMP, pitch = 0.9, volume = 0.45 } },
	Rise = { mix = 0.7, spare = { file = LAND, pitch = 0.7, volume = 0.8 } },
	Vanish = { mix = 0.55, spare = { file = JUMP, pitch = 2.2, volume = 0.5 } },
	Charge = { mix = 0.5, spare = { file = JUMP, pitch = 0.5, volume = 0.5 }, sustained = true },
	GreatCharge = { mix = 0.7, spare = { file = JUMP, pitch = 0.32, volume = 0.8 }, sustained = true },
	Beam = { mix = 0.7, spare = { file = LAND, pitch = 0.55, volume = 1.1 }, sustained = true },
	GreatBeam = { mix = 0.9, spare = { file = LAND, pitch = 0.38, volume = 1.5 }, sustained = true },
	BeamBurst = { mix = 1.2, spare = { file = LAND, pitch = 0.45, volume = 1.3 } },
	GreatBeamBurst = { mix = 1.4, spare = { file = LAND, pitch = 0.3, volume = 1.7 } },
	Dragon = { mix = 1, spare = { file = LAND, pitch = 0.42, volume = 1.4 }, sustained = true },
	Counter = { mix = 0.8, spare = { file = LAND, pitch = 1.9, volume = 1 } },
	Stance = { mix = 0.35, sustained = true },
	Awaken = { mix = 1.1, spare = { file = LAND, pitch = 0.35, volume = 1.5 } },
	Volley = { mix = 0.65, spare = { file = JUMP, pitch = 1.9, volume = 0.45 }, sustained = true },
	Shell = { mix = 0.9, spare = { file = LAND, pitch = 0.5, volume = 1.2 }, sustained = true },
	Verdict = { mix = 0.5, spare = { file = JUMP, pitch = 0.6, volume = 0.5 }, sustained = true },
	Pillar = { mix = 1.3, spare = { file = LAND, pitch = 0.34, volume = 1.6 } },
	Implode = { mix = 0.6, spare = { file = JUMP, pitch = 0.4, volume = 0.6 }, sustained = true },
	Nova = { mix = 1.3, spare = { file = LAND, pitch = 0.33, volume = 1.6 }, sustained = true },
	Sphere = { mix = 0.9, spare = { file = LAND, pitch = 0.4, volume = 1.3 }, sustained = true },
	SphereBurst = { mix = 1.4, spare = { file = LAND, pitch = 0.3, volume = 1.7 } },
	Squeeze = { mix = 0.8, spare = { file = LAND, pitch = 1.1, volume = 0.9 } },
	Crash = { mix = 1.1, spare = { file = LAND, pitch = 0.5, volume = 1.3 } },
	GreatCrash = { mix = 1.35, spare = { file = LAND, pitch = 0.34, volume = 1.7 } },
	Blast = { mix = 0.75, spare = { file = LAND, pitch = 0.6, volume = 1.1 }, sustained = true },
	BlastBurst = { mix = 1.2, spare = { file = LAND, pitch = 0.48, volume = 1.3 } },
	Roar = { mix = 1.1, spare = { file = LAND, pitch = 0.38, volume = 1.4 }, sustained = true },
	Eruption = { mix = 1, spare = { file = LAND, pitch = 0.42, volume = 1.4 }, sustained = true },
	TakeOff = { mix = 0.6, spare = { file = JUMP, pitch = 0.9, volume = 0.45 } },
	Land = { mix = 0.6, spare = { file = LAND, pitch = 1.5, volume = 0.9 } },
	Wind = { mix = 0.45 },
	Aura = { mix = 0.25 },
}

local short: { Voice }, sustained: { Voice } = {}, {}
local nextVoice: { [{ Voice }]: number } = {}

local function hasPack(): boolean
	return Audio.PackId ~= ""
end

local function tune(sound: Sound)
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = 140
	if hasPack() then
		sound.SoundId = Audio.PackId
		sound.PlaybackRegionsEnabled = true
	end
end

local function regionOf(name: string): NumberRange
	local variants = SoundPack[name]
	local region = variants[math.random(#variants)]
	return NumberRange.new(region[1], region[2])
end

-- Interrompe o som que acompanhava a ação deste lutador.
function SoundPlayer.stop(owner: Model)
	for _, voice in sustained do
		if voice.owner == owner then
			voice.owner = nil
			voice.sound:Stop()
		end
	end
end

-- Uma voz parada; se todas tocam, a de outro lutador, para o próprio jogador não perder
-- o som do golpe dele.
local function pickSustained(): number
	local start = nextVoice[sustained]
	local mine = Players.LocalPlayer.Character
	local other: number? = nil
	for step = 0, #sustained - 1 do
		local index = (start + step - 1) % #sustained + 1
		local voice = sustained[index]
		if not voice.sound.IsPlaying then
			return index
		elseif voice.owner ~= mine then
			other = other or index
		end
	end
	return other or start
end

function SoundPlayer.play(name: string, position: Vector3, owner: Model?)
	local definition = DEFINITIONS[name]
	if not definition then
		return -- marcador mudo de propósito
	end
	local pool = short
	if definition.sustained and owner then
		pool = sustained
		SoundPlayer.stop(owner) -- a carga dá lugar ao disparo
	end
	local spare = definition.spare
	if not hasPack() and not spare then
		return
	end

	local index = if pool == sustained then pickSustained() else nextVoice[pool]
	nextVoice[pool] = index % #pool + 1
	local voice = pool[index]
	local sound = voice.sound
	sound:Stop()
	voice.owner = owner
	voice.attachment.Position = position
	if hasPack() then
		sound.PlaybackRegion = regionOf(name)
		-- Som sustentado não varia: a duração dele combina com a da animação.
		sound.PlaybackSpeed = if definition.sustained then 1 else 0.96 + math.random() * 0.08
		sound.Volume = definition.mix
	elseif spare then
		sound.SoundId = spare.file
		sound.PlaybackSpeed = spare.pitch * (0.94 + math.random() * 0.12)
		sound.Volume = spare.volume
	end
	sound:Play()
end

-- Som contínuo preso a uma peça. Quem pede é quem destrói. Só existe no pacote.
function SoundPlayer.loop(name: string, parent: Instance): Sound?
	if not hasPack() then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	tune(sound)
	sound.PlaybackRegion = regionOf(name)
	sound.LoopRegion = sound.PlaybackRegion
	sound.Looped = true
	sound.Volume = DEFINITIONS[name].mix
	sound.Parent = parent
	sound:Play()
	return sound
end

function SoundPlayer.volumeOf(name: string): number
	return DEFINITIONS[name].mix
end

function SoundPlayer.start()
	-- Na origem: a posição local de cada attachment é a posição no mundo.
	local stage = Instance.new("Part")
	stage.Name = "SoundStage"
	stage.Anchored = true
	stage.CanCollide = false
	stage.CanQuery = false
	stage.CanTouch = false
	stage.Transparency = 1
	stage.Size = Vector3.one * 0.1
	stage.CFrame = CFrame.identity
	stage.Parent = Workspace.CurrentCamera

	local function fill(pool: { Voice }, size: number)
		nextVoice[pool] = 1
		for _ = 1, size do
			local attachment = Instance.new("Attachment")
			attachment.Parent = stage
			local sound = Instance.new("Sound")
			tune(sound)
			sound.Parent = attachment
			table.insert(pool, { attachment = attachment, sound = sound, owner = nil })
		end
	end
	fill(short, SHORT_VOICES)
	fill(sustained, SUSTAINED_VOICES)
	if hasPack() then
		task.spawn(function()
			ContentProvider:PreloadAsync({ short[1].sound :: Instance })
		end)
	end
end

return SoundPlayer
