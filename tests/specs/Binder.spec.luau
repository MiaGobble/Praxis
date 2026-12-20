local Binder = require("@pkg/Binder")

local Door = {}
Door.__index = Door

function Door.new(instance : Instance)
	return setmetatable({Instance = instance, IsDestroyed = false}, Door)
end

function Door.Destroy(self)
	self.IsDestroyed = true
end

local function CreatePart(tag : string?) : Part
	local Part = Instance.new("Part")
	Part.Parent = workspace

	if tag then
		AddTag(Part, tag)
	end

	return Part
end

it("binds instances that already have the tag", function()
	local Part = CreatePart("Door")
	local DoorBinder = Binder.new("Door", Door)

	expect(DoorBinder:Get(Part).Instance).toBe(Part)
end)

it("binds instances tagged later and fires Bound", function()
	local DoorBinder = Binder.new("Door", Door)
	local Bound = nil

	DoorBinder.Bound:Connect(function(instance, object)
		Bound = {instance, object}
	end)

	local Part = CreatePart("Door")

	expect(Bound[1]).toBe(Part)
	expect(Bound[2]).toBe(DoorBinder:Get(Part))
end)

it("destroys the object and fires Unbound when the tag is removed", function()
	local Part = CreatePart("Door")
	local DoorBinder = Binder.new("Door", Door)
	local Object = DoorBinder:Get(Part)
	local Unbound = nil

	DoorBinder.Unbound:Connect(function(instance)
		Unbound = instance
	end)

	RemoveTag(Part, "Door")

	expect(DoorBinder:Get(Part)).toBeNil()
	expect(Object.IsDestroyed).toBe(true)
	expect(Unbound).toBe(Part)
end)

it("binds an instance only once", function()
	local Part = CreatePart()
	local DoorBinder = Binder.new("Door", Door)

	expect(DoorBinder:Bind(Part)).toBe(DoorBinder:Bind(Part))
end)

it("returns a copy of every bound object", function()
	local First, Second = CreatePart("Door"), CreatePart("Door")
	local DoorBinder = Binder.new("Door", Door)

	local All = DoorBinder:GetAll()
	All[First] = nil

	expect(All[Second]).toBe(DoorBinder:Get(Second))
	expect(DoorBinder:Get(First)).toBeTruthy()
end)

it("unbinds everything and stops listening on Stop", function()
	local Part = CreatePart("Door")
	local DoorBinder = Binder.new("Door", Door)
	local Object = DoorBinder:Get(Part)

	DoorBinder:Stop()

	expect(Object.IsDestroyed).toBe(true)
	expect(DoorBinder:Get(CreatePart("Door"))).toBeNil()
end)

it("binds tagged instances again on Start", function()
	local Part = CreatePart("Door")
	local DoorBinder = Binder.new("Door", Door)

	DoorBinder:Stop()
	DoorBinder:Start()

	expect(DoorBinder:Get(Part)).toBeTruthy()
end)

it("destroys every object on Destroy", function()
	local Part = CreatePart("Door")
	local DoorBinder = Binder.new("Door", Door)
	local Object = DoorBinder:Get(Part)

	DoorBinder:Destroy()

	expect(Object.IsDestroyed).toBe(true)
	expect(next(DoorBinder)).toBeNil()
end)
