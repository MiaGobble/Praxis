-- Author: iGottic
-- Based on UnpackType and PackType from Elttob

--[=[
	@class ValuePacker

	Unpacks and packs values of various types into a table of numbers. This is useful for storing values in a format that can be easily serialized or transmitted.
]=]

local ValuePacker = {}

-- Types
type UnpackedValue = {[number] : number}

-- Imports
local Oklab = require("@pkg/Oklab") -- We use Oklab color space to make animating colors look more natural

-- Variables
local Converter : {[string] : {Pack : (unpackedValue : UnpackedValue) -> any, Unpack : (value : any) -> UnpackedValue}} = {}

local function PackNumber(unpackedValue : UnpackedValue)
	return unpackedValue[1]
end

local function UnpackNumber(value : number)
	return {value,}
end

local function PackCFrame(unpackedValue : UnpackedValue)
	return CFrame.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]) *
		CFrame.fromAxisAngle(Vector3.new(unpackedValue[4], unpackedValue[5], unpackedValue[6]).Unit, unpackedValue[7])
end

local function UnpackCFrame(value : CFrame)
	local Axis, Angle = value:ToAxisAngle()

	return {value.X, value.Y, value.Z, Axis.X, Axis.Y, Axis.Z, Angle,}
end

local function PackColor3(unpackedValue : UnpackedValue)
	return Oklab.FromOklab(Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]), false)
end

local function UnpackColor3(value : Color3)
	local Lab = Oklab.ToOklab(value)

	return {Lab.X, Lab.Y, Lab.Z,}
end

local function PackColorSequenceKeypoint(unpackedValue : UnpackedValue)
	return ColorSequenceKeypoint.new(unpackedValue[4], Oklab.FromOklab(Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]), false))
end

local function UnpackColorSequenceKeypoint(value : ColorSequenceKeypoint)
	local Lab = Oklab.ToOklab(value.Value)

	return {Lab.X, Lab.Y, Lab.Z, value.Time,}
end

local function PackDateTime(unpackedValue : UnpackedValue)
	return DateTime.fromUnixTimestampMillis(unpackedValue[1])
end

local function UnpackDateTime(value : DateTime)
	return {value.UnixTimestampMillis,}
end

local function PackNumberRange(unpackedValue : UnpackedValue)
	return NumberRange.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackNumberRange(value : NumberRange)
	return {value.Min, value.Max,}
end

local function PackNumberSequenceKeypoint(unpackedValue : UnpackedValue)
	return NumberSequenceKeypoint.new(unpackedValue[2], unpackedValue[1], unpackedValue[3])
end

local function UnpackNumberSequenceKeypoint(value : NumberSequenceKeypoint)
	return {value.Value, value.Time, value.Envelope,}
end

local function PackPhysicalProperties(unpackedValue : UnpackedValue)
	return PhysicalProperties.new(unpackedValue[1], unpackedValue[2], unpackedValue[3], unpackedValue[4], unpackedValue[5])
end

local function UnpackPhysicalProperties(value : PhysicalProperties)
	return {value.Density, value.Friction, value.Elasticity, value.FrictionWeight, value.ElasticityWeight,}
end

local function PackRay(unpackedValue : UnpackedValue)
	return Ray.new(
		Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]),
		Vector3.new(unpackedValue[4], unpackedValue[5], unpackedValue[6])
	)
end

local function UnpackRay(value : Ray)
	return {value.Origin.X, value.Origin.Y, value.Origin.Z, value.Direction.X, value.Direction.Y, value.Direction.Z,}
end

local function PackRect(unpackedValue : UnpackedValue)
	return Rect.new(unpackedValue[1], unpackedValue[2], unpackedValue[3], unpackedValue[4])
end

local function UnpackRect(value : Rect)
	return {value.Min.X, value.Min.Y, value.Max.X, value.Max.Y,}
end

local function PackRegion3(unpackedValue : UnpackedValue)
	local Position = Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3])
	local HalfSize = Vector3.new(unpackedValue[4] / 2, unpackedValue[5] / 2, unpackedValue[6] / 2)

	return Region3.new(Position - HalfSize, Position + HalfSize)
end

local function UnpackRegion3(value : Region3)
	return {value.CFrame.X, value.CFrame.Y, value.CFrame.Z, value.Size.X, value.Size.Y, value.Size.Z,}
end

local function PackRegion3int16(unpackedValue : UnpackedValue)
	return Region3int16.new(
		Vector3int16.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]),
		Vector3int16.new(unpackedValue[4], unpackedValue[5], unpackedValue[6])
	)
end

local function UnpackRegion3int16(value : Region3int16)
	return {value.Min.X, value.Min.Y, value.Min.Z, value.Max.X, value.Max.Y, value.Max.Z,}
end

local function PackUDim(unpackedValue : UnpackedValue)
	return UDim.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackUDim(value : UDim)
	return {value.Scale, value.Offset,}
end

local function PackUDim2(unpackedValue : UnpackedValue)
	return UDim2.new(unpackedValue[1], unpackedValue[2], unpackedValue[3], unpackedValue[4])
end

local function UnpackUDim2(value : UDim2)
	return {value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset,}
end

local function PackVector2(unpackedValue : UnpackedValue)
	return Vector2.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackVector2(value : Vector2)
	return {value.X, value.Y,}
end

local function PackVector2int16(unpackedValue : UnpackedValue)
	return Vector2int16.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackVector2int16(value : Vector2int16)
	return {value.X, value.Y,}
end

local function PackVector3(unpackedValue : UnpackedValue)
	return Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3])
end

local function UnpackVector3(value : Vector3)
	return {value.X, value.Y, value.Z,}
end

local function PackVector3int16(unpackedValue : UnpackedValue)
	return Vector3int16.new(unpackedValue[1], unpackedValue[2], unpackedValue[3])
end

local function UnpackVector3int16(value : Vector3int16)
	return {value.X, value.Y, value.Z,}
end

Converter.number = {
	Pack = PackNumber,
	Unpack = UnpackNumber,
}

Converter.CFrame = {
	Pack = PackCFrame,
	Unpack = UnpackCFrame,
}

Converter.Color3 = {
	Pack = PackColor3,
	Unpack = UnpackColor3,
}

Converter.ColorSequenceKeypoint = {
	Pack = PackColorSequenceKeypoint,
	Unpack = UnpackColorSequenceKeypoint,
}

Converter.DateTime = {
	Pack = PackDateTime,
	Unpack = UnpackDateTime,
}

Converter.NumberRange = {
	Pack = PackNumberRange,
	Unpack = UnpackNumberRange,
}

Converter.NumberSequenceKeypoint = {
	Pack = PackNumberSequenceKeypoint,
	Unpack = UnpackNumberSequenceKeypoint,
}

Converter.PhysicalProperties = {
	Pack = PackPhysicalProperties,
	Unpack = UnpackPhysicalProperties,
}

Converter.Ray = {
	Pack = PackRay,
	Unpack = UnpackRay,
}

Converter.Rect = {
	Pack = PackRect,
	Unpack = UnpackRect,
}

Converter.Region3 = {
	Pack = PackRegion3,
	Unpack = UnpackRegion3,
}

Converter.Region3int16 = {
	Pack = PackRegion3int16,
	Unpack = UnpackRegion3int16,
}

Converter.UDim = {
	Pack = PackUDim,
	Unpack = UnpackUDim,
}

Converter.UDim2 = {
	Pack = PackUDim2,
	Unpack = UnpackUDim2,
}

Converter.Vector2 = {
	Pack = PackVector2,
	Unpack = UnpackVector2,
}

Converter.Vector2int16 = {
	Pack = PackVector2int16,
	Unpack = UnpackVector2int16,
}

Converter.Vector3 = {
	Pack = PackVector3,
	Unpack = UnpackVector3,
}

Converter.Vector3int16 = {
	Pack = PackVector3int16,
	Unpack = UnpackVector3int16,
}

--[=[
	@param value any -- The value to unpack
	@param valueType string -- The type of the value to unpack
	@return UnpackedValue -- The unpacked value as a table of numbers

	Unpacks a value of a given type into a table of numbers. If the type is not supported, returns an empty table.
]=]

function ValuePacker.UnpackValue(value : any, valueType : string) : UnpackedValue
	if Converter[valueType] then
		return Converter[valueType].Unpack(value)
	end

	return {}
end

--[=[
	@param unpackedValue UnpackedValue -- The unpacked value as a table of numbers
	@param valueType string -- The type of the value to pack
	@return any -- The packed value of the specified type

	Packs a table of numbers into a value of a given type. If the type is not supported, returns nil.
]=]

function ValuePacker.PackValue(unpackedValue : UnpackedValue, valueType : string) : any
	if Converter[valueType] then
		return Converter[valueType].Pack(unpackedValue)
	end

	return nil
end

return ValuePacker
