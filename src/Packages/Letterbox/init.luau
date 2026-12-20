--[=[
	@class Letterbox

	Remotes declared as typed Luau values.

	Declare every remote from one shared module. The server creates each remote
	Instance and the client finds it by the order it was declared in, so that
	module must declare its remotes the same way on both sides.

	```lua
	local Letterbox = require(Packages.Letterbox)

	local Net = Letterbox.new()

	local Remotes = {}

	Remotes.Shop = {
		Purchased = Net:RemoteSignal() :: Letterbox.RemoteSignal<string>,
		Buy = Net:RemoteFunction() :: Letterbox.RemoteFunction<(string), (boolean)>,
	}

	Remotes.Character = {
		Look = Net:UnreliableRemoteSignal() :: Letterbox.RemoteSignal<Vector3>,
	}

	return Remotes
	```

	Then, from any server or client script:

	```lua
	-- Server
	Remotes.Shop.Buy:OnServerInvoke(function(player : Player, itemId : string) : boolean
		return Shop.TryPurchase(player, itemId)
	end)

	-- Client
	local IsPurchased = Remotes.Shop.Buy:InvokeServer("Sword")
	```
]=]

local Letterbox = {}
Letterbox.__index = Letterbox

-- Types
type Letterbox = typeof(setmetatable({} :: {
	_Container : Folder,
	_NextId : number,
}, Letterbox))

-- Constants
const DEFAULT_NAMESPACE = "__letterbox"

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const RunService = game:GetService("RunService")

-- Imports
local RemoteSignal = require("@self/RemoteSignal")
local RemoteFunction = require("@self/RemoteFunction")
local Realm = require("@self/Realm")

-- Types extended
export type RemoteSignal<T...> = RemoteSignal.Class<T...>
export type RemoteFunction<Arguments..., Returns...> = RemoteFunction.Class<Arguments..., Returns...>

-- Constants extended
const IS_SERVER = RunService:IsServer()

-- Variables
local ActiveContainers : {[Instance] : true} = {}

local function CreateContainer(parent : Instance, namespace : string) : Folder
	local Existing = parent:FindFirstChild(namespace)

	if Existing and ActiveContainers[Existing] then
		error(`[Letterbox] : namespace '{namespace}' is already in use under {parent:GetFullName()}`)
	end

	-- A Studio play session can leave its folder behind in Edit
	if Existing then
		Existing:Destroy()
	end

	local Container = Instance.new("Folder")
	Container.Name = namespace
	Container.Parent = parent

	ActiveContainers[Container] = true

	return Container
end

local function NextRemote(letterbox : Letterbox, className : string) : any
	local Id = tostring(letterbox._NextId)
	letterbox._NextId += 1

	if IS_SERVER then
		local Remote = Instance.new(className)
		Remote.Name = Id
		Remote.Parent = letterbox._Container

		return Remote
	end

	local Remote = letterbox._Container:WaitForChild(Id)

	if Remote.ClassName ~= className then
		error(`[Letterbox] : remote {Id} is a {Remote.ClassName} but the client declared a {className}. Declare remotes in the same order on the server and client`)
	end

	return Remote
end

--[=[
	Creates a Letterbox. On the server this creates a folder named `namespace`
	under `parent` to hold the remotes; on the client it waits for that folder.

	@param parent Instance? -- Defaults to ReplicatedStorage
	@param namespace string? -- Defaults to "__letterbox"
]=]

function Letterbox.new(parent : Instance?, namespace : string?) : Letterbox
	local self = setmetatable({}, Letterbox)

	local Parent = parent or ReplicatedStorage
	local Namespace = namespace or DEFAULT_NAMESPACE

	if IS_SERVER then
		self._Container = CreateContainer(Parent, Namespace)
	else
		self._Container = Parent:WaitForChild(Namespace) :: Folder
	end

	self._NextId = 0

	return self
end

--[=[
	Declares a remote signal backed by a RemoteEvent.
	Cast the result to type its arguments: `Net:RemoteSignal() :: Letterbox.RemoteSignal<string>`.

	@yields -- On the client, until the server has created the remote
]=]

function Letterbox.RemoteSignal<T...>(self : Letterbox) : RemoteSignal<T...>
	return RemoteSignal.new(NextRemote(self, "RemoteEvent"))
end

--[=[
	Declares a remote signal backed by an UnreliableRemoteEvent: cheaper, but it
	can drop or reorder messages. Use it for frequent, replaceable data like aim
	or cosmetic effects.

	@yields -- On the client, until the server has created the remote
]=]

function Letterbox.UnreliableRemoteSignal<T...>(self : Letterbox) : RemoteSignal<T...>
	return RemoteSignal.new(NextRemote(self, "UnreliableRemoteEvent"))
end

--[=[
	Declares a remote function the client can invoke and the server answers.
	Cast the result to type it: `Net:RemoteFunction() :: Letterbox.RemoteFunction<(string), (boolean)>`.

	@yields -- On the client, until the server has created the remote
]=]

function Letterbox.RemoteFunction<Arguments..., Returns...>(self : Letterbox) : RemoteFunction<Arguments..., Returns...>
	return RemoteFunction.new(NextRemote(self, "RemoteFunction"))
end

--[=[
	@server

	Destroys the folder and every remote declared from this Letterbox.
]=]

function Letterbox.Destroy(self : Letterbox)
	Realm.ExpectServer("Letterbox:Destroy")

	ActiveContainers[self._Container] = nil
	self._Container:Destroy()
end

return Letterbox
