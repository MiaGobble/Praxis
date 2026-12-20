local Iter = require("@pkg/Iter")

local function IsEven(value : number) : boolean
	return value % 2 == 0
end

local function Double(value : number) : number
	return value * 2
end

local function Add(accumulated : number, value : number) : number
	return accumulated + value
end

describe("Constructors", function()
	it("iterates the values and keys of a table", function()
		expect(Iter.fromValues({1, 2, 3}):Collect()).toEqual({1, 2, 3})

		local Keys = Iter.fromKeys({A = 1, B = 2}):Collect()
		table.sort(Keys)

		expect(Keys).toEqual({"A", "B"})
	end)

	it("creates an empty iterator", function()
		expect(Iter.empty().Next()).toBeNil()
	end)

	it("counts up from after the start with iota", function()
		expect(Iter.iota(0, 1):Take(3):Collect()).toEqual({1, 2, 3})
		expect(Iter.iota(10, -5):Take(2):Collect()).toEqual({5, 0})
	end)

	it("works in a generic for loop", function()
		local Values = {}

		for value in Iter.fromValues({"A", "B"}) do
			table.insert(Values, value)
		end

		expect(Values).toEqual({"A", "B"})
	end)
end)

describe("Adapters", function()
	it("maps and filters", function()
		expect(Iter.fromValues({1, 2, 3}):Map(Double):Collect()).toEqual({2, 4, 6})
		expect(Iter.fromValues({1, 2, 3, 4}):Filter(IsEven):Collect()).toEqual({2, 4})
	end)

	it("takes up to a count", function()
		expect(Iter.fromValues({1, 2, 3}):Take(2):Collect()).toEqual({1, 2})
		expect(Iter.fromValues({1}):Take(5):Collect()).toEqual({1})
	end)

	it("zips until either side runs out", function()
		local Zipped = Iter.fromValues({1, 2, 3}):Zip(Iter.fromValues({"A", "B"})):Collect()

		expect(Zipped).toEqual({{First = 1, Second = "A"}, {First = 2, Second = "B"}})
	end)

	it("enumerates from 1", function()
		local Enumerated = Iter.fromValues({"A", "B"}):Enumerate():Collect()

		expect(Enumerated).toEqual({{First = 1, Second = "A"}, {First = 2, Second = "B"}})
	end)
end)

describe("Consumers", function()
	it("folds and reduces", function()
		expect(Iter.fromValues({1, 2, 3}):Fold(10, Add)).toBe(16)
		expect(Iter.iota(0, 1):Take(10):Reduce(Add)).toBe(55)
		expect(Iter.empty():Reduce(Add)).toBeNil()
	end)

	it("visits every value with ForEach and Drain", function()
		local Visited = {}

		Iter.fromValues({1, 2}):ForEach(function(value)
			table.insert(Visited, value)
		end)

		expect(Visited).toEqual({1, 2})

		local Drained = 0

		Iter.fromValues({1, 2}):Map(function(value)
			Drained += 1
			return value
		end):Drain()

		expect(Drained).toBe(2)
	end)

	xit("stays finished once a table iterator runs out", function()
		local Values = Iter.fromValues({1, 2})
		Values:Drain()

		expect(Values.Next()).toBeNil()
	end)

	it("checks predicates with Any and All", function()
		expect(Iter.fromValues({1, 2}):Any(IsEven)).toBe(true)
		expect(Iter.fromValues({1, 3}):Any(IsEven)).toBe(false)
		expect(Iter.fromValues({2, 4}):All(IsEven)).toBe(true)
		expect(Iter.fromValues({2, 3}):All(IsEven)).toBe(false)
		expect(Iter.empty():Any(IsEven)).toBe(false)
	end)

	it("finds a value and its position", function()
		expect(Iter.fromValues({1, 3, 4, 6}):Find(IsEven)).toBe(4)
		expect(Iter.fromValues({1, 3, 4, 6}):Position(IsEven)).toBe(3)
		expect(Iter.fromValues({1, 3}):Position(IsEven)).toBeNil()
	end)

	it("counts", function()
		expect(Iter.fromValues({1, 2, 3}):Count()).toBe(3)
	end)

	it("unzips pairs", function()
		local Numbers, Letters = Iter.fromValues({1, 2}):Zip(Iter.fromValues({"A", "B"})):Unzip()

		expect(Numbers).toEqual({1, 2})
		expect(Letters).toEqual({"A", "B"})
	end)
end)
