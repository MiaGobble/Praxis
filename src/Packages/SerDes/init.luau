--[=[
	Serialization and deserialization utilities using ValuePacker with buffer support.

	@class SerDes
]=]

local SerDes = {}

-- Types
type EncodedNode = {
	t : string,
	v : any?,
	vt : string?,
	d : {number}?,
	e : {{k : EncodedNode, v : EncodedNode}}?,
}

-- Constants
const VALUE_PACKER_TYPES : {[string] : boolean} = {
	number = true,
	CFrame = true,
	Color3 = true,
	ColorSequenceKeypoint = true,
	DateTime = true,
	NumberRange = true,
	NumberSequenceKeypoint = true,
	PhysicalProperties = true,
	Ray = true,
	Rect = true,
	Region3 = true,
	Region3int16 = true,
	UDim = true,
	UDim2 = true,
	Vector2 = true,
	Vector2int16 = true,
	Vector3 = true,
	Vector3int16 = true,
}

-- Services
const HttpService = game:GetService("HttpService")

-- Imports
local ValuePacker = require("@pkg/ValuePacker")

local function BufferToByteArray(packedBuffer : buffer) : {number}
	local ByteLength = buffer.len(packedBuffer)
	local Bytes = table.create(ByteLength) :: {number}

	for index = 0, ByteLength - 1 do
		Bytes[index + 1] = buffer.readu8(packedBuffer, index)
	end

	return Bytes
end

local function ByteArrayToBuffer(bytes : {number}) : buffer
	local PackedBuffer = buffer.create(#bytes)

	for index, byte in bytes do
		if type(byte) ~= "number" or byte < 0 or byte > 255 or math.floor(byte) ~= byte then
			error("Corrupted byte array during deserialization")
		end

		buffer.writeu8(PackedBuffer, index - 1, byte)
	end

	return PackedBuffer
end

local function Encode(value : any) : EncodedNode
	if value == nil then
		return {t = "nil"}
	end

	local ValueType = typeof(value)

	if ValueType == "boolean" or ValueType == "string" then
		return {
			t = ValueType,
			v = value,
		}
	end

	if VALUE_PACKER_TYPES[ValueType] then
		return {
			t = "vp",
			vt = ValueType,
			d = ValuePacker.UnpackValue(value, ValueType),
		}
	end

	if ValueType == "table" then
		local Entries = {}

		for key, subValue in value do
			table.insert(Entries, {
				k = Encode(key),
				v = Encode(subValue),
			})
		end

		return {
			t = "table",
			e = Entries,
		}
	end

	error(`Unsupported value type for serialization: {ValueType}`)
end

local function Decode(node : EncodedNode) : any
	if node.t == "nil" then
		return nil
	end

	if node.t == "boolean" or node.t == "string" then
		return node.v
	end

	if node.t == "vp" then
		if not node.vt or not node.d then
			error("Corrupted vp node during deserialization")
		end

		return ValuePacker.PackValue(node.d, node.vt)
	end

	if node.t == "table" then
		local NewTable = {}

		for _, entry in node.e or {} do
			NewTable[Decode(entry.k)] = Decode(entry.v)
		end

		return NewTable
	end

	error(`Unsupported encoded node type during deserialization: {tostring(node.t)}`)
end

--[=[
	Serializes any supported value into a buffer.

	@param value any
	@return buffer
]=]

function SerDes.SerializeToBuffer(value : any) : buffer
	local Encoded = Encode(value)
	local Json = HttpService:JSONEncode(Encoded)

	return buffer.fromstring(Json)
end

--[=[
	Deserializes a value from a buffer.

	@param packedBuffer buffer
	@return any
]=]

function SerDes.DeserializeFromBuffer(packedBuffer : buffer) : any
	local Json = buffer.tostring(packedBuffer)
	local Encoded = HttpService:JSONDecode(Json)

	return Decode(Encoded)
end

--[=[
	Serializes any supported value to a DataStore-safe string.

	@param value any
	@return string
]=]

function SerDes.SerializeForDataStore(value : any) : string
	local PackedBuffer = SerDes.SerializeToBuffer(value)
	local Payload = {
		v = 1,
		b = BufferToByteArray(PackedBuffer),
	}

	return HttpService:JSONEncode(Payload)
end

--[=[
	Deserializes a value from a DataStore-safe string.

	@param encoded string
	@return any
]=]

function SerDes.DeserializeFromDataStore(encoded : string) : any
	local Payload = HttpService:JSONDecode(encoded)

	if type(Payload) ~= "table" or type(Payload.b) ~= "table" then
		error("Corrupted datastore payload during deserialization")
	end

	local PackedBuffer = ByteArrayToBuffer(Payload.b)

	return SerDes.DeserializeFromBuffer(PackedBuffer)
end

return SerDes
