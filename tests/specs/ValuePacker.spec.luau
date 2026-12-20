local ValuePacker = require("@pkg/ValuePacker")

local function RoundTrip(value : any, valueType : string?) : any
	local ValueType = valueType or typeof(value)

	return ValuePacker.PackValue(ValuePacker.UnpackValue(value, ValueType), ValueType)
end

it("unpacks values into numbers", function()
	expect(ValuePacker.UnpackValue(Vector3.new(1, 2, 3), "Vector3")).toEqual({1, 2, 3})
	expect(ValuePacker.UnpackValue(UDim2.new(0.5, 10, 1, -5), "UDim2")).toEqual({0.5, 10, 1, -5})
end)

it("packs exact types back unchanged", function()
	local Values = {
		5,
		Vector2.new(1, 2),
		Vector3.new(1, 2, 3),
		Vector2int16.new(4, 5),
		Vector3int16.new(4, 5, 6),
		UDim.new(0.5, 10),
		UDim2.new(0.5, 10, 1, -5),
		NumberRange.new(1, 4),
		Rect.new(1, 2, 3, 4),
		Ray.new(Vector3.new(1, 2, 3), Vector3.new(0, 0, -1)),
		NumberSequenceKeypoint.new(0.5, 2, 0.1),
		Region3int16.new(Vector3int16.new(0, 0, 0), Vector3int16.new(2, 2, 2)),
	}

	for _, value in Values do
		expect(RoundTrip(value)).toBe(value)
	end
end)

it("packs CFrames back to the same position and rotation", function()
	local Value = CFrame.new(1, 2, 3) * CFrame.fromAxisAngle(Vector3.new(0, 1, 0), 1)
	local Packed = RoundTrip(Value)

	expect(Packed.Position).toBeCloseTo(Value.Position)
	expect(Packed.LookVector).toBeCloseTo(Value.LookVector)
end)

it("packs colors back through Oklab", function()
	local Color = Color3.new(0.2, 0.6, 0.9)

	expect(RoundTrip(Color)).toBeCloseTo(Color)
	expect(RoundTrip(ColorSequenceKeypoint.new(0.5, Color)).Value).toBeCloseTo(Color)
end)

it("packs regions back to the same bounds", function()
	local Region = RoundTrip(Region3.new(Vector3.new(0, 0, 0), Vector3.new(2, 4, 6)))

	expect(Region.CFrame.Position).toBeCloseTo(Vector3.new(1, 2, 3))
	expect(Region.Size).toBeCloseTo(Vector3.new(2, 4, 6))
end)

it("packs physical properties", function()
	local Properties = RoundTrip(PhysicalProperties.new(1, 0.5, 0.25, 2, 3))

	expect(Properties.Density).toBeCloseTo(1)
	expect(Properties.ElasticityWeight).toBeCloseTo(3)
end)

it("packs DateTimes", function()
	local Value = DateTime.fromUnixTimestampMillis(1700000000123)

	expect(RoundTrip(Value, "DateTime").UnixTimestampMillis).toBe(1700000000123)
end)

it("ignores types it does not support", function()
	expect(ValuePacker.UnpackValue("Hello", "string")).toEqual({})
	expect(ValuePacker.PackValue({1}, "string")).toBeNil()
end)
