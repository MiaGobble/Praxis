--[=[
	A helper library for observing the preferred user input of the player.

	@class PreferredInput
]=]

local PreferredInput = {}

-- Types
type Observer = {
	Cleanup : (() -> ())?,
	ObserveId : number,
	Callback : (preferred : Enum.PreferredInput) -> (() -> ())?,
}

-- Services
const UserInputService = game:GetService("UserInputService")

local function RunCleanup(observer : Observer)
	if typeof(observer.Cleanup) == "function" then
		task.spawn(observer.Cleanup)
		observer.Cleanup = nil
	end
end

local function OnPreferredInputChanged(observer : Observer)
	observer.ObserveId += 1
	local CurrentId = observer.ObserveId

	RunCleanup(observer)

	local CleanupFunction = observer.Callback(UserInputService.PreferredInput)

	if typeof(CleanupFunction) ~= "function" then
		return
	end

	if observer.ObserveId == CurrentId then
		observer.Cleanup = CleanupFunction
	else
		task.spawn(CleanupFunction)
	end
end

function PreferredInput.observe(callback : (preferred : Enum.PreferredInput) -> (() -> ())?)
	local Observer : Observer = {
		Cleanup = nil,
		ObserveId = 0,
		Callback = callback,
	}

	task.spawn(OnPreferredInputChanged, Observer)

	local Connection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		OnPreferredInputChanged(Observer)
	end)

	return function()
		Connection:Disconnect()
		RunCleanup(Observer)
	end
end

function PreferredInput.get() : Enum.PreferredInput
	return UserInputService.PreferredInput
end

return PreferredInput
