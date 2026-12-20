-- Runs every spec in tests/specs with Lune:
--     lune run scripts/run-tests.luau [filter]
--
-- Each spec file loads the packages fresh, in its own server DataModel, so
-- module state never leaks between files. A filter runs only specs whose name
-- contains it.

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

local function CreateRequire(environment : Environment.Environment) : (any) -> any
	local Loader = PackageLoader.new(PACKAGES_DIRECTORY, environment.Globals)

	return function(target : any) : any
		return Loader:Require(target)
	end
end

--[=[
	Starts a client realm for `player`, with its own DataModel and packages.
	Remotes treat `player` as the client from then on.
]=]

local function CreateClient(player : Player) : {[string] : any}
	local ClientEnvironment = Environment.new("Client")
	local Players = ClientEnvironment.Game:GetService("Players") :: any

	Players.LocalPlayer = player
	Polyfills.ClientPlayer = player

	local Client = {
		game = ClientEnvironment.Game,
		require = CreateRequire(ClientEnvironment),
	}

	Client.TakeWarns = function() : {string}
		return ClientEnvironment:TakeWarns()
	end

	return Client
end

local function CreateSpecGlobals(environment : Environment.Environment) : {[string] : any}
	local SpecGlobals = table.clone(environment.Globals)

	SpecGlobals.describe = JestGlobals.describe
	SpecGlobals.xit = JestGlobals.xit
	SpecGlobals.expect = JestGlobals.expect
	SpecGlobals.require = CreateRequire(environment)
	SpecGlobals.DestroyInstance = Polyfills.DestroyInstance
	SpecGlobals.SignalFor = Polyfills.SignalFor
	SpecGlobals.StateOf = Polyfills.StateOf
	SpecGlobals.AddTag = Polyfills.AddTag
	SpecGlobals.RemoveTag = Polyfills.RemoveTag
	SpecGlobals.CreateClient = CreateClient

	SpecGlobals.it = function(name : string, callback : () -> ())
		JestGlobals.it(name, function()
			Polyfills.ClientPlayer = nil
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

	SpecGlobals.Step = function(deltaTime : number?)
		environment:Step(deltaTime)
	end

	SpecGlobals.AddPlayer = function(userId : number) : Player
		return environment:AddPlayer(userId)
	end

	SpecGlobals.RemovePlayer = function(player : Player)
		environment:RemovePlayer(player)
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
