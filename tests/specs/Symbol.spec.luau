local Symbol = require("@pkg/Symbol")

it("turns into its name as a string", function()
	local SymbolInstance = Symbol.new("Empty")

	expect(tostring(SymbolInstance)).toBe("Empty")
	expect(Symbol.AsString(SymbolInstance)).toBe("Empty")
end)

it("is unique even when names match", function()
	expect(Symbol.new("Empty") == Symbol.new("Empty")).toBe(false)
end)

it("creates nameless userdata", function()
	local First = Symbol.newNameless()

	expect(typeof(First)).toBe("userdata")
	expect(First == Symbol.newNameless()).toBe(false)
end)
