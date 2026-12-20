local Bezier = require("@pkg/Bezier")

const CURVE = {Vector3.new(0, 0, 0), Vector3.new(0, 10, 0), Vector3.new(10, 10, 0), Vector3.new(10, 0, 0)}

describe("Lerp", function()
	it("interpolates numbers and vectors", function()
		expect(Bezier.Lerp(0, 10, 0.25)).toBeCloseTo(2.5)
		expect(Bezier.Lerp(Vector3.new(0, 0, 0), Vector3.new(10, 20, 0), 0.5)).toBeCloseTo(Vector3.new(5, 10, 0))
	end)

	it("clamps alpha between 0 and 1", function()
		expect(Bezier.Lerp(0, 10, 2)).toBeCloseTo(10)
		expect(Bezier.Lerp(0, 10, -1)).toBeCloseTo(0)
	end)

	it("errors on mixed or unsupported types", function()
		expect(function()
			Bezier.Lerp(0, Vector3.new(), 0.5)
		end).toThrow("must share one type")

		expect(function()
			Bezier.Lerp("A", "B", 0.5)
		end).toThrow("does not support type string")
	end)
end)

describe("Evaluate", function()
	it("starts and ends on the end points", function()
		expect(Bezier.Evaluate(CURVE, 0)).toBeCloseTo(CURVE[1])
		expect(Bezier.Evaluate(CURVE, 1)).toBeCloseTo(CURVE[4])
	end)

	it("matches the quadratic and cubic formulas", function()
		expect(Bezier.Quadratic(0, 10, 0, 0.5)).toBeCloseTo(5)
		expect(Bezier.Cubic(CURVE[1], CURVE[2], CURVE[3], CURVE[4], 0.5)).toBeCloseTo(Vector3.new(5, 7.5, 0))
	end)

	it("errors with fewer than two points", function()
		expect(function()
			Bezier.Evaluate({0}, 0.5)
		end).toThrow("at least 2 control points")
	end)

	it("errors when points have different types", function()
		expect(function()
			Bezier.Evaluate({0, Vector3.new()}, 0.5)
		end).toThrow("must share one type")
	end)
end)

describe("Tangent", function()
	it("returns a unit direction for vectors", function()
		local Tangent = Bezier.Tangent({Vector3.new(0, 0, 0), Vector3.new(0, 0, 20)}, 0.3)

		expect(Tangent).toBeCloseTo(Vector3.new(0, 0, 1))
	end)

	it("returns the derivative for numbers", function()
		expect(Bezier.Tangent({0, 10}, 0.5)).toBeCloseTo(10)
	end)
end)

describe("Split", function()
	it("splits into two curves that trace the original", function()
		local Left, Right = Bezier.Split(CURVE, 0.5)

		expect(#Left).toBe(4)
		expect(#Right).toBe(4)
		expect(Left[1]).toBeCloseTo(CURVE[1])
		expect(Right[4]).toBeCloseTo(CURVE[4])
		expect(Left[4]).toBeCloseTo(Bezier.Evaluate(CURVE, 0.5))
		expect(Right[1]).toBeCloseTo(Bezier.Evaluate(CURVE, 0.5))
		expect(Bezier.Evaluate(Left, 0.5)).toBeCloseTo(Bezier.Evaluate(CURVE, 0.25))
		expect(Bezier.Evaluate(Right, 0.5)).toBeCloseTo(Bezier.Evaluate(CURVE, 0.75))
	end)
end)

describe("Sample", function()
	it("returns one more point than segments, from start to end", function()
		local Points = Bezier.Sample(CURVE, 4)

		expect(#Points).toBe(5)
		expect(Points[1]).toBeCloseTo(CURVE[1])
		expect(Points[5]).toBeCloseTo(CURVE[4])
	end)

	it("errors with fewer than one segment", function()
		expect(function()
			Bezier.Sample(CURVE, 0)
		end).toThrow("at least 1")
	end)

	it("measures a straight line exactly", function()
		expect(Bezier.ApproximateLength({Vector3.new(0, 0, 0), Vector3.new(3, 4, 0)}, 8)).toBeCloseTo(5)
	end)
end)
