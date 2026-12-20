local Boosters = {}

-- Types
type BoosterDataCore = {
	ScoreId : string,
	BoostMultiplier : number,
	StackMethod : "AddTime" | "Separate",
	TotalTime : number,
}

type BoosterDataInput = BoosterDataCore & {
	BoosterId : string,
}

-- Services
const RunService = game:GetService("RunService")

-- Imports
local Signal = require("@pkg/Signal")
local Bucket = require("@pkg/Bucket")

-- Types extended
export type BoosterData = BoosterDataInput & {
	StartingTime : number,
	Bucket : any,
	[number] : BoosterDataInput & {
		StartingTime : number,
		Bucket : Bucket.Bucket,
	},
}

Boosters.BoosterApplied = Signal.new()
Boosters.BoosterEnded = Signal.new()

-- Variables
local ActiveBoosters : {[Player] : BoosterData} = {}

function Boosters.ApplyBooster(player : Player, boosterData : BoosterDataInput)
	if not ActiveBoosters[player] then
		ActiveBoosters[player] = {} :: any
	end

	if boosterData.StackMethod == "AddTime" then
		for _, thisData : BoosterData in ActiveBoosters[player] do
			if thisData.BoosterId == boosterData.BoosterId then
				if thisData.StackMethod ~= "AddTime" then
					error("Mismatched stack methods for boosters")
				end

				thisData.TotalTime += boosterData.TotalTime
				return
			end
		end
	end

	local ThisBucket = Bucket.new()

	local Data = {
		ScoreId = boosterData.ScoreId,
		BoostMultiplier = boosterData.BoostMultiplier,
		BoosterId = boosterData.BoosterId,
		StackMethod = boosterData.StackMethod,
		TotalTime = boosterData.TotalTime,
		StartingTime = os.clock(),
		Bucket = ThisBucket,
	}

	ThisBucket:Add(RunService.Heartbeat:Connect(function()
		if os.clock() - Data.StartingTime >= Data.TotalTime then
			ThisBucket:Destroy()
		end
	end))

	ThisBucket:Add(player.AncestryChanged:Connect(function()
		task.defer(function()
			if not player.Parent then
				ThisBucket:Destroy()
			end
		end)
	end))

	ThisBucket:Add(function()
		if not player.Parent then
			ActiveBoosters[player] = nil
			return
		end

		local Index = table.find(ActiveBoosters[player], Data)

		if not Index then
			return
		end

		table.remove(ActiveBoosters[player], Index)

		if #ActiveBoosters[player] == 0 then
			ActiveBoosters[player] = nil
		end

		Boosters.BoosterEnded:Fire(player, Data)
	end)

	table.insert(ActiveBoosters[player], Data)
	Boosters.BoosterApplied:Fire(player, Data)
end

function Boosters.GetActiveBoosters(player : Player) : BoosterData
	return ActiveBoosters[player] or {} :: any
end

function Boosters.GetTimeLeftForBooster(player : Player, boosterId : string) : number
	if not ActiveBoosters[player] then
		return 0
	end

	local MaxTimeLeft = 0

	for _, boosterData : BoosterData in ActiveBoosters[player] do
		if boosterData.BoosterId == boosterId then
			local TimePassed = os.clock() - boosterData.StartingTime
			local TimeLeft = boosterData.TotalTime - TimePassed
			MaxTimeLeft = math.max(TimeLeft, MaxTimeLeft)
		end
	end

	return MaxTimeLeft
end

function Boosters.IsBoosterActive(player : Player, boosterId : string) : boolean
	return Boosters.GetTimeLeftForBooster(player, boosterId) > 0
end

function Boosters.GetScoreMultiplier(player : Player, scoreId : string) : number
	if not ActiveBoosters[player] then
		return 1
	end

	local Multiplier = 1

	for _, boosterData : BoosterData in ActiveBoosters[player] do
		if boosterData.ScoreId == scoreId then
			Multiplier *= boosterData.BoostMultiplier
		end
	end

	return Multiplier
end

return Boosters
