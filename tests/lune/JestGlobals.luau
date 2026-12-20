-- A Jest-style subset for Lune: describe, it, xit, and expect.
-- Adapted from Seam's test harness.

local JestGlobals = {}

-- Types
type Test = {
	Name : string,
	Callback : (() -> ())?,
}

type Suite = {
	Name : string,
	Tests : {Test},
}

-- Imports
local process = require("@lune/process")

-- Variables
local Suites : {Suite} = {}
local CurrentSuite : Suite? = nil

local function DeepEqual(first : any, second : any) : boolean
	if first == second then
		return true
	end

	if typeof(first) ~= "table" or typeof(second) ~= "table" then
		return false
	end

	for key, value in first do
		if not DeepEqual(value, second[key]) then
			return false
		end
	end

	for key in second do
		if first[key] == nil then
			return false
		end
	end

	return true
end

local function ComponentsOf(value : any) : {number}?
	local ValueType = typeof(value)

	if ValueType == "number" then
		return {value}
	elseif ValueType == "Vector2" then
		return {value.X, value.Y}
	elseif ValueType == "Vector3" then
		return {value.X, value.Y, value.Z}
	elseif ValueType == "Color3" then
		return {value.R, value.G, value.B}
	end

	return nil
end

local function AddTest(name : string, callback : (() -> ())?)
	if not CurrentSuite then
		error("Tests must be declared inside describe()", 3)
	end

	table.insert(CurrentSuite.Tests, {
		Name = name,
		Callback = callback,
	})
end

function JestGlobals.describe(name : string, callback : () -> ())
	local Previous = CurrentSuite
	local Suite = {
		Name = if Previous then `{Previous.Name} › {name}` else name,
		Tests = {},
	}

	table.insert(Suites, Suite)

	CurrentSuite = Suite
	callback()
	CurrentSuite = Previous
end

function JestGlobals.it(name : string, callback : () -> ())
	AddTest(name, callback)
end

--[=[
	Declares a test that is known to fail, so it is reported as skipped. Used
	for bugs found in a package that are not fixed yet.
]=]

function JestGlobals.xit(name : string, _callback : () -> ())
	AddTest(name, nil)
end

function JestGlobals.expect(received : any)
	local Assertion = {}

	function Assertion.toBe(expected : any)
		if received ~= expected then
			error(`Expected {tostring(expected)}, got {tostring(received)}`, 2)
		end
	end

	function Assertion.toEqual(expected : any)
		if not DeepEqual(received, expected) then
			error("Expected values to be deeply equal", 2)
		end
	end

	function Assertion.toBeNil()
		if received ~= nil then
			error(`Expected nil, got {tostring(received)}`, 2)
		end
	end

	function Assertion.toBeTruthy()
		if not received then
			error(`Expected a truthy value, got {tostring(received)}`, 2)
		end
	end

	function Assertion.toBeFalsy()
		if received then
			error(`Expected a falsy value, got {tostring(received)}`, 2)
		end
	end

	function Assertion.toBeCloseTo(expected : any, epsilon : number?)
		local ReceivedComponents = ComponentsOf(received)
		local ExpectedComponents = ComponentsOf(expected)
		local Tolerance = epsilon or 1e-4

		if not ReceivedComponents or not ExpectedComponents or #ReceivedComponents ~= #ExpectedComponents then
			error(`Cannot compare {tostring(received)} to {tostring(expected)}`, 2)
		end

		for index, component in ReceivedComponents do
			if math.abs(component - ExpectedComponents[index]) > Tolerance then
				error(`Expected {tostring(received)} to be close to {tostring(expected)}`, 2)
			end
		end
	end

	function Assertion.toContain(expected : string)
		if not tostring(received):find(expected, 1, true) then
			error(`Expected "{tostring(received)}" to contain "{expected}"`, 2)
		end
	end

	function Assertion.toThrow(expected : string?)
		if typeof(received) ~= "function" then
			error("toThrow expects a function", 2)
		end

		local IsSuccess, Message = pcall(received)

		if IsSuccess then
			error("Expected the function to throw", 2)
		end

		if expected and not tostring(Message):find(expected, 1, true) then
			error(`Expected the error to contain "{expected}", got "{tostring(Message)}"`, 2)
		end
	end

	return Assertion
end

--[=[
	Runs every declared test, prints the results, and exits with code 1 if any failed.
]=]

function JestGlobals.run()
	local Passed, Failed, Skipped = 0, 0, 0

	for _, suite in Suites do
		if #suite.Tests == 0 then
			continue
		end

		print(`\n{suite.Name}`)

		for _, test in suite.Tests do
			if not test.Callback then
				Skipped += 1
				print(`  ○ {test.Name} (skipped: known bug)`)
				continue
			end

			local IsSuccess, Message = pcall(test.Callback)

			if IsSuccess then
				Passed += 1
				print(`  ✓ {test.Name}`)
			else
				Failed += 1
				print(`  ✗ {test.Name}\n    {Message}`)
			end
		end
	end

	print(`\nTests: {Passed} passed, {Failed} failed, {Skipped} skipped, {Passed + Failed + Skipped} total`)

	if Failed > 0 then
		process.exit(1)
	end
end

return JestGlobals
