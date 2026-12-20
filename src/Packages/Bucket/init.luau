--[=[
	Used for cleanup of various data types and instances.

	@class Bucket
]=]

local Bucket = {}
Bucket.__index = Bucket

-- Types
export type Bucket = typeof(setmetatable({} :: {
	CleanupQueue : {[any] : (any) -> nil},
	IsCleaning : boolean,
}, Bucket))

-- Constants
const TABLE_CLEANUP_METHODS = {
	"Destroy",
	"Disconnect",
	"Cleanup",
	"Clean",
	"Cancel",
}

-- Imports
local Typer = require("@pkg/Typer")

local function DestroyInstance(object : Instance)
	object:Destroy()
end

local function DisconnectConnection(object : RBXScriptConnection)
	object:Disconnect()
end

local function CancelThread(object : thread)
	task.cancel(object)

	return nil
end

local function GetMatchingCleanupCallback(object : any, cleanupMethodName : string?) : ((() -> nil) | ((object : any) -> nil))
	local ThisType = typeof(object)

	if ThisType == "function" then
		return object
	end

	if ThisType == "thread" then
		return CancelThread
	end

	if ThisType == "Instance" then
		return DestroyInstance
	end

	if ThisType == "RBXScriptConnection" then
		return DisconnectConnection
	end

	if ThisType == "table" then
		if cleanupMethodName then
			return object[cleanupMethodName] :: (object : any) -> nil
		end

		for _, genericCleanupName in TABLE_CLEANUP_METHODS do
			if typeof(object[genericCleanupName]) == "function" then
				return object[genericCleanupName] :: (object : any) -> nil
			end

			if typeof(object[genericCleanupName:lower()]) == "function" then
				return object[genericCleanupName:lower()] :: (object : any) -> nil
			end
		end
	end

	error(`No cleanup function found for object: {object}`)
end

local function AssertPromiseValidity(object : any)
	local IsSuccess = pcall(function()
		Typer.TupleAssertion("table", "function", "function", "function")(object, object.getStatus, object.finally, object.cancel)
	end)

	if not IsSuccess then
		error(`Expected object ({object}) to be a promise`)
	end
end

--[=[
	Creates a new bucket instance.

	```lua
	local BucketInstance = Bucket.new()

	BucketInstance:Add(...)
	BucketInstance:Remove(...)
	BucketInstance:Destroy()
	```

	@return Bucket
]=]

function Bucket.new() : Bucket
	local self = setmetatable({}, Bucket) :: Bucket

	self.CleanupQueue = {}
	self.IsCleaning = false

	return self
end

--[=[
	Adds userdata or an instance to the bucket. Supported types include: Instance, RBXScriptConnection, function, thread, or table.

	```lua
	local BucketInstance = Bucket.new()

	BucketInstance:Add(workspace.Baseplate)

	BucketInstance:Add(RunService.RenderStepped:Connect(function()
		-- ...
	end))

	BucketInstance:Add(function()
		-- ...
	end)
	```

	@param object any -- The object to be cleaned up
	@param cleanupMethodName string? -- If you're passing a table, this is an optional setting to choose the cleanup function name (defaults to Destroy or Disconnect)
	@return any -- The object you inputted
]=]

function Bucket.Add(self : Bucket, object : any, cleanupMethodName : string?)
	if self.IsCleaning then
		error("Cannot add an object to bucket during cleanup")
	end

	self.CleanupQueue[object] = GetMatchingCleanupCallback(object, cleanupMethodName)

	return object
end

--[=[
	Adds a promise to the bucket. Will return the promise, meaning it can be chained.

	```lua
	-- local MyPromise = ...

	local BucketInstance = Bucket.new()

	BucketInstance:AddPromise(MyPromise)
	```

	@param object Promise -- The promise to be cleaned up
	@return Promise -- The same promise that was inputted
]=]

function Bucket.AddPromise(self : Bucket, object : any)
	if self.IsCleaning then
		error("Cannot add a promise to bucket during cleanup")
	end

	AssertPromiseValidity(object)

	if object:getStatus() == "Started" then
		object:finally(function()
			if self.IsCleaning then
				return
			end

			self.CleanupQueue[object] = nil
		end)

		self:Add(object)
	end

	return object
end

--[=[
	Tells the Bucket to destroy itself when the inputted instance is destroyed or parented to nil.

	```lua
	local BucketInstance = Bucket.new()

	BucketInstance:AttachToInstance(PartInstance)
	```

	@param object Instance -- The instance to track
]=]

function Bucket.AttachToInstance(self : Bucket, object : Instance)
	if self.IsCleaning then
		error("Can't attach to instance when cleaning")
	end

	if not object:IsDescendantOf(game) then
		error("Can't attach to already destroyed instance")
	end

	local Connection = object.Destroying:Once(function()
		self:Destroy()
	end)

	self:Add(Connection)

	return Connection
end

--[=[
	Creates another Bucket and adds it to this (the parent) one.

	```lua
	local BucketInstance = Bucket.new()

	local SubBucketInstance = BucketInstance:Extend()
	```

	@return Bucket -- The sub-Bucket
]=]

function Bucket.Extend(self : Bucket)
	if self.IsCleaning then
		error("Can't extend bucket when cleaning")
	end

	local SubBucket = Bucket.new()

	self:Add(SubBucket)

	return SubBucket
end

--[=[
	Removes an object from Bucket's cleanup.

	```lua
	local BucketInstance = Bucket.new()

	BucketInstance:Add(Value)
	BucketInstance:Remove(Value) -- No longer cleaned up
	```

	@param object any -- The object to be removed from cleanup
]=]

function Bucket.Remove(self : Bucket, object : any)
	if self.IsCleaning then
		error("Can't remove object when cleaning")
	end

	self.CleanupQueue[object] = nil
end

--[=[
	Returns a function that, when called, destroys the Bucket.

	```lua
	local BucketInstance = Bucket.new()

	local Destroy = BucketInstance:GetWrappedDestroy()

	Destroy()
	```

	@return () -> nil
]=]

function Bucket.GetWrappedDestroy(self : Bucket)
	return function()
		self:Destroy()
	end
end

--[=[
	Destroys the Bucket, cleaning up all objects and promises inside of it.

	```lua
	local BucketInstance = Bucket.new()

	-- Add stuff...

	BucketInstance:Destroy()
	```
]=]

function Bucket.Destroy(self : Bucket)
	if not self.CleanupQueue or self.IsCleaning then
		return
	end

	self.IsCleaning = true

	for object : any, cleanupCallback : (any) -> nil in self.CleanupQueue do
		-- Engine cleanups never yield, so they run in place instead of costing a thread each.
		if cleanupCallback == DestroyInstance or cleanupCallback == DisconnectConnection then
			local IsSuccess, ErrorMessage = pcall(cleanupCallback, object)

			if not IsSuccess then
				task.spawn(error, ErrorMessage, 0)
			end
		else
			task.spawn(cleanupCallback, object)
		end

		self.CleanupQueue[object] = nil
	end

	table.clear(self)
end

return Bucket
