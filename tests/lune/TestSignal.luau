-- A small RBXScriptSignal stand-in for the events Lune does not implement

local TestSignal = {}
TestSignal.__index = TestSignal

local Connection = {}
Connection.__index = Connection

-- Types
type Connection = typeof(setmetatable({} :: {
	Connected : boolean,
	_Callback : (...any) -> (),
}, Connection))

export type TestSignal = typeof(setmetatable({} :: {
	_Connections : {Connection},
}, TestSignal))

-- Imports
local task = require("@lune/task")

function Connection.Disconnect(self : Connection)
	self.Connected = false
end

--[=[
	Returns the Roblox type name a test signal or connection stands in for, so
	`typeof` can report them as RBXScriptSignal and RBXScriptConnection.
]=]

function TestSignal.TypeOf(value : any) : string?
	local Metatable = getmetatable(value)

	if Metatable == TestSignal then
		return "RBXScriptSignal"
	elseif Metatable == Connection then
		return "RBXScriptConnection"
	end

	return nil
end

function TestSignal.new() : TestSignal
	return setmetatable({_Connections = {}}, TestSignal)
end

function TestSignal.Connect(self : TestSignal, callback : (...any) -> ()) : Connection
	local NewConnection = setmetatable({
		Connected = true,
		_Callback = callback,
	}, Connection)

	table.insert(self._Connections, NewConnection)

	return NewConnection
end

function TestSignal.Once(self : TestSignal, callback : (...any) -> ()) : Connection
	local OnceConnection : Connection

	OnceConnection = self:Connect(function(...)
		OnceConnection:Disconnect()
		callback(...)
	end)

	return OnceConnection
end

function TestSignal.Wait(self : TestSignal) : ...any
	local Thread = coroutine.running()

	self:Once(function(...)
		task.spawn(Thread, ...)
	end)

	return coroutine.yield()
end

function TestSignal.Fire(self : TestSignal, ... : any)
	for _, connection in table.clone(self._Connections) do
		if not connection.Connected then
			continue
		end

		task.spawn(connection._Callback, ...)
	end
end

return TestSignal
