local Select = require("@pkg/Select")

it("selects the value at an index", function()
	expect(Select.Only(2, "A", "B", "C")).toBe("B")
	expect(Select.Only(2, nil, "B")).toBe("B")
	expect(Select.Only(4, "A")).toBeNil()
end)

it("selects the first value", function()
	expect(Select.First(("Hello World"):gsub("Hello", "World"))).toBe("World World")
end)

it("selects the last value", function()
	expect(Select.Last(1, 2, 3)).toBe(3)
end)

it("selects a random value from the arguments", function()
	for _ = 1, 20 do
		local Value = Select.Random(1, 2, 3)

		expect(Value == 1 or Value == 2 or Value == 3).toBe(true)
	end
end)

xit("selects a trailing nil as the last value", function()
	expect(Select.Last(1, nil)).toBeNil()
end)
