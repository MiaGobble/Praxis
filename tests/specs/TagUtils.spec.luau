local TagUtils = require("@pkg/TagUtils")

local function CreatePart() : Part
	local Part = Instance.new("Part")
	Part.Parent = workspace

	return Part
end

it("calls back for instances that already have the tag", function()
	local Part = CreatePart()
	local Added = {}

	AddTag(Part, "Existing")

	TagUtils.OnInstanceAdded("Existing", function(instance)
		table.insert(Added, instance)
	end)

	expect(Added).toEqual({Part})
end)

it("calls back for instances tagged later", function()
	local Part = CreatePart()
	local Added = {}

	TagUtils.OnInstanceAdded("Later", function(instance)
		table.insert(Added, instance)
	end)

	AddTag(Part, "Later")

	expect(Added).toEqual({Part})
end)

it("calls back when the tag is removed", function()
	local Part = CreatePart()
	local Removed = nil

	AddTag(Part, "Removed")

	TagUtils.OnInstanceRemoved("Removed", function(instance)
		Removed = instance
	end)

	RemoveTag(Part, "Removed")

	expect(Removed).toBe(Part)
end)

it("stops calling back once disconnected", function()
	local Calls = 0

	local Connection = TagUtils.OnInstanceAdded("Disconnected", function()
		Calls += 1
	end)

	Connection:Disconnect()
	AddTag(CreatePart(), "Disconnected")

	expect(Calls).toBe(0)
end)
