--[=[
	Keyboard input capturer.

	@class Keyboard
]=]

local Keyboard = {}
Keyboard.__index = Keyboard

-- Services
const UserInputService = game:GetService("UserInputService")

-- Imports
local Signal = require("@pkg/Signal")
local Bucket = require("@pkg/Bucket")

-- Types extended
type Keyboard = typeof(setmetatable({} :: {
	_Bucket : Bucket.Bucket,
	KeyDown : Signal.Signal<Enum.KeyCode, boolean>,
	KeyUp : Signal.Signal<Enum.KeyCode, boolean>,
}, Keyboard))

function Keyboard.new() : Keyboard
	local self = setmetatable({}, Keyboard) :: Keyboard

	self._Bucket = Bucket.new()

	self.KeyDown = Signal.new()
	self.KeyUp = Signal.new()

	self._Bucket:Add(self.KeyDown)
	self._Bucket:Add(self.KeyUp)

	self._Bucket:Add(UserInputService.InputBegan:Connect(function(inputObject, processed)
		if inputObject.UserInputType == Enum.UserInputType.Keyboard then
			self.KeyDown:Fire(inputObject.KeyCode, processed)
		end
	end))

	self._Bucket:Add(UserInputService.InputEnded:Connect(function(inputObject, processed)
		if inputObject.UserInputType == Enum.UserInputType.Keyboard then
			self.KeyUp:Fire(inputObject.KeyCode, processed)
		end
	end))

	return self
end

function Keyboard.IsKeyDown(self : Keyboard, keyCode : Enum.KeyCode) : boolean
	if not self then
		error("Expected Keyboard self")
	end

	return UserInputService:IsKeyDown(keyCode)
end

function Keyboard.AreKeysDown(self : Keyboard, keyCodeOne : Enum.KeyCode, keyCodeTwo : Enum.KeyCode) : boolean
	return self:IsKeyDown(keyCodeOne) and self:IsKeyDown(keyCodeTwo)
end

function Keyboard.AreEitherKeysDown(self : Keyboard, keyCodeOne : Enum.KeyCode, keyCodeTwo : Enum.KeyCode) : boolean
	return self:IsKeyDown(keyCodeOne) or self:IsKeyDown(keyCodeTwo)
end

function Keyboard.Destroy(self : Keyboard)
	self._Bucket:Destroy()
end

return Keyboard
