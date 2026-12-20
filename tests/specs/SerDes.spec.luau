local SerDes = require("@pkg/SerDes")

local function RoundTrip(value : any) : any
	return SerDes.DeserializeFromBuffer(SerDes.SerializeToBuffer(value))
end

it("round-trips primitives", function()
	expect(RoundTrip("Hello")).toBe("Hello")
	expect(RoundTrip(true)).toBe(true)
	expect(RoundTrip(12.5)).toBe(12.5)
	expect(RoundTrip(nil)).toBeNil()
end)

it("round-trips nested tables with any key type", function()
	local Value = {
		Name = "Sword",
		IsEquipped = false,
		[3] = "Three",
		Stats = {Damage = 10, Tags = {"Sharp", "Heavy"}},
	}

	expect(RoundTrip(Value)).toEqual(Value)
end)

it("round-trips Roblox datatypes", function()
	local Value = RoundTrip({
		Position = Vector3.new(1, 2, 3),
		Color = Color3.new(0.2, 0.6, 0.9),
	})

	expect(Value.Position).toBe(Vector3.new(1, 2, 3))
	expect(Value.Color).toBeCloseTo(Color3.new(0.2, 0.6, 0.9))
end)

it("round-trips through a DataStore string", function()
	local Value = {Coins = 50, Inventory = {"Sword"}}
	local Encoded = SerDes.SerializeForDataStore(Value)

	expect(typeof(Encoded)).toBe("string")
	expect(SerDes.DeserializeFromDataStore(Encoded)).toEqual(Value)
end)

it("errors on values it cannot serialize", function()
	expect(function()
		SerDes.SerializeToBuffer(function() end)
	end).toThrow("Unsupported value type")
end)

it("errors on corrupted DataStore strings", function()
	expect(function()
		SerDes.DeserializeFromDataStore("{}")
	end).toThrow("Corrupted datastore payload")

	expect(function()
		SerDes.DeserializeFromDataStore('{"v":1,"b":[300]}')
	end).toThrow("Corrupted byte array")
end)
