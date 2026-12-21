--[=[
	@within Signal
	@interface SignalConnection
	.Connected boolean
	.Disconnect (SignalConnection) -> ()

	Represents a connection to a signal.
	```lua
	local ConnectionObj = SignalInstance:Connect(function() end)
	print(ConnectionObj.Connected) --> true
	ConnectionObj:Disconnect()
	print(ConnectionObj.Connected) --> false
	```
]=]

local Connection = {}
Connection.__index = Connection

-- Types
export type Connection = {
	Disconnect : (self : Connection) -> (),
	Destroy : (self : Connection) -> (),
	Connected : boolean,
}

local function GetInvalidConnectionMember(_table, key)
	error(`Attempt to get Connection::{tostring(key)} (not a valid member)`, 2)
end

local function SetInvalidConnectionMember(_table, key, _value)
	error(`Attempt to set Connection::{tostring(key)} (not a valid member)`, 2)
end

function Connection.Disconnect(self : Connection)
	if not self.Connected then
		return
	end

	self.Connected = false

	if (self :: any)._Signal._HandlerListHead == self then
		self._Signal._HandlerListHead = (self :: any)._Next
	else
		local Previous = self._Signal._HandlerListHead

		while Previous and Previous._Next ~= self do
			Previous = Previous._Next
		end

		if Previous then
			Previous._Next = (self :: any)._Next
		end
	end
end

Connection.Destroy = Connection.Disconnect

setmetatable(Connection, {
	__index = GetInvalidConnectionMember,
	__newindex = SetInvalidConnectionMember,
})

return Connection
