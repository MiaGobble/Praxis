local RateLimiter = require("@pkg/RateLimiter")

it("starts ready", function()
	expect(RateLimiter.new(5):IsReady()).toBe(true)
end)

it("waits for the cooldown after a trigger", function()
	local Limiter = RateLimiter.new(5)

	Limiter:Trigger()
	expect(Limiter:IsReady()).toBe(false)

	Advance(4.9)
	expect(Limiter:IsReady()).toBe(false)

	Advance(0.1)
	expect(Limiter:IsReady()).toBe(true)
end)

it("is ready again after Reset", function()
	local Limiter = RateLimiter.new(5)

	Limiter:Trigger()
	Limiter:Reset()

	expect(Limiter:IsReady()).toBe(true)
end)

it("runs Compute callbacks once per cooldown", function()
	local Limiter = RateLimiter.new(5)
	local Calls = 0

	local function Count()
		Calls += 1
	end

	Limiter:Compute(Count)
	Limiter:Compute(Count)
	expect(Calls).toBe(1)

	Advance(5)
	Limiter:Compute(Count)
	expect(Calls).toBe(2)
end)

xit("is ready right after the server starts, when os.clock() is below the cooldown", function()
	Advance(-os.clock() + 1)

	expect(RateLimiter.new(60):IsReady()).toBe(true)
end)
