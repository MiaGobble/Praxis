--[=[
	@class RemoteFunction

	A typed RemoteFunction, created with [Letterbox:RemoteFunction].

	Only the client invokes and only the server answers. Invoking a client from
	the server lets that client hold the server's thread forever, so Letterbox
	leaves it out. Use a [RemoteSignal] for Server → Client messages.
]=]

local RemoteFunction = {}
RemoteFunction.__index = RemoteFunction

-- Types
export type Class<Arguments..., Returns...> = {
	_Remote : RemoteFunction,

	OnServerInvoke : (self : Class<Arguments..., Returns...>, callback : (Player, Arguments...) -> Returns...) -> (),
	InvokeServer : (self : Class<Arguments..., Returns...>, Arguments...) -> Returns...,
}

-- Imports
local Realm = require("./Realm")

function RemoteFunction.new<Arguments..., Returns...>(remote : RemoteFunction) : Class<Arguments..., Returns...>
	local self = setmetatable({}, RemoteFunction)

	self._Remote = remote

	return self :: any
end

--[=[
	@server

	Sets the callback that answers [RemoteFunction:InvokeServer]. The invoking
	player comes first, and whatever the callback returns goes back to the client.
	A remote has one callback: setting it again replaces the last one.

	Arguments from the client are untrusted: validate them in the callback.
]=]

function RemoteFunction.OnServerInvoke<Arguments..., Returns...>(self : Class<Arguments..., Returns...>, callback : (Player, Arguments...) -> Returns...)
	Realm.ExpectServer("RemoteFunction:OnServerInvoke")
	self._Remote.OnServerInvoke = callback
end

--[=[
	@client
	@yields

	Invokes the server and returns its answer. Errors if the server's callback errors.
]=]

function RemoteFunction.InvokeServer<Arguments..., Returns...>(self : Class<Arguments..., Returns...>, ... : Arguments...) : Returns...
	Realm.ExpectClient("RemoteFunction:InvokeServer")
	return self._Remote:InvokeServer(...)
end

return RemoteFunction
