--[=[
	@class Typer

	Strict typechecking in runtime implementation for Roblox.
]=]

local Typer = {}

--[=[
	Wraps a function so that all parameters and return values are matched to the correct types.

	```lua
	local ExampleStaticFunction = Typer.Static(function(Foo : number, Bar : string)
		return `{Foo} and {Bar}`, {Foo = Foo, Bar = Bar}
	end).WithParameterTypes("number", "string").WithReturnTypes("string", "table").Asserted()

	local Value0, Value1 = ExampleStaticFunction(10, "Hello!") -- Does not error
	local Value2, Value3 = ExampleStaticFunction({}, true) -- Errors
	```

	@param callbackFunction (any?) -> any? -- The wrapped function
	@return StaticFunction
]=]

function Typer.Static(callbackFunction : (any?) -> any?)
	local self = {}
	local ParameterAssertion = nil
	local ReturnAssertion = nil

	function self.WithParameterTypes(...)
		ParameterAssertion = Typer.TupleAssertion(...)
		return self
	end

	function self.WithReturnTypes(...)
		ReturnAssertion = Typer.TupleAssertion(...)
		return self
	end

	function self.Asserted() : ((...any) -> (...any?))?
		if not ParameterAssertion and not ReturnAssertion then
			return nil
		end

		return function(...)
			local Args = {...}

			if ParameterAssertion then
				ParameterAssertion(unpack(Args))
			end

			local ReturnedValues = {callbackFunction(...)}

			if ReturnAssertion then
				local IsSuccess, Output = pcall(function()
					(ReturnAssertion :: any)(unpack(ReturnedValues))
				end)

				if not IsSuccess then
					error(`An error occurred when expecting return Types from static function: {Output}`)
				end
			end

			return unpack(ReturnedValues)
		end
	end

	return self
end

--[=[
	Checks if a value is of a certain type, allowing multiple types

	```lua
	local MyValue = "Hello, world!"

	Typer.Cast(MyValue)("number", "string") -- No error
	Typer.Cast(MyValue)("table") -- Error
	```

	@param value any -- The cast value
	@return (... : string) : any -- The casting method
]=]

function Typer.Cast<T>(value : T) : (...string) -> T
	return function(... : string) : T
		if not table.find({...}, typeof(value)) then
			error(`Expected casted Value to be a {table.concat({...}, ", or ")}, instead got a {typeof(value)} type`)
		end

		return value
	end
end

--[=[
	Checks if two values are of the same type, and returns a boolean based on whether they are the same value as well.

	```lua
	local Value0 = Typer.CastEq(1, 2) -- No error
	print(Value0) -- Prints "false"

	local Value1 = Typer.CastEq("Foo", "Foo") -- No error
	print(Value1) -- Prints "true"

	local Value2 = Typer.CastEq(1, "Foo") -- Error
	```

	@param value0 -- The first value for comparison
	@param value1 -- The second value for comparison
	@return boolean -- Whether the values are the same
]=]

function Typer.CastEq(value0 : any, value1 : any)
	if typeof(value0) ~= typeof(value1) then
		error(`Attempted to compare a {typeof(value0)} to a {typeof(value1)}`)
	end

	return value0 == value1
end

--[=[
	Throws an error if inputted types do not match inputted argments in order.

	```lua
	Typer.TupleAssertion("number", "boolean", "string")(1, true, "Alo") -- No error
	Typer.TupleAssertion("boolean", "table")(1, 2) -- Throws error
	```

	@param ... string -- The inputted types, in order
	@return (... any) -- The function used to check arguments
]=]

function Typer.TupleAssertion(... : string)
	local Types = {...}

	return function(... : any)
		local Args = {...}

		for index, thisType in Types do
			if typeof(Args[index]) ~= thisType then
				error(`Tuple #{index} in function does not match type; expected a {thisType}, got a {typeof(Args[index])}.`)
			end
		end
	end
end

--[=[
	A wrapper for Typer.TupleAssertion, allowing callbacks for different outcomes.

	```lua
	Typer.Expect(1, 2, 3).ToBe("number", "number", "number").AndIfNot(function()
		print("Uh oh!")
	end).AndIfSo(function()
		print("Yay!")
	end) -- Prints "Yay!"

	Typer.Expect(true, false, true).ToBe("number", "number", "number").AndIfNot(function()
		print("Uh oh!")
	end).AndIfSo(function()
		print("Yay!")
	end) -- Prints "Uh oh!"
	```

	@param ... any -- The arguments to be checked
	@return ExpectInstance -- The table of methods to be called back, each returning itself
]=]

function Typer.Expect(... : any)
	local self = {}

	local Args = {...}
	local IsSuccess, Output

	function self.ToBe(... : string)
		local Types = {...}

		IsSuccess, Output = pcall(function()
			Typer.TupleAssertion(unpack(Types))(unpack(Args))
		end)

		return self
	end

	function self.AndIfNot(callback : (any?) -> nil)
		if not IsSuccess then
			callback(Output)
		end

		return self
	end

	function self.AndIfSo(callback : (any?) -> nil)
		if IsSuccess then
			callback(Output)
		end

		return self
	end

	return self
end

--[=[
	Creates a proxy table that allows access to values stored in it, but does not allow edits to values already declared.
	It also can be called like a function with a command indicator. Commands are: DumpAll, DumpValue, PrintAll, PrintValue.

	```lua
	local Environment = Typer.Env()

	Environment.Foo = 5
	Environment.Bar = 10

	print(Environment.Foo) -- Prints "5"
	print(Environment.Bar) -- Prints "10"
	print(Environment.DoesntExist) -- Prints nil and throws warning

	Environment("DumpAll") -- Dumps all values, turning them to nil

	Environment.Foo = 5

	print(Environment.Foo) -- Prints "5"
	print(Environment.Bar) -- Prints nil and throws warning

	Environment.Foo = 10 -- Throws error since it already exists
	```

	@return Environment -- The created proxy table
]=]

function Typer.Env() : typeof(setmetatable({}, {}))
	local self = {}
	local Metatable = {}

	function Metatable.__index(_, index)
		if self[index] == nil then
			warn(`Attemped to access an immutable Value named "{index}" but it does not exist, returning nil`)
		end

		return self[index]
	end

	function Metatable.__newindex(_, index, value)
		if self[index] ~= nil then
			error("Attemped to modify an immutable Value")
		end

		self[index] = value

		if typeof(value) == "Instance" then
			value.AncestryChanged:Connect(function()
				if value:FindFirstAncestor(game) == nil then
					self[index] = nil
				end
			end)
		end
	end

	function Metatable.__call(_, command, ...)
		if command == "DumpAll" then
			self = {}
		elseif command == "DumpValue" then
			local Index = ...
			self[Index] = nil
		elseif command == "PrintAll" then
			print(self)
		elseif command == "PrintValue" then
			local Index = ...
			print(self[Index])
		else
			local MissingCommand = nil
			MissingCommand(...)
		end
	end

	return setmetatable({}, Metatable)
end

return Typer
