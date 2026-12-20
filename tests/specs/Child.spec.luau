local Child = require("@pkg/Child")

local function CreateTree() : (Instance, Instance)
	local Root = Instance.new("Folder")
	local Middle = Instance.new("Folder")
	local Leaf = Instance.new("Part")

	Middle.Name = "Middle"
	Middle.Parent = Root

	Leaf.Name = "Leaf"
	Leaf.Parent = Middle

	return Root, Leaf
end

describe("FromPathOptional", function()
	it("finds a nested child", function()
		local Root, Leaf = CreateTree()

		expect(Child.FromPathOptional(Root, {"Middle", "Leaf"})).toBe(Leaf)
	end)

	it("returns nil when any part of the path is missing", function()
		local Root = CreateTree()

		expect(Child.FromPathOptional(Root, {"Missing", "Leaf"})).toBeNil()
		expect(Child.FromPathOptional(Root, {"Middle", "Missing"})).toBeNil()
	end)
end)

describe("FromPathAsync", function()
	it("finds a child that already exists", function()
		local Root, Leaf = CreateTree()

		expect(Child.FromPathAsync(Root, {"Middle", "Leaf"})).toBe(Leaf)
	end)

	it("waits for a child that is added later", function()
		local Root = CreateTree()
		local Late = Instance.new("Part")
		Late.Name = "Late"

		task.delay(0.05, function()
			Late.Parent = Root.Middle
		end)

		expect(Child.FromPathAsync(Root, {"Middle", "Late"}, 1)).toBe(Late)
	end)

	it("returns nil once the timeout passes", function()
		local Root = CreateTree()

		expect(Child.FromPathAsync(Root, {"Middle", "Missing"}, 0.05)).toBeNil()
	end)

	it("returns nil right away without a time budget", function()
		local Root = CreateTree()

		expect(Child.FromPathAsync(Root, {"Middle", "Leaf"}, 0)).toBeNil()
	end)
end)
