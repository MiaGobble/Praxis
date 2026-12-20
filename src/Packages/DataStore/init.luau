--[=[
	DataStore wrapper with serialized table saves and reconciliation support.

	@class DataStore
]=]

local DataStore = {}

-- Types
export type SaveTable = {[any] : any}

export type Config = {
	Name : string,
	Scope : string?,
	Template : SaveTable,
	MaxRetries : number?,
	RetryDelaySeconds : number?,
}

export type StoreHandle = Config & {
	Store : GlobalDataStore,
}

-- Constants
const DEFAULT_MAX_RETRIES = 5
const DEFAULT_RETRY_DELAY_SECONDS = 1

-- Services
const RunService = game:GetService("RunService")
const DataStoreService = game:GetService("DataStoreService")

-- Imports
local SerDes = require("@pkg/SerDes")

if RunService:IsClient() then
	-- Note: Returns an empty table at this point, but we should not return a new empty table literal as the type solver
	-- won't be able to figure out the types.
	return DataStore
end

local function Retry(operationName : string, callback : () -> any, maxRetries : number?, retryDelaySeconds : number?)
	local Attempts = maxRetries or DEFAULT_MAX_RETRIES
	local Delay = retryDelaySeconds or DEFAULT_RETRY_DELAY_SECONDS
	local LastError = nil

	for attempt = 1, Attempts do
		local IsSuccess, ResultOrError = pcall(callback)

		if IsSuccess then
			return ResultOrError
		end

		LastError = ResultOrError

		if attempt < Attempts then
			task.wait(Delay)
		end
	end

	error(`DataStore {operationName} failed after {Attempts} attempts: {tostring(LastError)}`)
end

local function DeepClone(value : any) : any
	if type(value) ~= "table" then
		return value
	end

	local NewTable = {}

	for key, subValue in value do
		NewTable[DeepClone(key)] = DeepClone(subValue)
	end

	return NewTable
end

local function ReconcileInto(template : SaveTable, existing : SaveTable) : SaveTable
	local Result = DeepClone(existing)

	for key, templateValue in template do
		local ExistingValue = Result[key]

		if ExistingValue == nil then
			Result[key] = DeepClone(templateValue)
		elseif type(templateValue) == "table" and type(ExistingValue) == "table" then
			Result[key] = ReconcileInto(templateValue, ExistingValue)
		end
	end

	return Result
end

--[=[
	Creates a validated datastore handle from config.

	@param config Config
	@return StoreHandle
]=]

function DataStore.CreateStore(config : Config) : StoreHandle
	if type(config) ~= "table" then
		error("DataStore.CreateStore expects a config table")
	end

	if type(config.Name) ~= "string" then
		error("DataStore config requires Name as string")
	end

	if type(config.Template) ~= "table" then
		error("DataStore config requires Template as table")
	end

	return {
		Name = config.Name,
		Scope = config.Scope,
		Template = DeepClone(config.Template),
		MaxRetries = config.MaxRetries or DEFAULT_MAX_RETRIES,
		RetryDelaySeconds = config.RetryDelaySeconds or DEFAULT_RETRY_DELAY_SECONDS,
		Store = DataStoreService:GetDataStore(config.Name, config.Scope),
	}
end

--[=[
	Reconciles existing save data with template.

	Missing keys in existing save data are filled from template recursively.

	@param template SaveTable
	@param existingSaveData SaveTable?
	@return SaveTable
]=]

function DataStore.Reconcile(template : SaveTable, existingSaveData : SaveTable?) : SaveTable
	if existingSaveData == nil then
		return DeepClone(template)
	end

	if type(existingSaveData) ~= "table" then
		error("Reconcile expects existing save data to be a table or nil")
	end

	return ReconcileInto(template, existingSaveData)
end

--[=[
	Loads and deserializes save data as a table, then reconciles with template.

	@param storeHandle StoreHandle
	@param key string
	@return SaveTable
]=]

function DataStore.Load(storeHandle : StoreHandle, key : string) : SaveTable
	local Encoded = Retry("GetAsync", function()
		return storeHandle.Store:GetAsync(key)
	end, storeHandle.MaxRetries, storeHandle.RetryDelaySeconds)

	if Encoded == nil then
		return DataStore.Reconcile(storeHandle.Template, nil)
	end

	if type(Encoded) ~= "string" then
		error("Stored save value must be a serialized string")
	end

	local SaveData = SerDes.DeserializeFromDataStore(Encoded)

	if type(SaveData) ~= "table" then
		error("Deserialized save value must be a table")
	end

	return DataStore.Reconcile(storeHandle.Template, SaveData)
end

--[=[
	Serializes and saves a table.

	@param storeHandle StoreHandle
	@param key string
	@param saveData SaveTable
]=]

function DataStore.Save(storeHandle : StoreHandle, key : string, saveData : SaveTable)
	if type(saveData) ~= "table" then
		error("Save expects SaveData as table")
	end

	local Reconciled = DataStore.Reconcile(storeHandle.Template, saveData)
	local Encoded = SerDes.SerializeForDataStore(Reconciled)

	Retry("SetAsync", function()
		storeHandle.Store:SetAsync(key, Encoded)
		return true
	end, storeHandle.MaxRetries, storeHandle.RetryDelaySeconds)
end

--[=[
	Atomically updates save data as a table.

	@param storeHandle StoreHandle
	@param key string
	@param transform (saveData : SaveTable) -> SaveTable
	@return SaveTable
]=]

function DataStore.Update(storeHandle : StoreHandle, key : string, transform : (saveData : SaveTable) -> SaveTable) : SaveTable
	local Encoded = Retry("UpdateAsync", function()
		return storeHandle.Store:UpdateAsync(key, function(currentEncoded)
			local CurrentData : SaveTable?

			if currentEncoded ~= nil then
				if type(currentEncoded) ~= "string" then
					error("Stored save value must be a serialized string")
				end

				local Decoded = SerDes.DeserializeFromDataStore(currentEncoded)

				if type(Decoded) ~= "table" then
					error("Deserialized save value must be a table")
				end

				CurrentData = Decoded
			end

			local Reconciled = DataStore.Reconcile(storeHandle.Template, CurrentData)
			local Updated = transform(Reconciled)

			if type(Updated) ~= "table" then
				error("Update transform must return a table")
			end

			local UpdatedReconciled = DataStore.Reconcile(storeHandle.Template, Updated)
			return SerDes.SerializeForDataStore(UpdatedReconciled)
		end)
	end, storeHandle.MaxRetries, storeHandle.RetryDelaySeconds)

	if Encoded == nil then
		return DataStore.Reconcile(storeHandle.Template, nil)
	end

	if type(Encoded) ~= "string" then
		error("Stored save value must be a serialized string")
	end

	local SaveData = SerDes.DeserializeFromDataStore(Encoded)

	if type(SaveData) ~= "table" then
		error("Deserialized save value must be a table")
	end

	return DataStore.Reconcile(storeHandle.Template, SaveData)
end

return DataStore
