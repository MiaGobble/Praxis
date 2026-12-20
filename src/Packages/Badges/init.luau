--[=[
	Utilities for checking and awarding Roblox badges with save-table support.

	@class Badges
]=]

local Badges = {}

-- Types
export type BadgeAwardData = {
	BadgeId : number,
	AwardTimestampUTC : number,
	SerialNumber : number,
}

export type BadgeSaveData = {BadgeAwardData}

-- Constants
const SERIALS_DATASTORE_NAME = "Praxis.Badges.Serials"
const SERIALS_KEY_PREFIX = "Badge_"

-- Services
const BadgeService = game:GetService("BadgeService")
const RunService = game:GetService("RunService")

-- Imports
local Signal = require("@pkg/Signal")
local DataStore = require("@pkg/DataStore")

if RunService:IsClient() then
	-- Returns an empty table so the type solver can still see the module shape.
	return Badges
end

-- Variables
local SerialDataStore = nil

local IsSerialStoreCreated, CreateStoreError = pcall(function()
	SerialDataStore = DataStore.CreateStore({
		Name = SERIALS_DATASTORE_NAME,
		Template = {
			Value = 0,
		},
	})
end)

if not IsSerialStoreCreated then
	warn(`[BADGES DEBUG] Failed to create serial data store: {CreateStoreError}, {debug.traceback()}; Badge module will not work.`)
	return Badges
end

local function FindBadgeEntry(badgeId : number, badgeSaveData : BadgeSaveData?) : (BadgeAwardData?, number?)
	if not badgeSaveData then
		return nil, nil
	end

	for index, entry in badgeSaveData do
		if entry.BadgeId == badgeId then
			return entry, index
		end
	end

	return nil, nil
end

--[=[
	@prop BadgeAwarded Signal<(Player, BadgeAwardData, BadgeSaveData?) -> ()> -- Fires when a badge is awarded from module.
	@within Badges
]=]

Badges.BadgeAwarded = Signal.new() :: Signal.Signal<Player, BadgeAwardData, BadgeSaveData?>

--[=[
	Checks badge ownership using only `BadgeSaveData`.

	@param badgeId number
	@param badgeSaveData BadgeSaveData?
	@return boolean
]=]

function Badges.SoftCheckBadgeOwnership(badgeId : number, badgeSaveData : BadgeSaveData?) : boolean
	local Entry = FindBadgeEntry(badgeId, badgeSaveData)

	return Entry ~= nil
end

--[=[
	Checks badge ownership using both `BadgeSaveData` and `BadgeService.UserHasBadgeAsync`.

	@param player Player
	@param badgeId number
	@param badgeSaveData BadgeSaveData?
	@return boolean
]=]

function Badges.HardCheckBadgeOwnership(player : Player, badgeId : number, badgeSaveData : BadgeSaveData?) : boolean
	if Badges.SoftCheckBadgeOwnership(badgeId, badgeSaveData) then
		return true
	end

	local HasBadgeSuccess, HasBadgeOrError = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, badgeId)

	if not HasBadgeSuccess then
		error(`BadgeService.UserHasBadgeAsync failed: {tostring(HasBadgeOrError)}`)
	end

	return HasBadgeOrError
end

--[=[
	Awards a badge if the player does not already own it.

	If `BadgeSaveData` is provided, a new entry is inserted in this format:
	`{BadgeId : number, AwardTimestampUTC : number, SerialNumber : number}`

	@param player Player
	@param badgeId number
	@param badgeSaveData BadgeSaveData?
	@return boolean -- Whether this call awarded the badge.
	@return BadgeAwardData? -- The award info for this badge.
]=]

function Badges.AwardBadge(player : Player, badgeId : number, badgeSaveData : BadgeSaveData?) : (boolean, BadgeAwardData?)
	if Badges.HardCheckBadgeOwnership(player, badgeId, badgeSaveData) then
		return false, Badges.GetBadgeAwardInfo(badgeId, badgeSaveData)
	end

	local IsAwardSuccess, AwardError = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, badgeId)

	if not IsAwardSuccess then
		error(`BadgeService.AwardBadge failed: {tostring(AwardError)}`)
	end

	local SerialData = DataStore.Update(SerialDataStore, `{SERIALS_KEY_PREFIX}{badgeId}`, function(saveData : {Value : number}) : {Value : number}
		saveData.Value += 1
		return saveData
	end)

	if type(SerialData) ~= "table" or type(SerialData.Value) ~= "number" then
		error("Serial counter update returned invalid data")
	end

	local AwardInfo : BadgeAwardData = {
		BadgeId = badgeId,
		AwardTimestampUTC = DateTime.now().UnixTimestamp,
		SerialNumber = SerialData.Value,
	}

	if badgeSaveData then
		table.insert(badgeSaveData, AwardInfo)
	end

	Badges.BadgeAwarded:Fire(player, AwardInfo, badgeSaveData)

	return true, AwardInfo
end

--[=[
	Gets all awarded badges from save data.

	@param badgeSaveData BadgeSaveData?
	@return BadgeSaveData
]=]

function Badges.GetAllAwardedBadges(badgeSaveData : BadgeSaveData?) : BadgeSaveData
	if not badgeSaveData then
		return {}
	end

	return table.clone(badgeSaveData)
end

--[=[
	Gets saved award info for a specific badge.

	@param badgeId number
	@param badgeSaveData BadgeSaveData?
	@return BadgeAwardData?
]=]

function Badges.GetBadgeAwardInfo(badgeId : number, badgeSaveData : BadgeSaveData?) : BadgeAwardData?
	local Entry = FindBadgeEntry(badgeId, badgeSaveData)

	if not Entry then
		return nil
	end

	return table.clone(Entry)
end

return Badges
