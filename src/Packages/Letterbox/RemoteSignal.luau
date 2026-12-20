--[=[
	@class RemoteSignal

	A typed RemoteEvent (or UnreliableRemoteEvent), created with
	[Letterbox:RemoteSignal] or [Letterbox:UnreliableRemoteSignal].
]=]

local RemoteSignal = {}
RemoteSignal.__index = RemoteSignal

-- Types
export type Class<T...> = {
	_Remote : BaseRemoteEvent,

	FireClient : (self : Class<T...>, player : Player, T...) -> (),
	FireAll : (self : Class<T...>, T...) -> (),
	ConnectServer : (self : Class<T...>, callback : (Player, T...) -> ()) -> RBXScriptConnection,

	FireServer : (self : Class<T...>, T...) -> (),
	ConnectClient : (self : Class<T...>, callback : (T...) -> ()) -> RBXScriptConnection,
}

-- Imports
local Realm = require("./Realm")

function RemoteSignal.new<T...>(remote : BaseRemoteEvent) : Class<T...>
	local self = setmetatable({}, RemoteSignal)

	self._Remote = remote

	return self :: any
end

--[=[
	@server

	Fires to one client.
]=]

function RemoteSignal.FireClient<T...>(self : Class<T...>, player : Player, ... : T...)
	Realm.ExpectServer("RemoteSignal:FireClient")
	self._Remote:FireClient(player, ...)
end

--[=[
	@server

	Fires to every client.
]=]

function RemoteSignal.FireAll<T...>(self : Class<T...>, ... : T...)
	Realm.ExpectServer("RemoteSignal:FireAll")
	self._Remote:FireAllClients(...)
end

--[=[
	@server

	Listens for the client firing this remote. The sending player comes first.
	Arguments from the client are untrusted: validate them in the callback.
]=]

function RemoteSignal.ConnectServer<T...>(self : Class<T...>, callback : (Player, T...) -> ()) : RBXScriptConnection
	Realm.ExpectServer("RemoteSignal:ConnectServer")
	return self._Remote.OnServerEvent:Connect(callback)
end

--[=[
	@client

	Fires to the server.
]=]

function RemoteSignal.FireServer<T...>(self : Class<T...>, ... : T...)
	Realm.ExpectClient("RemoteSignal:FireServer")
	self._Remote:FireServer(...)
end

--[=[
	@client

	Listens for the server firing this remote.
]=]

function RemoteSignal.ConnectClient<T...>(self : Class<T...>, callback : (T...) -> ()) : RBXScriptConnection
	Realm.ExpectClient("RemoteSignal:ConnectClient")
	return self._Remote.OnClientEvent:Connect(callback)
end

return RemoteSignal
