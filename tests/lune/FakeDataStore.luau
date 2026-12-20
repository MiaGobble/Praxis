-- An in-memory GlobalDataStore. Specs read Data directly and set FailuresLeft
-- to make the next calls error, as a throttled DataStore would.

local FakeDataStore = {}
FakeDataStore.__index = FakeDataStore

-- Types
export type FakeDataStore = typeof(setmetatable({} :: {
	Data : {[string] : any},
	FailuresLeft : number,
	Calls : number,
}, FakeDataStore))

local function Call(self : FakeDataStore)
	self.Calls += 1

	if self.FailuresLeft <= 0 then
		return
	end

	self.FailuresLeft -= 1
	error("502: API Services rejected request", 3)
end

function FakeDataStore.new() : FakeDataStore
	return setmetatable({
		Data = {},
		FailuresLeft = 0,
		Calls = 0,
	}, FakeDataStore)
end

function FakeDataStore.GetAsync(self : FakeDataStore, key : string) : any
	Call(self)
	return self.Data[key]
end

function FakeDataStore.SetAsync(self : FakeDataStore, key : string, value : any)
	Call(self)
	self.Data[key] = value
end

function FakeDataStore.UpdateAsync(self : FakeDataStore, key : string, transform : (any) -> any) : any
	Call(self)

	local Value = transform(self.Data[key])
	self.Data[key] = Value

	return Value
end

return FakeDataStore
