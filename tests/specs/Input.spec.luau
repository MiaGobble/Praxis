local Input = require("@pkg/Input")

const UserInputService = game:GetService("UserInputService")
const HapticService = game:GetService("HapticService")
const GuiService = game:GetService("GuiService")

local function InputObject(inputType : Enum.UserInputType, keyCode : Enum.KeyCode?, position : Vector3?) : any
	return {
		UserInputType = inputType,
		KeyCode = keyCode,
		Position = position or Vector3.zero,
	}
end

local function Collect(signal : any) : {any}
	local Fired = {}

	signal:Connect(function(...)
		table.insert(Fired, {...})
	end)

	return Fired
end

local function ConnectGamepad(gamepad : Enum.UserInputType)
	table.insert(StateOf(UserInputService).ConnectedGamepads, gamepad)
	UserInputService.GamepadConnected:Fire(gamepad)
end

local function DisconnectGamepad(gamepad : Enum.UserInputType)
	local ConnectedGamepads = StateOf(UserInputService).ConnectedGamepads
	table.remove(ConnectedGamepads, table.find(ConnectedGamepads, gamepad))
	UserInputService.GamepadDisconnected:Fire(gamepad)
end

describe("Keyboard", function()
	it("fires KeyDown and KeyUp for keyboard input only", function()
		local Keyboard = Input.Keyboard.new()
		local Downs, Ups = Collect(Keyboard.KeyDown), Collect(Keyboard.KeyUp)

		UserInputService.InputBegan:Fire(InputObject(Enum.UserInputType.Keyboard, Enum.KeyCode.E), true)
		UserInputService.InputBegan:Fire(InputObject(Enum.UserInputType.MouseButton1), false)
		UserInputService.InputEnded:Fire(InputObject(Enum.UserInputType.Keyboard, Enum.KeyCode.E), false)

		expect(Downs).toEqual({{Enum.KeyCode.E, true}})
		expect(Ups).toEqual({{Enum.KeyCode.E, false}})

		Keyboard:Destroy()
	end)

	it("checks held keys", function()
		local Keyboard = Input.Keyboard.new()
		StateOf(UserInputService).KeysDown = {[Enum.KeyCode.W] = true}

		expect(Keyboard:IsKeyDown(Enum.KeyCode.W)).toBe(true)
		expect(Keyboard:AreKeysDown(Enum.KeyCode.W, Enum.KeyCode.A)).toBe(false)
		expect(Keyboard:AreEitherKeysDown(Enum.KeyCode.W, Enum.KeyCode.A)).toBe(true)

		Keyboard:Destroy()
	end)

	it("stops firing once destroyed", function()
		local Keyboard = Input.Keyboard.new()
		local Downs = Collect(Keyboard.KeyDown)

		Keyboard:Destroy()
		UserInputService.InputBegan:Fire(InputObject(Enum.UserInputType.Keyboard, Enum.KeyCode.E), false)

		expect(#Downs).toBe(0)
	end)
end)

describe("Mouse", function()
	it("fires button, move and scroll signals", function()
		local Mouse = Input.Mouse.new()
		local LeftDowns, RightUps = Collect(Mouse.LeftDown), Collect(Mouse.RightUp)
		local Moves, Scrolls = Collect(Mouse.Moved), Collect(Mouse.Scrolled)

		UserInputService.InputBegan:Fire(InputObject(Enum.UserInputType.MouseButton1), false)
		UserInputService.InputEnded:Fire(InputObject(Enum.UserInputType.MouseButton2), true)
		UserInputService.InputChanged:Fire(InputObject(Enum.UserInputType.MouseMovement, nil, Vector3.new(4, 5, 0)), false)
		UserInputService.InputChanged:Fire(InputObject(Enum.UserInputType.MouseWheel, nil, Vector3.new(0, 0, -1)), false)

		expect(LeftDowns).toEqual({{false}})
		expect(RightUps).toEqual({{true}})
		expect(Moves).toEqual({{Vector2.new(4, 5), false}})
		expect(Scrolls).toEqual({{-1, false}})

		Mouse:Destroy()
	end)

	it("reads buttons, position and delta", function()
		local Mouse = Input.Mouse.new()
		local State = StateOf(UserInputService)

		State.MouseButtonsDown = {[Enum.UserInputType.MouseButton3] = true}
		State.MouseLocation = Vector2.new(10, 20)
		State.MouseDelta = Vector2.new(1, -1)

		expect(Mouse:IsMiddleDown()).toBe(true)
		expect(Mouse:IsLeftDown()).toBe(false)
		expect(Mouse:GetPosition()).toBe(Vector2.new(10, 20))
		expect(Mouse:GetDelta()).toBe(Vector2.new(1, -1))

		Mouse:Destroy()
	end)

	it("projects from the camera", function()
		local Mouse = Input.Mouse.new()
		local Camera = Instance.new("Camera")
		Camera.CFrame = CFrame.new(0, 5, 0)
		Camera.Parent = workspace
		-- selene: allow(incorrect_standard_library_use)
		workspace.CurrentCamera = Camera

		expect(Mouse:Project(10)).toBeCloseTo(Vector3.new(0, 5, -10))

		Mouse:Destroy()
	end)

	it("sets the mouse behavior", function()
		local Mouse = Input.Mouse.new()

		Mouse:LockCenter()
		expect(UserInputService.MouseBehavior).toBe(Enum.MouseBehavior.LockCenter)

		Mouse:Lock()
		expect(UserInputService.MouseBehavior).toBe(Enum.MouseBehavior.LockCurrentPosition)

		Mouse:Unlock()
		expect(UserInputService.MouseBehavior).toBe(Enum.MouseBehavior.Default)

		Mouse:Destroy()
	end)
end)

describe("Touch", function()
	it("passes touch events through", function()
		local Touch = Input.Touch.new()
		local Taps = Collect(Touch.TouchTap)

		UserInputService.TouchTap:Fire({Vector2.new(1, 2)}, false)

		expect(Taps).toEqual({{{Vector2.new(1, 2)}, false}})
		expect(Touch:IsTouchEnabled()).toBe(false)

		Touch:Destroy()
	end)
end)

describe("PreferredInput", function()
	it("calls back now and on each change, cleaning up the last call", function()
		local Seen = {}
		local Cleaned = {}

		local Stop = Input.PreferredInput.observe(function(preferred)
			table.insert(Seen, preferred)

			return function()
				table.insert(Cleaned, preferred)
			end
		end)

		UserInputService.PreferredInput = Enum.PreferredInput.Gamepad
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Fire()
		Stop()

		expect(Seen).toEqual({Enum.PreferredInput.KeyboardAndMouse, Enum.PreferredInput.Gamepad})
		expect(Cleaned).toEqual({Enum.PreferredInput.KeyboardAndMouse, Enum.PreferredInput.Gamepad})
		expect(Input.PreferredInput.get()).toBe(Enum.PreferredInput.Gamepad)
	end)
end)

describe("Gamepad", function()
	it("follows the lowest connected gamepad", function()
		local Gamepad = Input.Gamepad.new()
		local Changes = Collect(Gamepad.GamepadChanged)

		expect(Gamepad:IsConnected()).toBe(false)

		ConnectGamepad(Enum.UserInputType.Gamepad2)
		ConnectGamepad(Enum.UserInputType.Gamepad1)

		expect(Gamepad:GetUserInputType()).toBe(Enum.UserInputType.Gamepad1)
		expect(Gamepad:IsConnected()).toBe(true)

		DisconnectGamepad(Enum.UserInputType.Gamepad1)
		DisconnectGamepad(Enum.UserInputType.Gamepad2)

		expect(Changes).toEqual({
			{Enum.UserInputType.Gamepad2},
			{Enum.UserInputType.Gamepad1},
			{Enum.UserInputType.Gamepad2},
			{nil},
		})

		Gamepad:Destroy()
	end)

	it("sticks to a forced gamepad and fires Connected and Disconnected", function()
		local Gamepad = Input.Gamepad.new(Enum.UserInputType.Gamepad3)
		local Connects, Disconnects = Collect(Gamepad.Connected), Collect(Gamepad.Disconnected)

		ConnectGamepad(Enum.UserInputType.Gamepad1)

		expect(Gamepad:GetUserInputType()).toBeNil()

		ConnectGamepad(Enum.UserInputType.Gamepad3)
		DisconnectGamepad(Enum.UserInputType.Gamepad3)
		DisconnectGamepad(Enum.UserInputType.Gamepad1)

		expect(#Connects).toBe(1)
		expect(#Disconnects).toBe(1)

		Gamepad:Destroy()
	end)

	it("tracks buttons and applies the deadzone to sticks and triggers", function()
		local Gamepad = Input.Gamepad.new(Enum.UserInputType.Gamepad1)
		local Downs = Collect(Gamepad.ButtonDown)

		ConnectGamepad(Enum.UserInputType.Gamepad1)

		UserInputService.InputBegan:Fire(InputObject(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA), false)
		UserInputService.InputBegan:Fire(InputObject(Enum.UserInputType.Gamepad2, Enum.KeyCode.ButtonB), false)
		UserInputService.InputChanged:Fire(InputObject(Enum.UserInputType.Gamepad1, Enum.KeyCode.Thumbstick1, Vector3.new(0.03, 0.525, 0)))
		UserInputService.InputChanged:Fire(InputObject(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2, Vector3.new(0, 0, -1)))

		expect(Downs).toEqual({{Enum.KeyCode.ButtonA, false}})
		expect(Gamepad:GetThumbstick(Enum.KeyCode.Thumbstick1)).toBeCloseTo(Vector2.new(0, 0.5))
		expect(Gamepad:GetTrigger(Enum.KeyCode.ButtonR2)).toBeCloseTo(-1)
		expect(Gamepad:GetTrigger(Enum.KeyCode.ButtonL2)).toBe(0)

		StateOf(UserInputService).GamepadButtonsDown = {[Enum.UserInputType.Gamepad1] = {[Enum.KeyCode.ButtonA] = true}}

		expect(Gamepad:IsButtonDown(Enum.KeyCode.ButtonA)).toBe(true)

		DisconnectGamepad(Enum.UserInputType.Gamepad1)
		Gamepad:Destroy()
	end)

	it("pulses supported motors and stops them after the duration", function()
		local Motors = StateOf(HapticService)
		Motors.MotorsSupported = {[Enum.VibrationMotor.Large] = true}

		local Gamepad = Input.Gamepad.new(Enum.UserInputType.Gamepad4)
		ConnectGamepad(Enum.UserInputType.Gamepad4)

		Gamepad:PulseMotor(Enum.VibrationMotor.Large, 0.8, 1)
		Gamepad:SetMotor(Enum.VibrationMotor.Small, 0.5)

		expect(Motors.Motors).toEqual({[Enum.VibrationMotor.Large] = 0.8})

		Advance(1)
		Step()

		expect(Motors.Motors[Enum.VibrationMotor.Large]).toBe(0)

		DisconnectGamepad(Enum.UserInputType.Gamepad4)
		Gamepad:Destroy()
	end)

	it("toggles GUI auto-select", function()
		local Gamepad = Input.Gamepad.new()

		Gamepad:SetAutoSelectGui(false)

		expect(Gamepad:IsAutoSelectGuiEnabled()).toBe(false)
		expect(GuiService.AutoSelectGuiEnabled).toBe(false)

		Gamepad:Destroy()
	end)
end)
