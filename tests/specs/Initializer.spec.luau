local Initializer = require("@pkg/Initializer")

const RECORDING_SOURCE = [[
local Module = {}

function Module.%s()
	workspace:SetAttribute("Initialized", (workspace:GetAttribute("Initialized") or "") .. "%s,")
end

return Module
]]

Initializer.Config.ShowLoadDebug = false

local function CreateModule(name : string, source : string, parent : Instance?) : ModuleScript
	local Module = Instance.new("ModuleScript")
	Module.Name = name
	Module.Source = source
	Module.Parent = parent

	return Module
end

-- Modules record their Init on the workspace, since they cannot reach spec locals
local function RecordingModule(name : string, initName : string?, parent : Instance?) : ModuleScript
	return CreateModule(name, RECORDING_SOURCE:format(initName or "Init", name), parent)
end

local function TakeInitialized() : string
	local Initialized = workspace:GetAttribute("Initialized") or ""
	workspace:SetAttribute("Initialized", nil)

	return Initialized
end

describe("InitModuleAsync", function()
	it("calls Init once", function()
		local Module = RecordingModule("Once")

		Initializer.InitModuleAsync(Module)
		Initializer.InitModuleAsync(Module)

		expect(TakeInitialized()).toBe("Once,")
		expect(TakeWarns()[1]).toContain("WARNING_AlreadyInitialized")
	end)

	it("calls the lowercase init", function()
		Initializer.InitModuleAsync(RecordingModule("Lowercase", "init"))

		expect(TakeInitialized()).toBe("Lowercase,")
	end)

	it("calls InitServer on the server", function()
		Initializer.InitModuleAsync(RecordingModule("Server", "InitServer"))

		expect(TakeInitialized()).toBe("Server,")
	end)

	it("warns instead of erroring on broken modules", function()
		local Cases = {
			{Instance.new("Folder"), "WARNING_NotAModule"},
			{CreateModule("Errors", "error('Broken')"), "WARNING_ErrorThrown"},
			{CreateModule("NotATable", "return 5"), "WARNING_NotATableModule"},
			{CreateModule("NoInit", "return {}"), "WARNING_NoInitFunction"},
			{CreateModule("InitErrors", "return {Init = function() error('Broken') end}"), "WARNING_ErrorThrown"},
		}

		for _, case in Cases do
			Initializer.InitModuleAsync(case[1])

			expect(TakeWarns()[1]).toContain(case[2])
		end
	end)

	it("stays quiet about warnings that are turned off", function()
		Initializer.Config.ThrownWarnings.NotATableModule = false
		Initializer.InitModuleAsync(CreateModule("Quiet", "return 5"))
		Initializer.Config.ThrownWarnings.NotATableModule = true

		expect(#TakeWarns()).toBe(0)
	end)
end)

describe("InitFolderAsync", function()
	it("initializes every module except the ignored ones", function()
		local Folder = Instance.new("Folder")
		RecordingModule("A", nil, Folder)
		RecordingModule("Ignored", nil, Folder)

		Initializer.InitFolderAsync(Folder, {"Ignored"})

		expect(TakeInitialized()).toBe("A,")
	end)
end)

describe("InitOrderedFolderAsync", function()
	it("initializes listed modules in order, then the rest", function()
		local Folder = Instance.new("Folder")

		for _, name in {"Unlisted", "Third", "First", "Second"} do
			RecordingModule(name, nil, Folder)
		end

		Initializer.InitOrderedFolderAsync(Folder, {"First", "Second", "Third"})

		expect(TakeInitialized()).toBe("First,Second,Third,Unlisted,")
	end)

	it("warns when given no order", function()
		Initializer.InitOrderedFolderAsync(Instance.new("Folder"), {})

		expect(TakeWarns()[1]).toContain("WARNING_NoOrderDefined")
	end)
end)
