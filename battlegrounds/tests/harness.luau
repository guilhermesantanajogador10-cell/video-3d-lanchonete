--!nocheck
-- Carrega os ModuleScripts do projeto fora do Roblox (Lune), imitando a árvore
-- `script.Parent.X`. Os tipos Vector3/CFrame vêm da implementação do Lune.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local harness = {}

local function buildTree(path, name, parent)
	local node = setmetatable({ Name = name, Parent = parent, __path = path }, {
		__index = function(_, key)
			error(`{path}: não existe filho "{key}"`)
		end,
	})
	if fs.isDir(path) then
		for _, entry in fs.readDir(path) do
			local child = entry:gsub("%.luau$", "")
			rawset(node, child, buildTree(`{path}/{entry}`, child, node))
		end
	end
	return node
end

function harness.load(root)
	local cache = {}
	local globals = {
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		UDim2 = roblox.UDim2,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		Instance = roblox.Instance,
		typeof = typeof,
	}
	local function requireNode(node)
		local path = node.__path
		if cache[path] == nil then
			local environment = table.clone(globals)
			environment.script = node
			environment.require = requireNode
			local chunk = luau.load(fs.readFile(path), {
				debugName = path,
				environment = environment,
				injectGlobals = true,
			})
			cache[path] = { chunk() }
		end
		return cache[path][1]
	end
	local function loadSpec(path)
		return luau.load(fs.readFile(path), {
			debugName = path,
			environment = table.clone(globals),
			injectGlobals = true,
		})()
	end
	return buildTree(root, "root", nil), requireNode, loadSpec
end

local results = { passed = 0, failures = {} }
harness.results = results

function harness.test(name, body)
	local ok, message = pcall(body)
	if ok then
		results.passed += 1
		print(`  ok    {name}`)
	else
		table.insert(results.failures, name)
		print(`  FALHA {name}\n        {message}`)
	end
end

function harness.equal(actual, expected, label)
	if actual ~= expected then
		error(`{label or "valor"}: esperado {expected}, veio {actual}`, 2)
	end
end

function harness.near(actual, expected, tolerance, label)
	if math.abs(actual - expected) > tolerance then
		error(`{label or "valor"}: esperado ~{expected}, veio {actual}`, 2)
	end
end

function harness.truthy(value, label)
	if not value then
		error(label or "esperava verdadeiro", 2)
	end
end

return harness
