local Badges = require("@pkg/Badges")

const BADGE_ID = 100

const BadgeService = game:GetService("BadgeService")

describe("Ownership", function()
	it("checks save data softly", function()
		expect(Badges.SoftCheckBadgeOwnership(BADGE_ID, {{BadgeId = BADGE_ID}} :: any)).toBe(true)
		expect(Badges.SoftCheckBadgeOwnership(BADGE_ID, {})).toBe(false)
		expect(Badges.SoftCheckBadgeOwnership(BADGE_ID, nil)).toBe(false)
	end)

	it("falls back to BadgeService on a hard check", function()
		local Player = AddPlayer(1)

		expect(Badges.HardCheckBadgeOwnership(Player, BADGE_ID, {})).toBe(false)

		BadgeService:AwardBadgeAsync(Player.UserId, BADGE_ID)

		expect(Badges.HardCheckBadgeOwnership(Player, BADGE_ID, {})).toBe(true)
	end)

	it("errors when BadgeService fails", function()
		StateOf(BadgeService).IsFailing = true

		expect(function()
			Badges.HardCheckBadgeOwnership(AddPlayer(1), BADGE_ID)
		end).toThrow("UserHasBadgeAsync failed")

		StateOf(BadgeService).IsFailing = false
	end)
end)

describe("AwardBadge", function()
	it("awards the badge, saves it, and fires BadgeAwarded", function()
		local Player = AddPlayer(1)
		local SaveData = {}
		local Fired = nil

		Badges.BadgeAwarded:Once(function(player, info)
			Fired = {player, info}
		end)

		local IsAwarded, Info = Badges.AwardBadge(Player, 150, SaveData)

		expect(IsAwarded).toBe(true)
		expect(Info.BadgeId).toBe(150)
		expect(SaveData[1]).toBe(Info)
		expect(BadgeService:UserHasBadgeAsync(Player.UserId, 150)).toBe(true)
		expect(Fired[1]).toBe(Player)
		expect(Fired[2]).toBe(Info)
	end)

	it("numbers each award of a badge", function()
		local _, First = Badges.AwardBadge(AddPlayer(1), 200, {})
		local _, Second = Badges.AwardBadge(AddPlayer(2), 200, {})

		expect(First.SerialNumber).toBe(1)
		expect(Second.SerialNumber).toBe(2)
	end)

	it("does not award a badge twice", function()
		local Player = AddPlayer(1)
		local SaveData = {}

		Badges.AwardBadge(Player, 300, SaveData)
		local IsAwarded, Info = Badges.AwardBadge(Player, 300, SaveData)

		expect(IsAwarded).toBe(false)
		expect(Info.SerialNumber).toBe(1)
		expect(#SaveData).toBe(1)
	end)
end)

describe("Save data", function()
	it("returns copies of saved awards", function()
		local SaveData = {{BadgeId = BADGE_ID, SerialNumber = 1, AwardTimestampUTC = 0}}

		local All = Badges.GetAllAwardedBadges(SaveData)
		local Info = Badges.GetBadgeAwardInfo(BADGE_ID, SaveData) :: any
		Info.SerialNumber = 5

		expect(All).toEqual(SaveData)
		expect(All == SaveData).toBe(false)
		expect(SaveData[1].SerialNumber).toBe(1)
		expect(Badges.GetBadgeAwardInfo(999, SaveData)).toBeNil()
		expect(Badges.GetAllAwardedBadges(nil)).toEqual({})
	end)
end)

it("is empty on the client", function()
	local Client = CreateClient(AddPlayer(1))

	expect(next(Client.require("@pkg/Badges"))).toBeNil()
end)
