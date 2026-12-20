local Optional = require("@pkg/Optional")

local function CreateModule(source : string) : ModuleScript
	local Module = Instance.new("ModuleScript")
	Module.Source = source

	return Module
end

it("returns what a ModuleScript returns", function()
	expect(Optional.Get(CreateModule("return 5"))).toBe(5)
end)

it("returns nil when the module errors", function()
	expect(Optional.Get(CreateModule("error('Broken')"))).toBeNil()
end)

it("requires string paths", function()
	expect(Optional.Get("@pkg/Symbol")).toBe(require("@pkg/Symbol"))
end)

it("returns nil for a path that does not exist", function()
	expect(Optional.Get("@pkg/Missing")).toBeNil()
end)
