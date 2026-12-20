-- Roblox's DateTime API, backed by Lune's DateTime

local RobloxDateTime = {}
RobloxDateTime.__index = RobloxDateTime

-- Types
export type RobloxDateTime = typeof(setmetatable({} :: {
	UnixTimestamp : number,
	UnixTimestampMillis : number,
	_Value : any,
}, RobloxDateTime))

-- Imports
local LuneDateTime = require("@lune/datetime")

local function Wrap(value : any, milliseconds : number?) : RobloxDateTime
	local Milliseconds = milliseconds or math.floor(value.unixTimestampMillis)

	return setmetatable({
		UnixTimestamp = Milliseconds // 1000,
		UnixTimestampMillis = Milliseconds,
		_Value = value,
	}, RobloxDateTime)
end

function RobloxDateTime.now() : RobloxDateTime
	return Wrap(LuneDateTime.now())
end

function RobloxDateTime.fromUnixTimestamp(seconds : number) : RobloxDateTime
	return Wrap(LuneDateTime.fromUnixTimestamp(seconds))
end

function RobloxDateTime.fromUnixTimestampMillis(milliseconds : number) : RobloxDateTime
	return Wrap(LuneDateTime.fromUnixTimestamp(milliseconds / 1000), milliseconds)
end

function RobloxDateTime.fromUniversalTime(year : number, month : number, day : number, hour : number, minute : number, second : number, millisecond : number) : RobloxDateTime
	return Wrap(LuneDateTime.fromUniversalTime({
		year = year,
		month = month,
		day = day,
		hour = hour,
		minute = minute,
		second = second,
		millisecond = millisecond,
	}))
end

function RobloxDateTime.ToUniversalTime(self : RobloxDateTime) : {[string] : number}
	local Values = self._Value:toUniversalTime()

	return {
		Year = Values.year,
		Month = Values.month,
		Day = Values.day,
		Hour = Values.hour,
		Minute = Values.minute,
		Second = Values.second,
		Millisecond = Values.millisecond,
	}
end

return RobloxDateTime
