local Time = require("@pkg/Time")

const SECONDS_PER_DAY = 86400
const TIMESTAMP = 1700000000 -- 2023-11-14 22:13:20 UTC
const START_OF_DAY = 1699920000

it("returns the given timestamp, or the current one", function()
	expect(Time.GetUnixTimestampUTC(TIMESTAMP)).toBe(TIMESTAMP)
	expect(math.abs(Time.GetUnixTimestampUTC() - os.time()) <= 1).toBe(true)
end)

it("splits a timestamp into UTC date parts", function()
	local Parts = Time.GetDateTimeUTC(TIMESTAMP)

	expect(Parts.Year).toBe(2023)
	expect(Parts.Month).toBe(11)
	expect(Parts.Day).toBe(14)
	expect(Parts.Hour).toBe(22)
end)

it("finds the start of the day and of the next day", function()
	expect(Time.GetStartOfDayUTC(TIMESTAMP)).toBe(START_OF_DAY)
	expect(Time.GetStartOfNextDayUTC(TIMESTAMP)).toBe(START_OF_DAY + SECONDS_PER_DAY)
	expect(Time.GetSecondsUntilNextDayUTC(TIMESTAMP)).toBe(6400)
end)

it("compares days", function()
	expect(Time.IsSameDayUTC(START_OF_DAY, TIMESTAMP)).toBe(true)
	expect(Time.IsSameDayUTC(START_OF_DAY - 1, TIMESTAMP)).toBe(false)
	expect(Time.GetDayDifferenceUTC(TIMESTAMP, TIMESTAMP + 2 * SECONDS_PER_DAY)).toBe(2)
	expect(Time.GetDayDifferenceUTC(TIMESTAMP, START_OF_DAY + SECONDS_PER_DAY)).toBe(1)
end)

it("formats seconds as a clock", function()
	expect(Time.FormatSecondsToClockString(3725)).toBe("01:02:05")
	expect(Time.FormatSecondsToClockString(59.9)).toBe("00:00:59")
	expect(Time.FormatSecondsToClockString(-5)).toBe("00:00:00")
end)

it("allows one daily reward claim per UTC day", function()
	expect(Time.CanClaimDailyReward(nil, TIMESTAMP)).toBe(true)
	expect(Time.CanClaimDailyReward(START_OF_DAY, TIMESTAMP)).toBe(false)
	expect(Time.CanClaimDailyReward(START_OF_DAY - 1, TIMESTAMP)).toBe(true)
end)

it("misses a streak only after a whole day without a claim", function()
	expect(Time.WasDailyRewardStreakMissed(nil, TIMESTAMP)).toBe(false)
	expect(Time.WasDailyRewardStreakMissed(TIMESTAMP - SECONDS_PER_DAY, TIMESTAMP)).toBe(false)
	expect(Time.WasDailyRewardStreakMissed(TIMESTAMP - 2 * SECONDS_PER_DAY, TIMESTAMP)).toBe(true)
end)
