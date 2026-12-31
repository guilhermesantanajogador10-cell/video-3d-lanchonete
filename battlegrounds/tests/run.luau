--!nocheck
-- Uso, na pasta do projeto:  lune run tests/run
local fs = require("@lune/fs")
local process = require("@lune/process")
local harness = require("./harness")
local Engine = require("./engine")

local shared, load, loadSpec = harness.load("src/shared")

local specs = {}
for _, name in fs.readDir("tests") do
	if name:match("%.spec%.luau$") then
		table.insert(specs, name)
	end
end
table.sort(specs)
for _, name in specs do
	loadSpec(`tests/{name}`)(shared, load, harness, Engine, function()
		return load({ __path = "src/serverStorage/ServerConfig.luau" })
	end)
end

local failed = #harness.results.failures
print(`\n{harness.results.passed} passaram, {failed} falharam`)
process.exit(if failed == 0 then 0 else 1)
