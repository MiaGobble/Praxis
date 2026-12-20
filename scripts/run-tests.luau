-- Runs every spec in tests/specs with Lune:
--     lune run scripts/run-tests.luau [filter]
--
-- Each spec file loads the packages fresh, in its own DataModel, so module
-- state never leaks between files. A filter runs only specs whose name contains it.

-- Imports
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local JestGlobals = require("../tests/lune/JestGlobals")
local Environment = require("../tests/lune/Environment")
local PackageLoader = require("../tests/lune/PackageLoader")
local Polyfills = require("../tests/lune/Polyfills")

-- Constants
const PACKAGES_DIRECTORY = `{process.cwd}/src/Packages`
const SPECS_DIRECTORY = `{process.cwd}/tests/specs`
const FILTER = process.args[1]

local function CreateSpecGlobals(environment : Environment.Environment) : {[string] : any}
	local SpecGlobals = table.clone(environment.Globals)

	SpecGlobals.describe = JestGlobals.describe
	SpecGlobals.xit = JestGlobals.xit
	SpecGlobals.expect = JestGlobals.expect
	SpecGlobals.DestroyInstance = Polyfills.DestroyInstance
	SpecGlobals.SignalFor = Polyfills.SignalFor

	SpecGlobals.it = function(name : string, callback : () -> ())
		JestGlobals.it(name, function()
			environment:TakeWarns()
			callback()
		end)
	end

	SpecGlobals.Advance = function(seconds : number)
		environment:Advance(seconds)
	end

	SpecGlobals.TakeWarns = function() : {string}
		return environment:TakeWarns()
	end

	local Loader = PackageLoader.new(PACKAGES_DIRECTORY, environment.Globals)

	SpecGlobals.require = function(target : any) : any
		return Loader:Require(target)
	end

	return SpecGlobals
end

for _, entry in fs.readDir(SPECS_DIRECTORY) do
	local Name = entry:match("^(.+)%.spec%.luau$")

	if not Name or (FILTER and not Name:find(FILTER, 1, true)) then
		continue
	end

	local SpecPath = `{SPECS_DIRECTORY}/{entry}`
	local SpecGlobals = CreateSpecGlobals(Environment.new("Server"))

	JestGlobals.describe(Name, luau.load(fs.readFile(SpecPath), {
		debugName = `tests/specs/{entry}`,
		environment = SpecGlobals,
	}))
end

JestGlobals.run()
