-- Implements the Roblox members Praxis uses that Lune's Instances leave out.
-- Lune can add members but not replace its own, so this only fills gaps.

local Polyfills = {}

-- Constants
const INSTANCE_EVENTS = {"Destroying", "AncestryChanged", "ChildAdded", "ChildRemoved", "Changed", "AttributeChanged"}
const RUN_SERVICE_EVENTS = {"Heartbeat", "PreRender", "PreSimulation", "PostSimulation", "RenderStepped", "Stepped"}
const INFINITE_YIELD_TIMEOUT = 5

-- Imports
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")
local TestSignal = require("./TestSignal")

-- Variables
local Signals : {[Instance] : {[string] : TestSignal.TestSignal}} = setmetatable({}, {__mode = "k"}) :: any
local Realms : {[Instance] : "Server" | "Client"} = setmetatable({}, {__mode = "k"}) :: any

local function WaitForChild(instance : Instance, name : string, timeout : number?) : Instance?
	local Start = os.clock()

	while true do
		local Child = instance:FindFirstChild(name)

		if Child then
			return Child
		end

		if timeout and os.clock() - Start >= timeout then
			return nil
		end

		if not timeout and os.clock() - Start >= INFINITE_YIELD_TIMEOUT then
			error(`Infinite yield on {instance:GetFullName()}:WaitForChild("{name}")`, 2)
		end

		task.wait()
	end
end

local function ImplementEvents(className : string, eventNames : {string})
	for _, eventName in eventNames do
		roblox.implementProperty(className, eventName, function(instance : Instance)
			return Polyfills.SignalFor(instance, eventName)
		end)
	end
end

--[=[
	Returns the signal standing in for `instance[eventName]`. Specs fire it to
	simulate the engine.
]=]

function Polyfills.SignalFor(instance : Instance, eventName : string) : TestSignal.TestSignal
	local InstanceSignals = Signals[instance]

	if not InstanceSignals then
		InstanceSignals = {}
		Signals[instance] = InstanceSignals
	end

	local Signal = InstanceSignals[eventName]

	if not Signal then
		Signal = TestSignal.new()
		InstanceSignals[eventName] = Signal
	end

	return Signal
end

--[=[
	Fires `Destroying` and then destroys the Instance, as the engine does.
]=]

function Polyfills.DestroyInstance(instance : Instance)
	Polyfills.SignalFor(instance, "Destroying"):Fire()
	instance:Destroy()
end

function Polyfills.SetRealm(runService : Instance, realm : "Server" | "Client")
	Realms[runService] = realm
end

ImplementEvents("Instance", INSTANCE_EVENTS)
ImplementEvents("RunService", RUN_SERVICE_EVENTS)

roblox.implementMethod("Instance", "WaitForChild", WaitForChild)

roblox.implementMethod("RunService", "IsServer", function(runService : Instance) : boolean
	return Realms[runService] ~= "Client"
end)

roblox.implementMethod("RunService", "IsClient", function(runService : Instance) : boolean
	return Realms[runService] == "Client"
end)

roblox.implementMethod("RunService", "IsStudio", function() : boolean
	return true
end)

roblox.implementMethod("HttpService", "JSONEncode", function(_, value : any) : string
	return serde.encode("json", value)
end)

roblox.implementMethod("HttpService", "JSONDecode", function(_, json : string) : any
	return serde.decode("json", json)
end)

return Polyfills
