local Quests = {}

-- Services
const HttpService = game:GetService("HttpService")

-- Imports
local Signal = require("@pkg/Signal")

-- Types extended
export type QuestData = {
	QuestId : string,
	QuestName : string?,
	QuestDescription : string?,
	QuestReward : (player : Player) -> nil,
	RequireStepsInOrder : boolean,

	QuestSteps : {[number] : {
		MaxProgressionAmount : number,
		StepName : string?,
		StepDescription : string?,
	}},
}

export type QuestProgress = {
	CompletedQuestIds : {string},

	QuestsInProgress : {
		{
			QuestId : string,
			StepProgress : {[number] : number},
			StepsCompleted : number,
			PercentCompleted : number,
		}
	},
}

export type Quest = QuestData & {
	OnStepIncrement : Signal.Signal<Player, number>,
	OnStart : Signal.Signal<Player>,
	OnComplete : Signal.Signal<Player>,
	OnStepComplete : Signal.Signal<Player>,

	Start : (player : Player, existingProgress : QuestProgress) -> QuestProgress,
	MakeProgress : (player : Player, existingProgress : QuestProgress, stepProgressed : number, amountProgressed : number) -> QuestProgress,
}

local function RequireIndexes(target : {[any] : any} | {}, indexes : {any}, objectPrefix : string)
	for _, requiredIndex in indexes do
		if target[requiredIndex] == nil then
			error(`{objectPrefix} requires index {requiredIndex}`)
		end
	end
end

function Quests.MakeQuest(questData : QuestData) : Quest
	local Quest = table.clone(questData) :: Quest

	RequireIndexes(questData, {"QuestId", "RequireStepsInOrder", "QuestSteps"}, "Quest")
	RequireIndexes(questData.QuestSteps, {1}, "Quest.QuestSteps")

	for index, questStep in questData.QuestSteps do
		RequireIndexes(questStep, {"MaxProgressionAmount"}, `Quest.QuestSteps[{index}]`)
	end

	Quest.OnStepIncrement = Signal.new()
	Quest.OnStart = Signal.new()
	Quest.OnComplete = Signal.new()
	Quest.OnStepComplete = Signal.new()

	function Quest.Start(player : Player, existingProgress : QuestProgress) : QuestProgress
		if not player then
			error("Can not start quest without player")
		end

		if not existingProgress then
			error("Can not start quest without ExistingProgress")
		end

		for _, questInProgress in existingProgress.QuestsInProgress do
			if questInProgress.QuestId == Quest.QuestId then
				error("Attempt to start a quest already in progress")
			end
		end

		local BlankStepProgress = {}

		for stepIndex, _ in Quest.QuestSteps do
			BlankStepProgress[stepIndex] = 0
		end

		table.insert(existingProgress.QuestsInProgress, {
			QuestId = Quest.QuestId,
			StepProgress = BlankStepProgress,
			StepsCompleted = 0,
			PercentCompleted = 0,
		})

		Quest.OnStart:Fire(player)

		return existingProgress
	end

	function Quest.MakeProgress(player : Player, existingProgress : QuestProgress, stepProgressed : number, amountProgressed : number) : QuestProgress
		if not player then
			error("Can not progress quest without player")
		end

		if not existingProgress then
			error("Can not progress quest without ExistingProgress")
		end

		if not stepProgressed then
			error("Can not progress quest without StepProgressed")
		end

		if not amountProgressed then
			error("Can not progress quest without AmountProgressed")
		end

		local ProgressIndex = nil

		for index, questInProgress in existingProgress.QuestsInProgress do
			if questInProgress.QuestId == Quest.QuestId then
				ProgressIndex = index
				break
			end
		end

		if not ProgressIndex then
			error("Attempt to make progress on a quest that wasn't started")
		end

		local SubTable = existingProgress.QuestsInProgress[ProgressIndex]

		if not SubTable.StepProgress[stepProgressed] then
			error("Attempt to progress quest step that doesn't exist")
		end

		if SubTable.StepProgress[stepProgressed] >= Quest.QuestSteps[stepProgressed].MaxProgressionAmount then
			return existingProgress -- Don't progress a complete step
		end

		if SubTable.StepsCompleted + 1 < stepProgressed and Quest.RequireStepsInOrder then
			return existingProgress -- Don't progress out of order
		end

		local NewAmount = math.min(SubTable.StepProgress[stepProgressed] + amountProgressed, Quest.QuestSteps[stepProgressed].MaxProgressionAmount)

		SubTable.StepProgress[stepProgressed] = NewAmount

		Quest.OnStepIncrement:Fire(player, stepProgressed)

		if NewAmount >= Quest.QuestSteps[stepProgressed].MaxProgressionAmount then
			-- Completed step

			SubTable.StepsCompleted += 1
			SubTable.PercentCompleted = SubTable.StepsCompleted / #Quest.QuestSteps

			Quest.OnStepComplete:Fire(player)

			if SubTable.PercentCompleted == 1 then
				-- Completed quest

				table.insert(existingProgress.CompletedQuestIds, Quest.QuestId)
				table.remove(existingProgress.QuestsInProgress, ProgressIndex)
				Quest.OnComplete:Fire(player)

				if Quest.QuestReward then
					task.spawn(Quest.QuestReward, player)
				end
			end
		end

		return existingProgress
	end

	return Quest
end

function Quests.GetBlankProgressTable() : QuestProgress
	local BlankProgress : QuestProgress = {
		CompletedQuestIds = {},
		QuestsInProgress = {},
	}

	return BlankProgress
end

function Quests.SerializeProgressTable(progress : QuestProgress) : string
	return HttpService:JSONEncode(progress)
end

function Quests.DeserializeProgressTable(progressSerialized : string) : QuestProgress
	return HttpService:JSONDecode(progressSerialized)
end

function Quests.HasCompletedQuest(existingProgress : QuestProgress, questId : string) : boolean
	if table.find(existingProgress.CompletedQuestIds, questId) then
		return true
	end

	return false
end

return Quests
