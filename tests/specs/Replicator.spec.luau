local Replicator = require("@pkg/Replicator")
local SerDes = require("@pkg/SerDes")

const REMOTE_NAMES = {"MainRemote", "RequestAllDataRemote"}

local ServerPackage = game.ReplicatedStorage.Packages.Replicator

Replicator.initServer()

local function Tick()
	Advance(1)
	Step()
end

local function DecodedFires(player : Player) : {any}
	local Decoded = {}

	for _, fire in StateOf(ServerPackage.MainRemote).ClientFires or {} do
		if fire.Player ~= player then
			continue
		end

		table.insert(Decoded, {fire.Arguments[1], SerDes.DeserializeFromBuffer(fire.Arguments[2])})
	end

	return Decoded
end

-- The client finds the remotes under its own copy of the package, so they visit it while it starts
local function StartClient(player : Player) : any
	local Client = CreateClient(player)
	local ClientReplicator = Client.require("@pkg/Replicator")
	local ClientPackage = Client.game.ReplicatedStorage.Packages.Replicator

	for _, name in REMOTE_NAMES do
		ServerPackage[name].Parent = ClientPackage
	end

	ClientReplicator.initClient()

	for _, name in REMOTE_NAMES do
		ClientPackage[name].Parent = ServerPackage
	end

	return ClientReplicator
end

describe("Server", function()
	it("errors on a second init or a reused identifier", function()
		expect(function()
			Replicator.initServer()
		end).toThrow("already been initialized")

		Replicator.new("Reused", {})

		expect(function()
			Replicator.new("Reused", {})
		end).toThrow("already in use")
	end)

	it("finds replicators by identifier", function()
		local Created = Replicator.new("Found", {})

		expect(Replicator.getReplicator("Found")).toBe(Created)
		expect(Replicator.waitForReplicator("Found")).toBe(Created)
		expect(Replicator.getReplicator("Missing")).toBeNil()
	end)

	it("sets nested paths and fires Changed", function()
		local Stats = Replicator.new("Nested", {Coins = 0})
		local Changed = nil

		Stats.Changed:Connect(function(path, value)
			Changed = {path, value}
		end)

		Stats:Set({"Upgrades", "Speed"}, 2)

		expect(Stats:Get()).toEqual({Coins = 0, Upgrades = {Speed = 2}})
		expect(Changed).toEqual({{"Upgrades", "Speed"}, 2})
	end)

	it("replaces the whole state on an empty path", function()
		local Stats = Replicator.new("Whole", {Coins = 0})

		Stats:Set({}, {Gems = 1})

		expect(Stats:Get()).toEqual({Gems = 1})
	end)

	it("sends the full state on subscribe, then each change, on the next tick", function()
		local Player = AddPlayer(1)
		local Stats = Replicator.new("Subscribed", {Coins = 0})

		Stats:Subscribe(Player)
		Tick()
		Stats:Set({"Coins"}, 5)

		expect(#DecodedFires(Player)).toBe(1)

		Tick()

		expect(DecodedFires(Player)).toEqual({
			{"Subscribed", {Path = {}, Value = {Coins = 0}}},
			{"Subscribed", {Path = {"Coins"}, Value = 5}},
		})
	end)

	it("waits for the tick rate between sends", function()
		local Player = AddPlayer(1)
		local Stats = Replicator.new("Throttled", {})

		Tick()
		Stats:Subscribe(Player)
		Step()

		expect(#DecodedFires(Player)).toBe(0)
	end)

	it("stops sending after unsubscribe", function()
		local Player = AddPlayer(1)
		local Stats = Replicator.new("Unsubscribed", {})

		Stats:Subscribe(Player)
		Tick()
		Stats:Unsubscribe(Player)
		Stats:Set({"Coins"}, 1)
		Tick()

		expect(#DecodedFires(Player)).toBe(1)
	end)

	it("subscribes current and future players with SubscribeAll", function()
		local Existing = AddPlayer(1)
		local Stats = Replicator.new("Everyone", {})

		Stats:SubscribeAll()
		local Joined = AddPlayer(2)

		expect(table.find(Stats.SubscribedPlayers, Existing)).toBeTruthy()
		expect(table.find(Stats.SubscribedPlayers, Joined)).toBeTruthy()

		Stats:Destroy()
	end)

	it("forgets its identifier and freezes on Destroy", function()
		local Stats = Replicator.new("Destroyed", {})

		Stats:Destroy()

		expect(Replicator.getReplicator("Destroyed")).toBeNil()
		expect(table.isfrozen(Stats)).toBe(true)
	end)

	it("sends every queued change in one tick", function()
		local Player = AddPlayer(1)
		local Stats = Replicator.new("Queued", {})

		Stats:Subscribe(Player)
		Stats:Set({"A"}, 1)
		Stats:Set({"B"}, 2)
		Tick()

		expect(#DecodedFires(Player)).toBe(3)
	end)
end)

describe("Client", function()
	it("errors when started in the wrong realm", function()
		expect(function()
			Replicator.initClient()
		end).toThrow("must be called on the client")
	end)

	it("receives the full state when it starts", function()
		local Player = AddPlayer(1)
		local Stats = Replicator.new("Joined", {Coins = 3})
		Stats:Subscribe(Player)

		local ClientReplicator = StartClient(Player)

		expect(ClientReplicator.getReplicator("Joined"):Get()).toEqual({Coins = 3})
	end)

	it("applies changes and fires Changed", function()
		local Player = AddPlayer(1)
		local Stats = Replicator.new("Live", {})
		local ClientReplicator = StartClient(Player)

		Stats:Subscribe(Player)
		Tick()

		local ClientStats = ClientReplicator.getReplicator("Live")
		local Changed = nil

		ClientStats.Changed:Connect(function(path, value)
			Changed = {path, value}
		end)

		Stats:Set({"Upgrades", "Speed"}, 2)
		Tick()

		expect(ClientStats:Get()).toEqual({Upgrades = {Speed = 2}})
		expect(Changed).toEqual({{"Upgrades", "Speed"}, 2})
	end)

	it("only gets the full state once per player", function()
		local Player = AddPlayer(1)
		Replicator.new("Once", {}):Subscribe(Player)

		StartClient(Player)
		local Fires = #DecodedFires(Player)
		StartClient(Player)

		expect(#DecodedFires(Player)).toBe(Fires)
	end)
end)
