-- Implements the Instance members Praxis uses that Lune leaves out. Lune can
-- add members but not replace its own, so this only fills gaps. Service fakes
-- build on this in ServicePolyfills.

local Polyfills = {}

-- Constants
const INSTANCE_EVENTS = {"Destroying", "AncestryChanged", "ChildAdded", "ChildRemoved", "Changed", "AttributeChanged"}
const INFINITE_YIELD_TIMEOUT = 5

-- Imports
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local TestSignal = require("./TestSignal")

-- Variables
local Signals : {[Instance] : {[string] : TestSignal.TestSignal}} = {} -- Strong keys, like the two below: Lune gives a collected Instance a new userdata
local States : {[Instance] : {[string] : any}} = {}
local Realms : {[Instance] : "Server" | "Client"} = {}

--[=[
	The player that remotes treat as the client, set by CreateClient in specs.
]=]

Polyfills.ClientPlayer = nil :: Instance?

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

local function FireTagSignal(instance : Instance, eventName : string)
	local DataModel = instance:FindFirstAncestorOfClass("DataModel")

	if not DataModel then
		return
	end

	Polyfills.SignalFor(DataModel:GetService("CollectionService"), eventName):Fire(instance)
end

--[=[
	Gives every Instance of `className` the named events, backed by test signals.
]=]

function Polyfills.ImplementEvents(className : string, eventNames : {string})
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
	Returns the fake engine state of an Instance, such as which keys a
	UserInputService reports as down. Specs read and write it directly.
]=]

function Polyfills.StateOf(instance : Instance) : {[string] : any}
	local State = States[instance]

	if not State then
		State = {}
		States[instance] = State
	end

	return State
end

--[=[
	Fires `Destroying` and then destroys the Instance, as the engine does.
]=]

function Polyfills.DestroyInstance(instance : Instance)
	Polyfills.SignalFor(instance, "Destroying"):Fire()
	instance:Destroy()
end

--[=[
	Tags an Instance and fires CollectionService's added signal, since Lune cannot replace `CollectionService:AddTag`.
]=]

function Polyfills.AddTag(instance : Instance, tag : string)
	instance:AddTag(tag)
	FireTagSignal(instance, `Added:{tag}`)
end

function Polyfills.RemoveTag(instance : Instance, tag : string)
	instance:RemoveTag(tag)
	FireTagSignal(instance, `Removed:{tag}`)
end

function Polyfills.SetRealm(runService : Instance, realm : "Server" | "Client")
	Realms[runService] = realm
end

function Polyfills.IsServer(runService : Instance) : boolean
	return Realms[runService] ~= "Client"
end

--[=[
	`typeof`, but test signals and connections report the Roblox types they stand in for.
]=]

function Polyfills.TypeOf(value : any) : string
	return TestSignal.TypeOf(value) or typeof(value)
end

Polyfills.ImplementEvents("Instance", INSTANCE_EVENTS)
roblox.implementMethod("Instance", "WaitForChild", WaitForChild)

roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(instance : Instance, property : string)
	return Polyfills.SignalFor(instance, `Changed:{property}`)
end)

return Polyfills
