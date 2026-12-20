local TracebackUtils = require("@pkg/TracebackUtils")

local function GetName() : string
	return TracebackUtils.GetCallingFunctionName()
end

local function GetId() : any
	return TracebackUtils.GetCallingFunctionId()
end

local function CallGetName() : string
	local Name = GetName()
	return Name
end

local function CallGetId() : any
	local Id = GetId()
	return Id
end

it("names the caller's caller", function()
	expect(CallGetName()).toBe("CallGetName")
end)

it("returns the caller's caller", function()
	expect(CallGetId()).toBe(CallGetId)
end)

it("returns a traceback", function()
	expect(TracebackUtils.GetShallowTraceback()).toContain("TracebackUtils")
end)

it("errors with the message and a traceback", function()
	expect(function()
		TracebackUtils.ErrorTraceback("Broken")
	end).toThrow("Broken\n")
end)

it("warns with the message and a traceback", function()
	TracebackUtils.WarnTraceback("Careful")

	expect(TakeWarns()[1]).toContain("Careful\n")
end)
