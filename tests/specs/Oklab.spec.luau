local Oklab = require("@pkg/Oklab")

it("converts white and black", function()
	expect(Oklab.ToOklab(Color3.new(1, 1, 1))).toBeCloseTo(Vector3.new(1, 0, 0), 1e-3)
	expect(Oklab.ToOklab(Color3.new(0, 0, 0))).toBeCloseTo(Vector3.new(0, 0, 0))
end)

it("matches the published value for pure red", function()
	expect(Oklab.ToOklab(Color3.new(1, 0, 0))).toBeCloseTo(Vector3.new(0.6279, 0.2249, 0.1258), 1e-3)
end)

it("converts back to the same color", function()
	local Color = Color3.new(0.2, 0.6, 0.9)

	expect(Oklab.FromOklab(Oklab.ToOklab(Color))).toBeCloseTo(Color)
end)

it("clamps channels unless told not to", function()
	local OutOfRange = Vector3.new(1.2, 0, 0)

	expect(Oklab.FromOklab(OutOfRange).R).toBe(1)
	expect(Oklab.FromOklab(OutOfRange, true).R > 1).toBe(true)
end)
