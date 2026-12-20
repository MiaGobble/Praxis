local SeamStoryUtils = require("@pkg/SeamStoryUtils")

-- A stand-in for the parts of a Seam scope SeamStoryUtils uses
local function CreateScope() : any
	local Scope = {Objects = {}, IsDestroyed = false}

	function Scope.Value(_, initialValue : any)
		return {Value = initialValue}
	end

	function Scope.AddObject(_, object : any)
		table.insert(Scope.Objects, object)
		return object
	end

	function Scope.Destroy()
		Scope.IsDestroyed = true
	end

	return Scope
end

-- A stand-in for the props UI Labs passes to a generic story
local function CreateProps(controls : {[string] : any}) : any
	local Props = {controls = controls}

	function Props.subscribe(callback : (any, any) -> ())
		Props.Update = callback

		return function()
			Props.IsUnsubscribed = true
		end
	end

	return Props
end

it("creates a value for each control", function()
	local Values = SeamStoryUtils.GetValuesFromControls(CreateScope(), CreateProps({Color = "Red", Size = 5}))

	expect(Values.Color.Value).toBe("Red")
	expect(Values.Size.Value).toBe(5)
end)

it("updates values when controls change", function()
	local Props = CreateProps({Color = "Red"})
	local Values = SeamStoryUtils.GetValuesFromControls(CreateScope(), Props)

	Props.Update(nil, {
		Color = {__new = "Blue", __old = "Red"},
		Unknown = {__new = 1, __old = 0},
	})

	expect(Values.Color.Value).toBe("Blue")
	expect(Values.Unknown).toBeNil()
end)

it("unsubscribes when the scope cleans up", function()
	local Scope = CreateScope()
	local Props = CreateProps({})

	SeamStoryUtils.GetValuesFromControls(Scope, Props)
	Scope.Objects[1]()

	expect(Props.IsUnsubscribed).toBe(true)
end)

it("errors without a scope", function()
	expect(function()
		SeamStoryUtils.GetValuesFromControls(nil :: any, CreateProps({}))
	end).toThrow("Scope required")
end)

it("wraps scope cleanup in a function", function()
	local Scope = CreateScope()

	SeamStoryUtils.WrappedScopeCleanup(Scope)()

	expect(Scope.IsDestroyed).toBe(true)
end)
