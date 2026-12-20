local ProgressionUtils = require("@pkg/ProgressionUtils")

local Quests = ProgressionUtils.Quests
local Scores = ProgressionUtils.Scores
local Boosters = ProgressionUtils.Boosters
local Inventory = ProgressionUtils.Inventory

local SavedScores = {}

local function SetScore(player : Player, scoreType : string, value : number)
	SavedScores[`{player.UserId}/{scoreType}`] = value
end

local function GetScore(player : Player, scoreType : string) : number
	return SavedScores[`{player.UserId}/{scoreType}`] or 0
end

local function MakeQuest(questId : string, isInOrder : boolean) : any
	return Quests.MakeQuest({
		QuestId = questId,
		RequireStepsInOrder = isInOrder,
		QuestSteps = {{MaxProgressionAmount = 2}, {MaxProgressionAmount = 1}},
	} :: any)
end

local function Booster(boosterId : string, stackMethod : "AddTime" | "Separate", multiplier : number?) : any
	return {
		BoosterId = boosterId,
		ScoreId = "Coins",
		BoostMultiplier = multiplier or 2,
		StackMethod = stackMethod,
		TotalTime = 10,
	}
end

local function Wait(seconds : number)
	Advance(seconds)
	Step()
end

describe("Quests", function()
	it("requires the core quest fields", function()
		expect(function()
			Quests.MakeQuest({QuestId = "Broken", QuestSteps = {{}}} :: any)
		end).toThrow("requires index RequireStepsInOrder")

		expect(function()
			Quests.MakeQuest({QuestId = "Broken", RequireStepsInOrder = false, QuestSteps = {{}}} :: any)
		end).toThrow("requires index MaxProgressionAmount")
	end)

	it("starts a quest once", function()
		local Quest = MakeQuest("Started", false)
		local Progress = Quest.Start(AddPlayer(1), Quests.GetBlankProgressTable())

		expect(Progress.QuestsInProgress[1].StepProgress).toEqual({0, 0})

		expect(function()
			Quest.Start(AddPlayer(1), Progress)
		end).toThrow("already in progress")
	end)

	it("caps progress at each step's maximum", function()
		local Player = AddPlayer(1)
		local Quest = MakeQuest("Capped", false)
		local Progress = Quest.Start(Player, Quests.GetBlankProgressTable())

		Quest.MakeProgress(Player, Progress, 1, 5)

		expect(Progress.QuestsInProgress[1].StepProgress[1]).toBe(2)
		expect(Progress.QuestsInProgress[1].PercentCompleted).toBe(0.5)
	end)

	it("ignores out-of-order progress when steps are in order", function()
		local Player = AddPlayer(1)
		local Quest = MakeQuest("Ordered", true)
		local Progress = Quest.Start(Player, Quests.GetBlankProgressTable())

		Quest.MakeProgress(Player, Progress, 2, 1)

		expect(Progress.QuestsInProgress[1].StepProgress[2]).toBe(0)
	end)

	it("completes the quest, fires OnComplete and gives the reward", function()
		local Player = AddPlayer(1)
		local Rewarded = nil
		local Completed = nil

		local Quest = Quests.MakeQuest({
			QuestId = "Rewarded",
			RequireStepsInOrder = false,
			QuestSteps = {{MaxProgressionAmount = 1}},
			QuestReward = function(player)
				Rewarded = player
			end,
		} :: any)

		Quest.OnComplete:Connect(function(player)
			Completed = player
		end)

		local Progress = Quest.Start(Player, Quests.GetBlankProgressTable())
		Quest.MakeProgress(Player, Progress, 1, 1)

		expect(Quests.HasCompletedQuest(Progress, "Rewarded")).toBe(true)
		expect(#Progress.QuestsInProgress).toBe(0)
		expect(Completed).toBe(Player)
		expect(Rewarded).toBe(Player)
	end)

	it("errors on progress for a quest that was not started", function()
		expect(function()
			MakeQuest("NotStarted", false).MakeProgress(AddPlayer(1), Quests.GetBlankProgressTable(), 1, 1)
		end).toThrow("wasn't started")
	end)

	it("serializes progress through JSON", function()
		local Progress = MakeQuest("Serialized", false).Start(AddPlayer(1), Quests.GetBlankProgressTable())

		expect(Quests.DeserializeProgressTable(Quests.SerializeProgressTable(Progress))).toEqual(Progress)
	end)

	xit("fires OnStepIncrement when a step makes progress", function()
		local Player = AddPlayer(1)
		local Quest = MakeQuest("Incremented", false)
		local Increments = 0

		Quest.OnStepIncrement:Connect(function()
			Increments += 1
		end)

		Quest.MakeProgress(Player, Quest.Start(Player, Quests.GetBlankProgressTable()), 1, 1)

		expect(Increments).toBe(1)
	end)
end)

describe("Scores", function()
	it("errors before its callbacks are declared", function()
		expect(function()
			Scores.AddScoreForPlayerRaw(AddPlayer(1), "Coins", 1)
		end).toThrow()
	end)

	it("errors on a second callback declaration", function()
		Scores.DeclareSetScoreCallback(SetScore)
		Scores.DeclareGetScoreCallback(GetScore)

		expect(function()
			Scores.DeclareSetScoreCallback(SetScore)
		end).toThrow("already exists")
	end)

	it("adds, removes and compares scores", function()
		local Player = AddPlayer(1)
		local Added = nil

		Scores.OnScoreAdded:Once(function(player, scoreType, amount)
			Added = {player, scoreType, amount}
		end)

		Scores.AddScoreForPlayerRaw(Player, "Gems", 10)
		Scores.RemoveScoreForPlayer(Player, "Gems", 4)

		expect(GetScore(Player, "Gems")).toBe(6)
		expect(Added).toEqual({Player, "Gems", 10})
		expect(Scores.HasAtLeast(Player, "Gems", 6)).toBe(true)
		expect(Scores.HasAtLeast(Player, "Gems", 7)).toBe(false)
	end)

	it("rejects fractional amounts and removing below zero", function()
		local Player = AddPlayer(2)

		expect(function()
			Scores.AddScoreForPlayerRaw(Player, "Gems", 1.5)
		end).toThrow("not an integer")

		expect(function()
			Scores.RemoveScoreForPlayer(Player, "Gems", 1)
		end).toThrow("more score than exists")
	end)

	it("multiplies added score by boosters, rounding down", function()
		local Player = AddPlayer(3)

		Boosters.ApplyBooster(Player, Booster("Double", "Separate", 1.5))
		Scores.AddScoreForPlayer(Player, "Coins", 3)
		Scores.AddScoreForPlayerRaw(Player, "Coins", 3)

		expect(GetScore(Player, "Coins")).toBe(7)
	end)
end)

describe("Boosters", function()
	it("multiplies separate boosters together", function()
		local Player = AddPlayer(1)

		Boosters.ApplyBooster(Player, Booster("Separate", "Separate"))
		Boosters.ApplyBooster(Player, Booster("Separate", "Separate", 3))

		expect(Boosters.GetScoreMultiplier(Player, "Coins")).toBe(6)
		expect(Boosters.GetScoreMultiplier(Player, "Gems")).toBe(1)
		expect(#Boosters.GetActiveBoosters(Player)).toBe(2)
	end)

	it("ends after its time and fires BoosterEnded", function()
		local Player = AddPlayer(1)
		local Ended = nil

		Boosters.BoosterEnded:Connect(function(player, data)
			if player == Player then
				Ended = data.BoosterId
			end
		end)

		Boosters.ApplyBooster(Player, Booster("Timed", "Separate"))
		Wait(9)

		expect(Ended).toBeNil()

		Wait(1)

		expect(Ended).toBe("Timed")
		expect(#Boosters.GetActiveBoosters(Player)).toBe(0)
	end)

	it("adds time to a running AddTime booster", function()
		local Player = AddPlayer(1)

		Boosters.ApplyBooster(Player, Booster("Stacked", "AddTime"))
		Boosters.ApplyBooster(Player, Booster("Stacked", "AddTime"))
		Wait(15)

		expect(#Boosters.GetActiveBoosters(Player)).toBe(1)

		Wait(5)

		expect(#Boosters.GetActiveBoosters(Player)).toBe(0)
	end)

	it("errors when AddTime stacks onto a separate booster", function()
		local Player = AddPlayer(1)

		Boosters.ApplyBooster(Player, Booster("Mismatched", "Separate"))

		expect(function()
			Boosters.ApplyBooster(Player, Booster("Mismatched", "AddTime"))
		end).toThrow("Mismatched stack methods")
	end)

	it("clears boosters when the player leaves", function()
		local Player = AddPlayer(1)

		Boosters.ApplyBooster(Player, Booster("Leaving", "Separate"))
		RemovePlayer(Player)
		task.wait()

		expect(#Boosters.GetActiveBoosters(Player)).toBe(0)
	end)

	it("reports no time left without boosters", function()
		local Player = AddPlayer(1)

		expect(Boosters.GetTimeLeftForBooster(Player, "None")).toBe(0)
		expect(Boosters.IsBoosterActive(Player, "None")).toBe(false)
	end)

	xit("reports time left for an active booster", function()
		local Player = AddPlayer(1)

		Boosters.ApplyBooster(Player, Booster("Active", "Separate"))
		Advance(4)

		expect(Boosters.GetTimeLeftForBooster(Player, "Active")).toBe(6)
		expect(Boosters.IsBoosterActive(Player, "Active")).toBe(true)
	end)
end)

describe("Inventory", function()
	it("stacks items up to the max, then starts a new stack", function()
		local Data = Inventory.GetBlankInventoryData()

		for _ = 1, 3 do
			Inventory.AddItemToInventory(Data, {ItemId = "Apple"}, 2)
		end

		expect(Data.Items).toEqual({{ItemId = "Apple", Quantity = 2}, {ItemId = "Apple", Quantity = 1}})
	end)

	it("does not change the item table it was given", function()
		local Apple = {ItemId = "Apple"}

		Inventory.AddItemToInventory(Inventory.GetBlankInventoryData(), Apple, 1)

		expect(Apple.Quantity).toBeNil()
	end)

	it("removes from the smallest stack first", function()
		local Data = {Items = {{ItemId = "Apple", Quantity = 2}, {ItemId = "Apple", Quantity = 1}}}

		Inventory.RemoveItemFromInventory(Data, "Apple")

		expect(Data.Items).toEqual({{ItemId = "Apple", Quantity = 2}})
		expect(Inventory.DoesOwnItem(Data, "Apple")).toBe(true)
		expect(Inventory.DoesOwnItem(Data, "Pear")).toBe(false)
	end)

	it("warns when removing an item it does not have", function()
		Inventory.RemoveItemFromInventory(Inventory.GetBlankInventoryData(), "Pear")

		expect(TakeWarns()[1]).toContain("OpenStack is missing")
	end)

	it("serializes through JSON", function()
		local Data = Inventory.AddItemToInventory(Inventory.GetBlankInventoryData(), {ItemId = "Apple"}, 1)

		expect(Inventory.UnserializeInventory(Inventory.SerializeInventory(Data))).toEqual(Data)
	end)
end)
