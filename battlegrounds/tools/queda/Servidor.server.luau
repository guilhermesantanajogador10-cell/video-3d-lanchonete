--!strict
-- Diagnóstico temporário: no Rustudio o personagem do jogador atravessa o chão.
-- Cada rodada muda uma coisa só e mede por quanto tempo ele fica em pé.
-- Não faz parte do jogo: só entra em queda.project.json.

local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local WINDOW = 7 -- segundos em pé para contar como "ficou"
local ROUNDS = 2
local FELL = -3 -- o chão fica em 0

local tests = {
	{ id = "normal", title = "Jogo normal" },
	{ id = "semAnimacao", title = "Sem animação" },
	{ id = "semGrupo", title = "Sem grupo de colisão" },
	{ id = "grupoAntes", title = "Grupo antes de nascer" },
	{ id = "chaoLocal", title = "Chão copiado no celular" },
	{ id = "servidor", title = "Servidor move o corpo" },
}

local results: { { string } } = {}
for index in tests do
	results[index] = {}
end

local function report(status: string)
	local lines = { status, "" }
	for index, test in tests do
		local outcome = if #results[index] > 0 then table.concat(results[index], "  |  ") else "..."
		table.insert(lines, `{index}. {test.title}: {outcome}`)
	end
	local text = table.concat(lines, "\n")
	Workspace:SetAttribute("Diagnostico", text)
	print(text)
end

local function setGroup(model: Instance, group: string)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CollisionGroup = group
		end
	end
end

-- Quantos segundos o corpo ficou em pé, até WINDOW.
local function measure(player: Player, id: string): string
	player:SetAttribute("Diagnostico", id)
	local starter = StarterPlayer:FindFirstChild("StarterCharacter")
	if starter then
		setGroup(starter, if id == "grupoAntes" then "Fighters" else "Default")
	end
	player:LoadCharacterAsync()
	local character = player.Character
	local root = character and character:WaitForChild("HumanoidRootPart", 5)
	if not character or not root then
		return "não nasceu"
	end
	local body = root :: BasePart
	task.wait(0.05) -- o jogo registra o lutador primeiro
	if id == "semGrupo" then
		setGroup(character, "Default")
	elseif id == "servidor" then
		body:SetNetworkOwner(nil)
	end
	local start = os.clock()
	while os.clock() - start < WINDOW do
		if not body:IsDescendantOf(Workspace) or body.Position.Y < FELL then
			return string.format("CAIU em %.1fs", os.clock() - start)
		end
		task.wait(0.05)
	end
	return "FICOU EM PÉ"
end

local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
report("Preparando...")
task.wait(5)
for round = 1, ROUNDS do
	for index, test in tests do
		report(`Rodada {round} de {ROUNDS}: testando "{test.title}"`)
		local ok, outcome = pcall(measure, player, test.id)
		table.insert(results[index], if ok then outcome :: string else `erro: {outcome}`)
	end
end
report("TERMINOU. Tire um print desta tela.")
