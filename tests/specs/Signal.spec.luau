local Signal = require("@pkg/Signal")

it("calls connected functions with the fired arguments", function()
	local SignalInstance = Signal.new()
	local Received = {}

	SignalInstance:Connect(function(...)
		Received = {...}
	end)

	SignalInstance:Fire("Hello", 25)

	expect(Received).toEqual({"Hello", 25})
end)

it("calls every connection", function()
	local SignalInstance = Signal.new()
	local Calls = 0

	for _ = 1, 3 do
		SignalInstance:Connect(function()
			Calls += 1
		end)
	end

	SignalInstance:Fire()

	expect(Calls).toBe(3)
end)

it("stops calling a function once its connection disconnects", function()
	local SignalInstance = Signal.new()
	local Calls = 0

	local Connection = SignalInstance:Connect(function()
		Calls += 1
	end)

	SignalInstance:Fire()
	Connection:Disconnect()
	SignalInstance:Fire()

	expect(Calls).toBe(1)
	expect(Connection.Connected).toBe(false)
end)

it("keeps the other connections when one in the middle disconnects", function()
	local SignalInstance = Signal.new()
	local Calls = {}

	SignalInstance:Connect(function()
		table.insert(Calls, "First")
	end)

	local Middle = SignalInstance:Connect(function()
		table.insert(Calls, "Middle")
	end)

	SignalInstance:Connect(function()
		table.insert(Calls, "Last")
	end)

	Middle:Destroy()
	SignalInstance:Fire()

	table.sort(Calls)
	expect(Calls).toEqual({"First", "Last"})
end)

it("calls a Once connection only the first time", function()
	local SignalInstance = Signal.new()
	local Calls = 0

	local Connection = SignalInstance:Once(function()
		Calls += 1
	end)

	SignalInstance:Fire()
	SignalInstance:Fire()

	expect(Calls).toBe(1)
	expect(Connection.Connected).toBe(false)
end)

it("resumes a waiting thread with the fired arguments", function()
	local SignalInstance = Signal.new()
	local Received = nil

	task.spawn(function()
		Received = {SignalInstance:Wait()}
	end)

	SignalInstance:Fire("Hello", 32)

	expect(Received).toEqual({"Hello", 32})
end)

it("defers FireDeferred until the scheduler resumes", function()
	local SignalInstance = Signal.new()
	local Received = nil

	SignalInstance:Connect(function(value)
		Received = value
	end)

	SignalInstance:FireDeferred("Later")
	expect(Received).toBeNil()

	task.wait()
	expect(Received).toBe("Later")
end)

it("disconnects every connection with DisconnectAll", function()
	local SignalInstance = Signal.new()
	local Calls = 0

	local First = SignalInstance:Connect(function()
		Calls += 1
	end)

	local Second = SignalInstance:Connect(function()
		Calls += 1
	end)

	SignalInstance:DisconnectAll()
	SignalInstance:Fire()

	expect(Calls).toBe(0)
	expect(First.Connected).toBe(false)
	expect(Second.Connected).toBe(false)
	expect(#SignalInstance:GetConnections()).toBe(0)
end)

it("lists its connections", function()
	local SignalInstance = Signal.new()

	SignalInstance:Connect(function() end)
	SignalInstance:Connect(function() end)

	expect(#SignalInstance:GetConnections()).toBe(2)
end)

it("disconnects everything on Destroy", function()
	local SignalInstance = Signal.new()
	local Calls = 0

	SignalInstance:Connect(function()
		Calls += 1
	end)

	SignalInstance:Destroy()
	SignalInstance:Fire()

	expect(Calls).toBe(0)
end)

it("tells signals apart from other values", function()
	expect(Signal.Is(Signal.new())).toBe(true)
	expect(Signal.Is({})).toBe(false)
	expect(Signal.Is(nil)).toBe(false)
end)

it("only wraps RBXScriptSignals", function()
	expect(function()
		Signal.Wrap({} :: any)
	end).toThrow("must be a RBXScriptSignal")
end)

it("errors on reading members that do not exist", function()
	local SignalInstance = Signal.new()

	expect(function()
		return (SignalInstance :: any).Missing
	end).toThrow("not a valid member")
end)

it("errors on adding members to the class", function()
	expect(function()
		(Signal :: any).Missing = true
	end).toThrow("not a valid member")
end)
