-- The Roblox globals one spec file runs with: its own DataModel, a virtual
-- clock specs move with Advance, and captured warnings.

local Environment = {}
Environment.__index = Environment

-- Types
export type Environment = typeof(setmetatable({} :: {
	Globals : {[string] : any},
	Now : number,
	Warns : {string},
}, Environment))

-- Constants
const START_TIME = 1000 -- A running Roblox server's clock is rarely near 0
const DATATYPES = {
	"Axes", "BrickColor", "CFrame", "Color3", "ColorSequence", "ColorSequenceKeypoint", "Faces", "Font",
	"NumberRange", "NumberSequence", "NumberSequenceKeypoint", "PhysicalProperties", "Ray", "Rect",
	"Region3", "Region3int16", "UDim", "UDim2", "Vector2", "Vector2int16", "Vector3", "Vector3int16",
}

-- Imports
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local Polyfills = require("./Polyfills")
local RobloxDateTime = require("./RobloxDateTime")

local function Concat(... : any) : string
	local Parts = table.pack(...)

	for index = 1, Parts.n do
		Parts[index] = tostring(Parts[index])
	end

	return table.concat(Parts, " ", 1, Parts.n)
end

function Environment.new(realm : "Server" | "Client") : Environment
	local self = setmetatable({}, Environment)

	local Game = roblox.Instance.new("DataModel")
	Polyfills.SetRealm(Game:GetService("RunService"), realm)

	self.Now = START_TIME
	self.Warns = {}

	self.Globals = {
		game = Game,
		workspace = Game:GetService("Workspace"),
		Instance = roblox.Instance,
		Enum = roblox.Enum,
		DateTime = RobloxDateTime,
		task = task,
		os = setmetatable({}, {__index = os}),
	}

	for _, name in DATATYPES do
		self.Globals[name] = roblox[name]
	end

	self.Globals.os.clock = function() : number
		return self.Now
	end

	self.Globals.time = self.Globals.os.clock
	self.Globals.tick = self.Globals.os.clock

	self.Globals.warn = function(... : any)
		table.insert(self.Warns, Concat(...))
	end

	return self
end

function Environment.Advance(self : Environment, seconds : number)
	self.Now += seconds
end

function Environment.TakeWarns(self : Environment) : {string}
	local Warns = self.Warns
	self.Warns = {}

	return Warns
end

return Environment
