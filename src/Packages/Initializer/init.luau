--[=[
	Safely initializes modules, either ordered or unordered.

	@class Initializer
]=]

local Initializer = {}

-- Types
-- We could use keyof<typeof(Initializer.Config.ThrownWarnings)> if old solver compatibility is not a requirement
type WarningType = "NoInitFunction" | "NotAModule" | "ErrorThrown" | "NotATableModule" | "AlreadyInitialized" | "NoOrderDefined"

-- Constants
const INITIALIZED_TAG_INDEX = "__HAS_INITIALIZED"

-- Services
const RunService = game:GetService("RunService")

Initializer.Config = {
	InitializeFunctionNames = {
		"Init",
		"init",
	},

	AppendContextToInitFunction = true, -- If true, will also check for everything under initialize function names appended with "Server" or "Client"
	ShowLoadDebug = true,

	ThrownWarnings = {
		NoInitFunction = true,
		NotAModule = true,
		ErrorThrown = true,
		NotATableModule = true,
		AlreadyInitialized = true,
		NoOrderDefined = true,
	},
}

local function ThrowWarning(warningType : WarningType, warningMessage : string)
	if not Initializer.Config.ThrownWarnings[warningType] then
		return
	end

	warn(`[WARNING_{warningType}]: {warningMessage}{"\n"}{debug.traceback()}`)
end

local function OrderChildren(children : {Instance}, order : {string})
	table.sort(children, function(a : Instance, b : Instance)
		local IndexA = table.find(order, a.Name)
		local IndexB = table.find(order, b.Name)

		if not IndexA then
			return false
		elseif not IndexB then
			return true
		end

		return IndexA < IndexB
	end)

	return children
end

--[=[
	Initializes a module, preventing re-initalization and thrown errors.

	```lua
	local Module = path.to.module -- Don't require it!

	Initializer.InitModuleAsync(Module)
	```

	@param object Instance -- The module being initialized
]=]

function Initializer.InitModuleAsync(object : ModuleScript)
	if not object:IsA("ModuleScript") then
		ThrowWarning("NotAModule", `Attempt to initialize non-module ({object:GetFullName()})`)
		return
	end

	local IsRequireSuccess, Module = pcall(function()
		return require(object) :: any
	end)

	if not IsRequireSuccess then
		ThrowWarning("ErrorThrown", `Attempt to load module {object:GetFullName()}, but error was thrown during require: {Module}`)
		return
	end

	if typeof(Module) ~= "table" then
		ThrowWarning("NotATableModule", `Attempt to load module {object:GetFullName()}, but it did not return a table`)
		return
	end

	local InitializeFunctionName = nil

	for _, name : string in Initializer.Config.InitializeFunctionNames do
		if Module[name] then
			InitializeFunctionName = name
			break
		end
	end

	if not InitializeFunctionName and Initializer.Config.AppendContextToInitFunction then
		local AppendedName = if RunService:IsClient() then "Client" else "Server"

		for _, name : string in Initializer.Config.InitializeFunctionNames do
			if Module[`{name}{AppendedName}`] then
				InitializeFunctionName = `{name}{AppendedName}`
				break
			end
		end
	end

	if not InitializeFunctionName then
		ThrowWarning("NoInitFunction", `Attempt to init module {object:GetFullName()}, but it does not have any matching initialize function names`)
		return
	end

	if Module[INITIALIZED_TAG_INDEX] then
		ThrowWarning("AlreadyInitialized", `Attempt to init module {object:GetFullName()}, but it was already initialized`)
		return
	end

	local IsInitializeSuccess, Issue = pcall(Module[InitializeFunctionName])

	if not IsInitializeSuccess then
		ThrowWarning("ErrorThrown", `Attempt to init module {object:GetFullName()}, but error was thrown during init call: {Issue}`)
		return
	end

	Module[INITIALIZED_TAG_INDEX] = true

	if Initializer.Config.ShowLoadDebug then
		print(`[INITIALIZER DEBUG] Initialized module {object:GetFullName()} with function name "{InitializeFunctionName}"`)
	end
end

--[=[
	Initializes children modules in a bin, unordered.

	```lua
	local Folder = path.to.folder
	local IgnoredModuleNames = {"IgnoredModule"}

	Initializer.InitFolderAsync(Folder, IgnoredModuleNames)
	```

	@param folder Instance -- The bin of modules being initialized
	@param ignoredModuleNames {string}? -- The names of modules to ignore, optional
]=]

function Initializer.InitFolderAsync(folder : Instance, ignoredModuleNames : {string}?)
	for _, child : ModuleScript in folder:GetChildren() do
		if ignoredModuleNames and table.find(ignoredModuleNames, child.Name) then
			continue
		end

		Initializer.InitModuleAsync(child)
	end
end

--[=[
	Initializes children modules in a bin, ordered based on an inputted array of module names.

	```lua
	local Folder = path.to.folder
	local Order = {"FirstModule", "SecondModule", "ThirdModule"}
	local IgnoredModuleNames = {"IgnoredModule"}

	Initializer.InitOrderedFolderAsync(Folder, Order, IgnoredModuleNames)
	```

	@param folder Instance -- The bin of modules being initialized
	@param order {string} -- The load order
	@param ignoredModuleNames {string}? -- The names of modules to ignore, optional
]=]

function Initializer.InitOrderedFolderAsync(folder : Instance, order : {string}, ignoredModuleNames : {string}?)
	if not order or #order == 0 then
		ThrowWarning("NoOrderDefined", `No order defined when loading folder {folder:GetFullName()}`)
		return
	end

	local OrderedChildren = OrderChildren(folder:GetChildren(), order)

	for _, child : ModuleScript in OrderedChildren do
		if ignoredModuleNames and table.find(ignoredModuleNames, child.Name) then
			continue
		end

		Initializer.InitModuleAsync(child)
	end
end

return Initializer
