-- Fakes for the Roblox services and engine classes Praxis packages call.
-- Each keeps its state in Polyfills.StateOf(instance), so specs can set it up
-- and check it. Requiring this module installs them.

-- Constants
const RUN_SERVICE_EVENTS = {"Heartbeat", "PreRender", "PreSimulation", "PostSimulation", "RenderStepped", "Stepped"}
const USER_INPUT_SERVICE_EVENTS = {
	"InputBegan", "InputEnded", "InputChanged", "GamepadConnected", "GamepadDisconnected",
	"TouchTap", "TouchTapInWorld", "TouchMoved", "TouchLongPress", "TouchPan", "TouchPinch",
	"TouchRotate", "TouchSwipe", "TouchStarted", "TouchEnded",
}
const REMOTE_EVENT_CLASSES = {"RemoteEvent", "UnreliableRemoteEvent"}
const INVOKE_TIMEOUT = 5

-- Imports
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")
local Polyfills = require("./Polyfills")
local FakeTween = require("./FakeTween")
local FakeDataStore = require("./FakeDataStore")

-- Variables
local StateOf = Polyfills.StateOf
local SignalFor = Polyfills.SignalFor

local function GetTable(instance : Instance, key : string) : {[any] : any}
	local State = StateOf(instance)
	State[key] = State[key] or {}

	return State[key]
end

local function GetTagged(collectionService : Instance, tag : string) : {Instance}
	local Tagged = {}

	for _, descendant in (collectionService.Parent :: Instance):GetDescendants() do
		if descendant:HasTag(tag) then
			table.insert(Tagged, descendant)
		end
	end

	return Tagged
end

local function FireServer(remote : Instance, ... : any)
	SignalFor(remote, "OnServerEvent"):Fire(Polyfills.ClientPlayer, ...)
end

local function FireClient(remote : Instance, player : Instance, ... : any)
	table.insert(GetTable(remote, "ClientFires"), {Player = player, Arguments = table.pack(...)})

	if player == Polyfills.ClientPlayer then
		SignalFor(remote, "OnClientEvent"):Fire(...)
	end
end

local function FireAllClients(remote : Instance, ... : any)
	table.insert(GetTable(remote, "ClientFires"), {Player = "All", Arguments = table.pack(...)})
	SignalFor(remote, "OnClientEvent"):Fire(...)
end

local function InvokeServer(remote : Instance, ... : any) : ...any
	local Start = os.clock()

	while not StateOf(remote).OnServerInvoke do
		if os.clock() - Start >= INVOKE_TIMEOUT then
			error(`{remote:GetFullName()} was invoked but the server never set OnServerInvoke`, 2)
		end

		task.wait()
	end

	return StateOf(remote).OnServerInvoke(Polyfills.ClientPlayer, ...)
end

local function CheckFailure(service : Instance)
	if StateOf(service).IsFailing then
		error(`{service.ClassName} request failed`, 3)
	end
end

local function BadgeKey(userId : number, badgeId : number) : string
	return `{userId}:{badgeId}`
end

Polyfills.ImplementEvents("RunService", RUN_SERVICE_EVENTS)
Polyfills.ImplementEvents("UserInputService", USER_INPUT_SERVICE_EVENTS)
Polyfills.ImplementEvents("Players", {"PlayerAdded", "PlayerRemoving"})
Polyfills.ImplementEvents("Sound", {"Ended"})

for _, className in REMOTE_EVENT_CLASSES do
	Polyfills.ImplementEvents(className, {"OnServerEvent", "OnClientEvent"})

	roblox.implementMethod(className, "FireServer", FireServer)
	roblox.implementMethod(className, "FireClient", FireClient)
	roblox.implementMethod(className, "FireAllClients", FireAllClients)
end

roblox.implementProperty("RemoteFunction", "OnServerInvoke", function(remote : Instance)
	return StateOf(remote).OnServerInvoke
end, function(remote : Instance, callback : any)
	StateOf(remote).OnServerInvoke = callback
end)

roblox.implementMethod("RemoteFunction", "InvokeServer", InvokeServer)

roblox.implementMethod("RunService", "IsServer", Polyfills.IsServer)

roblox.implementMethod("RunService", "IsClient", function(runService : Instance) : boolean
	return not Polyfills.IsServer(runService)
end)

roblox.implementMethod("RunService", "IsStudio", function() : boolean
	return true
end)

roblox.implementMethod("RunService", "IsRunning", function() : boolean
	return true
end)

roblox.implementMethod("HttpService", "JSONEncode", function(_, value : any) : string
	return serde.encode("json", value)
end)

roblox.implementMethod("HttpService", "JSONDecode", function(_, json : string) : any
	return serde.decode("json", json)
end)

roblox.implementMethod("TweenService", "Create", function(_, instance : Instance, tweenInfo : FakeTween.TweenInfo, goals : {[string] : any})
	return FakeTween.new(instance, tweenInfo, goals)
end)

roblox.implementMethod("Players", "GetPlayers", function(players : Instance) : {Instance}
	local Players = {}

	for _, child in players:GetChildren() do
		if child:IsA("Player") then
			table.insert(Players, child)
		end
	end

	return Players
end)

roblox.implementMethod("CollectionService", "GetTagged", GetTagged)

roblox.implementMethod("CollectionService", "GetInstanceAddedSignal", function(collectionService : Instance, tag : string)
	return SignalFor(collectionService, `Added:{tag}`)
end)

roblox.implementMethod("CollectionService", "GetInstanceRemovedSignal", function(collectionService : Instance, tag : string)
	return SignalFor(collectionService, `Removed:{tag}`)
end)

roblox.implementMethod("DataStoreService", "GetDataStore", function(dataStoreService : Instance, name : string, scope : string?)
	local Stores = GetTable(dataStoreService, "Stores")
	local Key = `{scope or "global"}/{name}`

	Stores[Key] = Stores[Key] or FakeDataStore.new()

	return Stores[Key]
end)

roblox.implementMethod("BadgeService", "UserHasBadgeAsync", function(badgeService : Instance, userId : number, badgeId : number) : boolean
	CheckFailure(badgeService)
	return GetTable(badgeService, "Owned")[BadgeKey(userId, badgeId)] == true
end)

roblox.implementMethod("BadgeService", "AwardBadgeAsync", function(badgeService : Instance, userId : number, badgeId : number) : boolean
	CheckFailure(badgeService)
	GetTable(badgeService, "Owned")[BadgeKey(userId, badgeId)] = true

	return true
end)

roblox.implementMethod("UserInputService", "IsKeyDown", function(userInputService : Instance, keyCode : EnumItem) : boolean
	return GetTable(userInputService, "KeysDown")[keyCode] == true
end)

roblox.implementMethod("UserInputService", "IsMouseButtonPressed", function(userInputService : Instance, button : EnumItem) : boolean
	return GetTable(userInputService, "MouseButtonsDown")[button] == true
end)

roblox.implementMethod("UserInputService", "GetMouseLocation", function(userInputService : Instance) : Vector2
	return StateOf(userInputService).MouseLocation or roblox.Vector2.zero
end)

roblox.implementMethod("UserInputService", "GetMouseDelta", function(userInputService : Instance) : Vector2
	return StateOf(userInputService).MouseDelta or roblox.Vector2.zero
end)

roblox.implementMethod("UserInputService", "GetConnectedGamepads", function(userInputService : Instance) : {EnumItem}
	return GetTable(userInputService, "ConnectedGamepads")
end)

roblox.implementMethod("UserInputService", "GetNavigationGamepads", function(userInputService : Instance) : {EnumItem}
	return GetTable(userInputService, "NavigationGamepads")
end)

roblox.implementMethod("UserInputService", "GetGamepadConnected", function(userInputService : Instance, gamepad : EnumItem) : boolean
	return table.find(GetTable(userInputService, "ConnectedGamepads"), gamepad) ~= nil
end)

roblox.implementMethod("UserInputService", "GetGamepadState", function(userInputService : Instance, gamepad : EnumItem) : {any}
	return GetTable(userInputService, "GamepadStates")[gamepad] or {}
end)

roblox.implementMethod("UserInputService", "IsGamepadButtonDown", function(userInputService : Instance, gamepad : EnumItem, keyCode : EnumItem) : boolean
	local ButtonsDown = GetTable(userInputService, "GamepadButtonsDown")[gamepad]
	return ButtonsDown ~= nil and ButtonsDown[keyCode] == true
end)

roblox.implementMethod("HapticService", "IsVibrationSupported", function(hapticService : Instance, gamepad : EnumItem) : boolean
	return GetTable(hapticService, "VibrationSupported")[gamepad] == true
end)

roblox.implementMethod("HapticService", "IsMotorSupported", function(hapticService : Instance, _gamepad : EnumItem, motor : EnumItem) : boolean
	return GetTable(hapticService, "MotorsSupported")[motor] == true
end)

roblox.implementMethod("HapticService", "SetMotor", function(hapticService : Instance, _gamepad : EnumItem, motor : EnumItem, intensity : number)
	GetTable(hapticService, "Motors")[motor] = intensity
end)

-- A ray straight ahead from the camera, wherever on screen the point is
roblox.implementMethod("Camera", "ViewportPointToRay", function(camera : Instance, _x : number, _y : number) : Ray
	local CameraCFrame = (camera :: any).CFrame
	return roblox.Ray.new(CameraCFrame.Position, CameraCFrame.LookVector)
end)

roblox.implementMethod("ParticleEmitter", "Emit", function(emitter : Instance, count : number?)
	local State = StateOf(emitter)
	State.Emitted = (State.Emitted or 0) + (count or 16)
end)

roblox.implementMethod("Sound", "Play", function(sound : Instance)
	StateOf(sound).IsPlaying = true
end)

roblox.implementMethod("Sound", "Stop", function(sound : Instance)
	StateOf(sound).IsPlaying = false
end)

return nil
