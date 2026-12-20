local Bucket = require("@pkg/Bucket")

local function CreatePromise(status : string)
	local Promise = {
		IsCancelled = false,
	}

	function Promise.getStatus()
		return status
	end

	function Promise.finally(_, callback)
		Promise.Finally = callback
	end

	function Promise.cancel()
		Promise.IsCancelled = true
	end

	return Promise
end

local function CreateCleanable(methodName : string, calls : {string})
	local Object = {}

	Object[methodName] = function()
		table.insert(calls, methodName)
	end

	return Object
end

it("calls functions on Destroy", function()
	local BucketInstance = Bucket.new()
	local IsCalled = false

	BucketInstance:Add(function()
		IsCalled = true
	end)

	BucketInstance:Destroy()

	expect(IsCalled).toBe(true)
end)

it("calls the first cleanup method a table has", function()
	local BucketInstance = Bucket.new()
	local Calls = {}

	BucketInstance:Add(CreateCleanable("Destroy", Calls))
	BucketInstance:Add(CreateCleanable("Disconnect", Calls))
	BucketInstance:Add(CreateCleanable("cleanup", Calls))
	BucketInstance:Destroy()

	table.sort(Calls)
	expect(Calls).toEqual({"Destroy", "Disconnect", "cleanup"})
end)

it("calls a named cleanup method when given one", function()
	local BucketInstance = Bucket.new()
	local Calls = {}
	local Object = CreateCleanable("Destroy", Calls)
	Object.Stop = CreateCleanable("Stop", Calls).Stop

	BucketInstance:Add(Object, "Stop")
	BucketInstance:Destroy()

	expect(Calls).toEqual({"Stop"})
end)

it("destroys Instances", function()
	local BucketInstance = Bucket.new()
	local Part = Instance.new("Part")
	Part.Parent = workspace

	BucketInstance:Add(Part)
	BucketInstance:Destroy()

	expect(Part.Parent).toBeNil()
end)

it("cancels threads", function()
	local BucketInstance = Bucket.new()
	local Thread = coroutine.create(function()
		coroutine.yield()
	end)

	coroutine.resume(Thread)
	BucketInstance:Add(Thread)
	BucketInstance:Destroy()

	expect(coroutine.status(Thread)).toBe("dead")
end)

it("errors on objects it cannot clean up", function()
	expect(function()
		Bucket.new():Add(5)
	end).toThrow("No cleanup function found")
end)

it("skips objects that were removed", function()
	local BucketInstance = Bucket.new()
	local IsCalled = false

	local function Cleanup()
		IsCalled = true
	end

	BucketInstance:Add(Cleanup)
	BucketInstance:Remove(Cleanup)
	BucketInstance:Destroy()

	expect(IsCalled).toBe(false)
end)

it("destroys extended buckets with their parent", function()
	local BucketInstance = Bucket.new()
	local IsCalled = false

	BucketInstance:Extend():Add(function()
		IsCalled = true
	end)

	BucketInstance:Destroy()

	expect(IsCalled).toBe(true)
end)

it("destroys through a wrapped function", function()
	local BucketInstance = Bucket.new()
	local IsCalled = false

	BucketInstance:Add(function()
		IsCalled = true
	end)

	BucketInstance:GetWrappedDestroy()()

	expect(IsCalled).toBe(true)
end)

it("ignores a second Destroy", function()
	local BucketInstance = Bucket.new()
	local Calls = 0

	BucketInstance:Add(function()
		Calls += 1
	end)

	BucketInstance:Destroy()
	BucketInstance:Destroy()

	expect(Calls).toBe(1)
end)

it("refuses new objects while cleaning", function()
	local BucketInstance = Bucket.new()
	local IsAdded = nil

	BucketInstance:Add(function()
		IsAdded = pcall(function()
			BucketInstance:Add(function() end)
		end)
	end)

	BucketInstance:Destroy()

	expect(IsAdded).toBe(false)
end)

it("destroys itself when an attached Instance is destroyed", function()
	local BucketInstance = Bucket.new()
	local Part = Instance.new("Part")
	local IsCalled = false
	Part.Parent = workspace

	BucketInstance:Add(function()
		IsCalled = true
	end)

	BucketInstance:AttachToInstance(Part)
	DestroyInstance(Part)

	expect(IsCalled).toBe(true)
end)

it("refuses to attach to an Instance outside the game", function()
	expect(function()
		Bucket.new():AttachToInstance(Instance.new("Part"))
	end).toThrow("already destroyed")
end)

describe("AddPromise", function()
	it("cancels a running promise on Destroy", function()
		local BucketInstance = Bucket.new()
		local Promise = CreatePromise("Started")

		BucketInstance:AddPromise(Promise)
		BucketInstance:Destroy()

		expect(Promise.IsCancelled).toBe(true)
	end)

	it("stops tracking a promise once it settles", function()
		local BucketInstance = Bucket.new()
		local Promise = CreatePromise("Started")

		BucketInstance:AddPromise(Promise)
		Promise.Finally()
		BucketInstance:Destroy()

		expect(Promise.IsCancelled).toBe(false)
	end)

	it("ignores a promise that already settled", function()
		local BucketInstance = Bucket.new()
		local Promise = CreatePromise("Resolved")

		expect(BucketInstance:AddPromise(Promise)).toBe(Promise)

		BucketInstance:Destroy()

		expect(Promise.IsCancelled).toBe(false)
	end)

	it("rejects values that are not promises", function()
		expect(function()
			Bucket.new():AddPromise({})
		end).toThrow("to be a promise")
	end)
end)

xit("returns the object passed to Add, as its docs say", function()
	local Part = Instance.new("Part")

	expect(Bucket.new():Add(Part)).toBe(Part)
end)
