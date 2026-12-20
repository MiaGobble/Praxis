-- The Roblox globals one realm of a spec runs with: its own DataModel, a
-- virtual clock specs move with Advance, and captured warnings.

local Environment = {}
Environment.__index = Environment

-- Types
export type Environment = typeof(setmetatable({} :: {
	Globals : {[string] : any},
	Game : Instance,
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
local FakeTween = require("./FakeTween")
local RobloxDateTime = require("./RobloxDateTime")

require("./ServicePolyfills")

local function Concat(... : any) : string
	local Parts = table.pack(...)

	for index = 1, Parts.n do
		Parts[index] = tostring(Parts[index])
	end

	return table.concat(Parts, " ", 1, Parts.n)
end

-- Properties Lune knows but cannot read until they are set
local function SetServiceDefaults(game : Instance)
	local UserInputService = game:GetService("UserInputService") :: any
	UserInputService.TouchEnabled = false
	UserInputService.PreferredInput = roblox.Enum.PreferredInput.KeyboardAndMouse
end

function Environment.new(realm : "Server" | "Client") : Environment
	local self = setmetatable({}, Environment)

	self.Game = roblox.Instance.new("DataModel")
	self.Now = START_TIME
	self.Warns = {}

	Polyfills.SetRealm(self.Game:GetService("RunService"), realm)
	SetServiceDefaults(self.Game)

	self.Globals = {
		game = self.Game,
		workspace = self.Game:GetService("Workspace"),
		Instance = roblox.Instance,
		Enum = roblox.Enum,
		DateTime = RobloxDateTime,
		TweenInfo = FakeTween.TweenInfo,
		typeof = Polyfills.TypeOf,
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

--[=[
	Fires RunService.Heartbeat once.
]=]

function Environment.Step(self : Environment, deltaTime : number?)
	Polyfills.SignalFor(self.Game:GetService("RunService"), "Heartbeat"):Fire(deltaTime or 1 / 60)
end

--[=[
	Joins a player to the game, firing PlayerAdded.
]=]

function Environment.AddPlayer(self : Environment, userId : number) : Player
	local Players = self.Game:GetService("Players")
	local Player = roblox.Instance.new("Player") :: any

	Player.Name = `Player{userId}`
	Player.UserId = userId
	Player.Parent = Players

	Polyfills.SignalFor(Players, "PlayerAdded"):Fire(Player)

	return Player
end

--[=[
	Removes a player from the game, firing PlayerRemoving and AncestryChanged.
]=]

function Environment.RemovePlayer(self : Environment, player : Player)
	Polyfills.SignalFor(self.Game:GetService("Players"), "PlayerRemoving"):Fire(player)

	player.Parent = nil
	Polyfills.SignalFor(player, "AncestryChanged"):Fire(player, nil)
end

return Environment
