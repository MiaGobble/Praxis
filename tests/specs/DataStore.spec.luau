local DataStore = require("@pkg/DataStore")

const TEMPLATE = {Coins = 0, Settings = {Music = true, Volume = 1}}

local function CreateStore(name : string, maxRetries : number?) : any
	return DataStore.CreateStore({
		Name = name,
		Template = TEMPLATE,
		MaxRetries = maxRetries,
		RetryDelaySeconds = 0,
	})
end

local function FakeStoreOf(name : string) : any
	return game:GetService("DataStoreService"):GetDataStore(name)
end

describe("CreateStore", function()
	it("rejects configs without a name or template", function()
		expect(function()
			DataStore.CreateStore({Template = {}} :: any)
		end).toThrow("requires Name")

		expect(function()
			DataStore.CreateStore({Name = "Store"} :: any)
		end).toThrow("requires Template")
	end)

	it("keeps its own copy of the template", function()
		local Template = {Coins = 0}
		local Store = DataStore.CreateStore({Name = "Copy", Template = Template})

		Template.Coins = 100

		expect(Store.Template.Coins).toBe(0)
	end)
end)

describe("Reconcile", function()
	it("fills missing keys from the template, deeply", function()
		local Reconciled = DataStore.Reconcile(TEMPLATE, {Coins = 5, Settings = {Music = false}})

		expect(Reconciled).toEqual({Coins = 5, Settings = {Music = false, Volume = 1}})
	end)

	it("returns a copy of the template for missing data", function()
		local Reconciled = DataStore.Reconcile(TEMPLATE, nil)
		Reconciled.Settings.Volume = 0

		expect(TEMPLATE.Settings.Volume).toBe(1)
	end)

	it("rejects data that is not a table", function()
		expect(function()
			DataStore.Reconcile(TEMPLATE, 5 :: any)
		end).toThrow("to be a table or nil")
	end)
end)

describe("Load and Save", function()
	it("loads the template for a new key", function()
		expect(DataStore.Load(CreateStore("New"), "Player1")).toEqual(TEMPLATE)
	end)

	it("saves a serialized string and loads it back reconciled", function()
		local Store = CreateStore("SaveLoad")

		DataStore.Save(Store, "Player1", {Coins = 50})

		expect(typeof(FakeStoreOf("SaveLoad").Data.Player1)).toBe("string")
		expect(DataStore.Load(Store, "Player1")).toEqual({Coins = 50, Settings = {Music = true, Volume = 1}})
	end)

	it("errors on stored values that are not serialized strings", function()
		local Store = CreateStore("Raw")
		FakeStoreOf("Raw").Data.Player1 = {Coins = 5}

		expect(function()
			DataStore.Load(Store, "Player1")
		end).toThrow("must be a serialized string")
	end)
end)

describe("Update", function()
	it("transforms the stored data and returns the result", function()
		local Store = CreateStore("Update")
		DataStore.Save(Store, "Player1", {Coins = 10})

		local Updated = DataStore.Update(Store, "Player1", function(data)
			data.Coins += 5
			return data
		end)

		expect(Updated.Coins).toBe(15)
		expect(DataStore.Load(Store, "Player1").Coins).toBe(15)
	end)

	it("errors when the transform does not return a table", function()
		expect(function()
			DataStore.Update(CreateStore("BadTransform"), "Player1", function()
				return nil :: any
			end)
		end).toThrow("must return a table")
	end)
end)

describe("Retries", function()
	it("retries failed requests", function()
		local Store = CreateStore("Flaky", 3)
		FakeStoreOf("Flaky").FailuresLeft = 2

		DataStore.Save(Store, "Player1", {Coins = 1})

		expect(FakeStoreOf("Flaky").Calls).toBe(3)
	end)

	it("errors after running out of attempts", function()
		local Store = CreateStore("Down", 3)
		FakeStoreOf("Down").FailuresLeft = 3

		expect(function()
			DataStore.Load(Store, "Player1")
		end).toThrow("failed after 3 attempts")
	end)
end)

it("is empty on the client", function()
	local Client = CreateClient(AddPlayer(1))

	expect(next(Client.require("@pkg/DataStore"))).toBeNil()
end)
