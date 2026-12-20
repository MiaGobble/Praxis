local DialogueTree = require("@pkg/DialogueTree")

const PLAYER = "Player" :: any

local function Greeting(self : any, player : Player) : string
	return if self:Recall(player, "HasMet") then "Hello again!" else "Nice to meet you!"
end

local function CreateTree() : any
	return DialogueTree.new({
		CharacterName = "Joe",

		DialogueTreeData = {
			Text = "Hello!",
			Options = {
				{
					Input = "Tell me more",
					Response = {Text = {"Sure!", "I am blue.", "That's all!"}, Options = {{Input = "Bye"}}},
				},
				{Input = "Bye"},
			},
		},
	})
end

-- Starts a conversation and records each line Joe says
local function Converse(tree : any, memory : {[any] : any}?) : {string}
	local Lines = {}

	tree:Converse(PLAYER, memory):Connect(function(text : string)
		table.insert(Lines, text)
	end)

	task.wait()

	return Lines
end

it("shows the first line once the conversation starts", function()
	local Lines = Converse(CreateTree())

	expect(Lines).toEqual({"Hello!"})
end)

it("follows the picked option's response", function()
	local Tree = CreateTree()
	local Lines = Converse(Tree)

	Tree:Respond(PLAYER, 1)

	expect(Lines[2]).toBe("Sure!")
end)

it("shows multi-line text one line at a time, then the real options", function()
	local Tree = CreateTree()
	local Lines = Converse(Tree)
	local LastOptions = nil

	Tree.Sessions[PLAYER].ShowNext:Connect(function(_, options)
		LastOptions = options
	end)

	Tree:Respond(PLAYER, 1)
	expect(LastOptions[1].Input).toBe("...")

	Tree:Respond(PLAYER, 1)
	Tree:Respond(PLAYER, 1)

	expect(Lines).toEqual({"Hello!", "Sure!", "I am blue.", "That's all!"})
	expect(LastOptions[1].Input).toBe("Bye")
end)

it("ends the conversation on an option without a response", function()
	local Tree = CreateTree()
	Converse(Tree)

	Tree:Respond(PLAYER, 2)

	expect(Tree.Sessions[PLAYER]).toBeNil()
end)

it("ends the conversation when responding with nil", function()
	local Tree = CreateTree()
	Converse(Tree)

	Tree:Respond(PLAYER, nil)

	expect(Tree.Sessions[PLAYER]).toBeNil()
end)

it("warns when the picked option does not exist", function()
	local Tree = CreateTree()
	Converse(Tree)

	Tree:Respond(PLAYER, 5)

	expect(TakeWarns()[1]).toContain("option 5")
end)

it("computes text from functions and memory", function()
	local Tree = DialogueTree.new({
		CharacterName = "Joe",
		DialogueTreeData = {Text = Greeting, Options = {}},
	})

	expect(Converse(Tree, {HasMet = true})).toEqual({"Hello again!"})
end)

it("refuses a second conversation with the same player", function()
	local Tree = CreateTree()
	Converse(Tree)

	expect(Tree:Converse(PLAYER)).toBeNil()
	expect(TakeWarns()[1]).toContain("already has active session")
end)

it("remembers, recalls, and forgets per session", function()
	local Tree = CreateTree()
	Converse(Tree)

	Tree:Remember(PLAYER, "Mood", "Happy")
	expect(Tree:Recall(PLAYER, "Mood")).toBe("Happy")

	Tree:Forget(PLAYER, "Mood")
	expect(Tree:Recall(PLAYER, "Mood")).toBeNil()
end)

it("warns when a player without a session is used", function()
	local Tree = CreateTree()

	Tree:Respond(PLAYER, 1)
	Tree:End(PLAYER)

	expect(Tree:Recall(PLAYER, "Mood")).toBeNil()
	expect(#TakeWarns()).toBe(3)
end)

it("clears every session", function()
	local Tree = CreateTree()
	Converse(Tree)

	Tree:ClearSessions()

	expect(next(Tree.Sessions)).toBeNil()
end)
