--!strict
-- Única porta de acesso aos RemoteEvents. O servidor cria; o cliente espera.
--
--   Intent  cliente -> servidor   (tipo, argumento)
--   Combat  servidor -> próximos  eventos de combate para animação e efeitos
--   Sync    servidor -> dono      correção completa do estado previsto
--   Settings  os dois sentidos    preferências: guardar, e devolver ao entrar
--   Dev     cliente -> servidor   comandos de teste (só aceitos no Studio)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type RemoteName = "Intent" | "Combat" | "Sync" | "Settings" | "Dev"

local NAMES: { RemoteName } = { "Intent", "Combat", "Sync", "Settings", "Dev" }
local FOLDER = "Remotes"

local Net = {}

-- Códigos do canal Combat.
Net.Code = table.freeze({ Action = 1, Interrupt = 2, Dash = 3, Hit = 4, Ultimate = 5, Blink = 6, Counter = 7 })

function Net.createAll()
	assert(RunService:IsServer(), "só o servidor cria remotes")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Net.get(name: RemoteName): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(FOLDER)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Net
