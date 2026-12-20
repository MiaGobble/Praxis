--[=[
	Gamepad input capturer.

	@class Gamepad
]=]

local Gamepad = {}
Gamepad.__index = Gamepad

-- Types
type GamepadState = {[Enum.KeyCode] : InputObject}

-- Services
const GuiService = game:GetService("GuiService")
const HapticService = game:GetService("HapticService")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

-- Imports
local Signal = require("@pkg/Signal")
local Bucket = require("@pkg/Bucket")

-- Types extended
type Gamepad = typeof(setmetatable({} :: {
	_Bucket : Bucket.Bucket,
	_GamepadBucket : Bucket.Bucket,
	_GamepadInput : Enum.UserInputType?,
	_SetMotorIds : {[Enum.VibrationMotor] : number},
	ButtonDown : Signal.Signal<Enum.KeyCode, boolean>,
	ButtonUp : Signal.Signal<Enum.KeyCode, boolean>,
	Connected : Signal.Signal<>,
	Disconnected : Signal.Signal<>,
	GamepadChanged : Signal.Signal<Enum.UserInputType?>,
	DefaultDeadzone : number,
	SupportsVibration : boolean,
	State : GamepadState,
}, Gamepad))

local function ApplyDeadzone(value : number, threshold : number) : number
	if math.abs(value) < threshold then
		return 0
	end

	return ((math.abs(value) - threshold) / (1 - threshold)) * math.sign(value)
end

local function GetActiveGamepad() : Enum.UserInputType?
	local ActiveGamepad = nil
	local NavigationGamepads = UserInputService:GetNavigationGamepads()

	if #NavigationGamepads > 1 then
		for _, navigationGamepad in NavigationGamepads do
			if ActiveGamepad == nil or navigationGamepad.Value < ActiveGamepad.Value then
				ActiveGamepad = navigationGamepad
			end
		end
	else
		local ConnectedGamepads = UserInputService:GetConnectedGamepads()

		for _, connectedGamepad in ConnectedGamepads do
			if ActiveGamepad == nil or connectedGamepad.Value < ActiveGamepad.Value then
				ActiveGamepad = connectedGamepad
			end
		end
	end

	if ActiveGamepad and not UserInputService:GetGamepadConnected(ActiveGamepad) then
		ActiveGamepad = nil
	end

	return ActiveGamepad
end

local function HeartbeatDelay(duration : number, callback : () -> ()) : RBXScriptConnection
	local Started = time()
	local Connection : RBXScriptConnection

	Connection = RunService.Heartbeat:Connect(function()
		local Elapsed = time() - Started

		if Elapsed >= duration then
			Connection:Disconnect()
			callback()
		end
	end)

	return Connection
end

local function CheckToSetupActive(self : Gamepad)
	local ActiveGamepad = GetActiveGamepad()

	if ActiveGamepad ~= self._GamepadInput then
		self:_SetupActiveGamepad(ActiveGamepad)
	end
end

function Gamepad.new(gamepadInput : Enum.UserInputType?) : Gamepad
	local self = setmetatable({}, Gamepad) :: Gamepad

	self._Bucket = Bucket.new()
	self._GamepadBucket = Bucket.new()

	self._Bucket:Add(self._GamepadBucket)

	self.ButtonDown = Signal.new()
	self.ButtonUp = Signal.new()
	self.Connected = Signal.new()
	self.Disconnected = Signal.new()
	self.GamepadChanged = Signal.new()

	self._Bucket:Add(self.ButtonDown)
	self._Bucket:Add(self.ButtonUp)
	self._Bucket:Add(self.Connected)
	self._Bucket:Add(self.Disconnected)
	self._Bucket:Add(self.GamepadChanged)

	self.DefaultDeadzone = 0.05
	self.SupportsVibration = false
	self.State = {}

	self:_SetupMotors()
	self:_SetupGamepad(gamepadInput)

	return self
end

function Gamepad._SetupActiveGamepad(self : Gamepad, gamepadInput : Enum.UserInputType?) : ()
	local LastGamepad = self._GamepadInput

	if gamepadInput == LastGamepad then
		return
	end

	self._GamepadBucket:Destroy()
	self._GamepadBucket = Bucket.new()
	self._Bucket:Add(self._GamepadBucket)

	table.clear(self.State)

	self._GamepadInput = gamepadInput
	self.SupportsVibration = if gamepadInput then HapticService:IsVibrationSupported(gamepadInput) else false

	if not gamepadInput then
		if LastGamepad ~= nil then
			self.Disconnected:Fire()
		end

		self.GamepadChanged:Fire(nil)
		return
	end

	for _, inputObject : InputObject in UserInputService:GetGamepadState(gamepadInput) do
		self.State[inputObject.KeyCode] = inputObject
	end

	self._GamepadBucket:Add(function()
		self:StopMotors()
	end)

	self._GamepadBucket:Add(UserInputService.InputBegan:Connect(function(inputObject, processed)
		if inputObject.UserInputType == gamepadInput then
			self.State[inputObject.KeyCode] = inputObject
			self.ButtonDown:Fire(inputObject.KeyCode, processed)
		end
	end))

	self._GamepadBucket:Add(UserInputService.InputEnded:Connect(function(inputObject, processed)
		if inputObject.UserInputType == gamepadInput then
			self.State[inputObject.KeyCode] = inputObject
			self.ButtonUp:Fire(inputObject.KeyCode, processed)
		end
	end))

	self._GamepadBucket:Add(UserInputService.InputChanged:Connect(function(inputObject)
		if inputObject.UserInputType == gamepadInput then
			self.State[inputObject.KeyCode] = inputObject
		end
	end))

	if LastGamepad == nil then
		self.Connected:Fire()
	end

	self.GamepadChanged:Fire(gamepadInput)
end

function Gamepad._SetupGamepad(self : Gamepad, forcedGamepad : Enum.UserInputType?)
	if forcedGamepad then
		self._Bucket:Add(UserInputService.GamepadConnected:Connect(function(gamepadInput)
			if gamepadInput == forcedGamepad then
				self:_SetupActiveGamepad(forcedGamepad)
			end
		end))

		self._Bucket:Add(UserInputService.GamepadDisconnected:Connect(function(gamepadInput)
			if gamepadInput == forcedGamepad then
				self:_SetupActiveGamepad(nil)
			end
		end))

		if UserInputService:GetGamepadConnected(forcedGamepad) then
			self:_SetupActiveGamepad(forcedGamepad)
		else
			self:_SetupActiveGamepad(nil)
		end
	else
		self._Bucket:Add(UserInputService.GamepadConnected:Connect(function()
			CheckToSetupActive(self)
		end))

		self._Bucket:Add(UserInputService.GamepadDisconnected:Connect(function()
			CheckToSetupActive(self)
		end))

		self:_SetupActiveGamepad(GetActiveGamepad())
	end
end

function Gamepad._SetupMotors(self : Gamepad)
	self._SetMotorIds = {}

	for _, motor in Enum.VibrationMotor:GetEnumItems() do
		self._SetMotorIds[motor] = 0
	end
end

function Gamepad.GetThumbstick(self : Gamepad, thumbstick : Enum.KeyCode, deadzoneThreshold : number?) : Vector2
	local InputObject = self.State[thumbstick]

	if not InputObject then
		return Vector2.zero
	end

	local Position = InputObject.Position
	local Deadzone = deadzoneThreshold or self.DefaultDeadzone

	return Vector2.new(
		ApplyDeadzone(Position.X, Deadzone),
		ApplyDeadzone(Position.Y, Deadzone)
	)
end

function Gamepad.GetTrigger(self : Gamepad, trigger : Enum.KeyCode, deadzoneThreshold : number?) : number
	local InputObject = self.State[trigger]

	if not InputObject then
		return 0
	end

	return ApplyDeadzone(InputObject.Position.Z, deadzoneThreshold or self.DefaultDeadzone)
end

function Gamepad.IsButtonDown(self : Gamepad, gamepadButton : Enum.KeyCode) : boolean
	if not self._GamepadInput then
		return false
	end

	return UserInputService:IsGamepadButtonDown(self._GamepadInput, gamepadButton)
end

function Gamepad.IsMotorSupported(self : Gamepad, motor : Enum.VibrationMotor) : boolean
	if not self._GamepadInput then
		return false
	end

	return HapticService:IsMotorSupported(self._GamepadInput, motor)
end

function Gamepad.SetMotor(self : Gamepad, motor : Enum.VibrationMotor, intensity : number) : number
	self._SetMotorIds[motor] += 1

	local Id = self._SetMotorIds[motor]

	if self._GamepadInput and self:IsMotorSupported(motor) then
		HapticService:SetMotor(self._GamepadInput, motor, intensity)
	end

	return Id
end

function Gamepad.PulseMotor(self : Gamepad, motor : Enum.VibrationMotor, intensity : number, duration : number)
	local Id = self:SetMotor(motor, intensity)

	local HeartbeatConnection = HeartbeatDelay(duration, function()
		if self._SetMotorIds[motor] ~= Id then
			return
		end

		self:StopMotor(motor)
	end)

	self._GamepadBucket:Add(HeartbeatConnection)
end

function Gamepad.StopMotor(self : Gamepad, motor : Enum.VibrationMotor)
	self:SetMotor(motor, 0)
end

function Gamepad.StopMotors(self : Gamepad)
	for _, motor in Enum.VibrationMotor:GetEnumItems() do
		if self:IsMotorSupported(motor) then
			self:StopMotor(motor)
		end
	end
end

function Gamepad.IsConnected(self : Gamepad) : boolean
	if not self._GamepadInput then
		return false
	end

	return UserInputService:GetGamepadConnected(self._GamepadInput)
end

function Gamepad.GetUserInputType(self : Gamepad) : Enum.UserInputType?
	return self._GamepadInput
end

function Gamepad.SetAutoSelectGui(self : Gamepad, enabled : boolean)
	if not self then
		error("Expected Gamepad self")
	end

	GuiService.AutoSelectGuiEnabled = enabled
end

function Gamepad.IsAutoSelectGuiEnabled(self : Gamepad) : boolean
	if not self then
		error("Expected Gamepad self")
	end

	return GuiService.AutoSelectGuiEnabled
end

function Gamepad.Destroy(self : Gamepad)
	self._Bucket:Destroy()
end

return Gamepad
