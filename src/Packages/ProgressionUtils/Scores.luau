local Scores = {}

-- Imports
local Signal = require("@pkg/Signal")
local Typer = require("@pkg/Typer")
local Boosters = require("./Boosters")

Scores.OnScoreAdded = Signal.new()
Scores.OnScoreRemoved = Signal.new()

-- Set with DeclareSetScoreCallback
Scores.SetScore = (nil :: any) :: ((Player, string, number) -> ())

-- Set with DeclareGetScoreCallback
Scores.GetScore = (nil :: any) :: ((Player, string) -> (number))

local function AssertScoreCallbacks()
	Typer.TupleAssertion("function", "function")(Scores.SetScore, Scores.GetScore)
end

local function AssertScoreAsNumber(value : any)
	Typer.Cast(value)("number")

	if math.round(value) ~= value then
		error("Read score was not an integer")
	end
end

function Scores.DeclareSetScoreCallback(callback : (player : Player, scoreType : string, scoreValue : number) -> nil)
	if Scores.SetScore then
		error("Attempt to declare SetScore callback when it already exists")
	end

	Scores.SetScore = callback
end

function Scores.DeclareGetScoreCallback(callback : (player : Player, scoreType : string) -> nil)
	if Scores.GetScore then
		error("Attempt to declare GetScore callback when it already exists")
	end

	Scores.GetScore = callback
end

function Scores.AddScoreForPlayer(player : Player, scoreType : string, addedAmount : number)
	AssertScoreCallbacks()
	AssertScoreAsNumber(addedAmount)

	local ExistingScore = Scores.GetScore(player, scoreType)

	AssertScoreAsNumber(ExistingScore)

	ExistingScore = math.floor(ExistingScore + addedAmount * Boosters.GetScoreMultiplier(player, scoreType))
	Scores.SetScore(player, scoreType, ExistingScore)
	Scores.OnScoreAdded:Fire(player, scoreType, addedAmount)
end

function Scores.AddScoreForPlayerRaw(player : Player, scoreType : string, addedAmount : number)
	AssertScoreCallbacks()
	AssertScoreAsNumber(addedAmount)

	local ExistingScore = Scores.GetScore(player, scoreType)

	AssertScoreAsNumber(ExistingScore)

	ExistingScore += addedAmount
	Scores.SetScore(player, scoreType, ExistingScore)
	Scores.OnScoreAdded:Fire(player, scoreType, addedAmount)
end

function Scores.RemoveScoreForPlayer(player : Player, scoreType : string, removedAmount : number)
	AssertScoreCallbacks()
	AssertScoreAsNumber(removedAmount)

	local ExistingScore = Scores.GetScore(player, scoreType)

	AssertScoreAsNumber(ExistingScore)

	ExistingScore -= removedAmount

	if ExistingScore < 0 then
		error(`Attempt to remove more score than exists for type {scoreType}`)
	end

	Scores.SetScore(player, scoreType, ExistingScore)
	Scores.OnScoreRemoved:Fire(player, scoreType, removedAmount)
end

function Scores.HasAtLeast(player : Player, scoreType : string, minimum : number) : boolean
	AssertScoreCallbacks()
	AssertScoreAsNumber(minimum)

	local ExistingScore = Scores.GetScore(player, scoreType)

	AssertScoreAsNumber(ExistingScore)

	if ExistingScore >= minimum then
		return true
	end

	return false
end

return Scores
