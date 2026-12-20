local Typer = require("@pkg/Typer")

local function Join(foo : number, bar : string) : string
	return `{foo} and {bar}`
end

describe("Cast", function()
	it("returns the value when its type is allowed", function()
		expect(Typer.Cast("Hello")("number", "string")).toBe("Hello")
	end)

	it("errors when its type is not allowed", function()
		expect(function()
			Typer.Cast("Hello")("table")
		end).toThrow("instead got a string")
	end)
end)

describe("CastEq", function()
	it("compares values of the same type", function()
		expect(Typer.CastEq(1, 2)).toBe(false)
		expect(Typer.CastEq("Foo", "Foo")).toBe(true)
	end)

	it("errors on values of different types", function()
		expect(function()
			Typer.CastEq(1, "Foo")
		end).toThrow("compare a number to a string")
	end)
end)

describe("TupleAssertion", function()
	it("passes matching arguments", function()
		Typer.TupleAssertion("number", "boolean", "string")(1, true, "Alo")
	end)

	it("names the first argument that does not match", function()
		expect(function()
			Typer.TupleAssertion("number", "table")(1, 2)
		end).toThrow("Tuple #2")
	end)
end)

describe("Expect", function()
	it("calls AndIfSo when the types match", function()
		local Result = nil

		Typer.Expect(1, 2).ToBe("number", "number").AndIfNot(function()
			Result = "Not"
		end).AndIfSo(function()
			Result = "So"
		end)

		expect(Result).toBe("So")
	end)

	it("calls AndIfNot when the types do not match", function()
		local Result = nil

		Typer.Expect(true).ToBe("number").AndIfNot(function()
			Result = "Not"
		end).AndIfSo(function()
			Result = "So"
		end)

		expect(Result).toBe("Not")
	end)
end)

describe("Static", function()
	it("checks parameter and return types", function()
		local Asserted = Typer.Static(Join).WithParameterTypes("number", "string").WithReturnTypes("string").Asserted()

		expect(Asserted(10, "Hello")).toBe("10 and Hello")

		expect(function()
			Asserted({}, true)
		end).toThrow("does not match type")
	end)

	it("errors when the function returns the wrong types", function()
		local Asserted = Typer.Static(Join).WithParameterTypes("number", "string").WithReturnTypes("number").Asserted()

		expect(function()
			Asserted(10, "Hello")
		end).toThrow("expecting return Types")
	end)

	xit("returns a function when only parameter types are set", function()
		local Asserted = Typer.Static(Join).WithParameterTypes("number", "string").Asserted()

		expect(Asserted).toBeTruthy()
	end)
end)

describe("Env", function()
	it("stores values and refuses to change them", function()
		local Environment = Typer.Env()
		Environment.Foo = 5

		expect(Environment.Foo).toBe(5)

		expect(function()
			Environment.Foo = 10
		end).toThrow("modify an immutable Value")
	end)

	it("warns when reading a value that does not exist", function()
		local Environment = Typer.Env()

		expect(Environment.Missing).toBeNil()
		expect(TakeWarns()[1]).toContain("Missing")
	end)

	it("forgets values with DumpValue and DumpAll", function()
		local Environment = Typer.Env()
		Environment.Foo = 5
		Environment.Bar = 10

		Environment("DumpValue", "Foo")
		Environment.Foo = 6

		expect(Environment.Foo).toBe(6)

		Environment("DumpAll")
		Environment.Bar = 11

		expect(Environment.Bar).toBe(11)
	end)

	xit("stores false like any other value", function()
		local Environment = Typer.Env()
		Environment.IsEnabled = false

		expect(Environment.IsEnabled).toBe(false)
		expect(#TakeWarns()).toBe(0)

		expect(function()
			Environment.IsEnabled = true
		end).toThrow("modify an immutable Value")
	end)
end)
