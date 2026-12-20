--[=[
	The Input package provides access to various user input classes. Based on the Input library from sleitnick.

	@class Input
]=]

local Input = {}

-- Imports
local PreferredInput = require("@self/PreferredInput")
local Mouse = require("@self/Mouse")
local Keyboard = require("@self/Keyboard")
local Touch = require("@self/Touch")
local Gamepad = require("@self/Gamepad")

Input.PreferredInput = PreferredInput
Input.Mouse = Mouse
Input.Keyboard = Keyboard
Input.Touch = Touch
Input.Gamepad = Gamepad

return Input
