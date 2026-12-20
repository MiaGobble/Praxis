local Letterbox = require("@pkg/Letterbox")

const ReplicatedStorage = game:GetService("ReplicatedStorage")

local function Connect(namespace : string) : (any, any, Player)
	local Player = AddPlayer(1)
	local Net = Letterbox.new(workspace, namespace)
	local Client = CreateClient(Player)
	local ClientNet = Client.require("@pkg/Letterbox").new(workspace, namespace)

	return Net, ClientNet, Player
end

describe("new", function()
	it("creates its folder under ReplicatedStorage", function()
		local Net = Letterbox.new()

		expect(ReplicatedStorage:FindFirstChild("__letterbox")).toBeTruthy()

		Net:Destroy()

		expect(ReplicatedStorage:FindFirstChild("__letterbox")).toBeNil()
	end)

	it("errors on a namespace already in use", function()
		Letterbox.new(workspace, "Taken")

		expect(function()
			Letterbox.new(workspace, "Taken")
		end).toThrow("already in use")
	end)

	it("replaces a folder left behind by an earlier session", function()
		local Stale = Instance.new("Folder")
		Stale.Name = "Stale"
		Stale.Parent = workspace

		Letterbox.new(workspace, "Stale")

		expect(workspace:FindFirstChild("Stale") == Stale).toBe(false)
	end)

	it("names remotes by declaration order", function()
		local Net = Letterbox.new(workspace, "Order")

		Net:RemoteSignal()
		Net:UnreliableRemoteSignal()
		Net:RemoteFunction()

		local Folder = workspace.Order

		expect(Folder["0"].ClassName).toBe("RemoteEvent")
		expect(Folder["1"].ClassName).toBe("UnreliableRemoteEvent")
		expect(Folder["2"].ClassName).toBe("RemoteFunction")
	end)
end)

describe("RemoteSignal", function()
	it("sends Client → Server with the player first", function()
		local Net, ClientNet = Connect("Test1")
		local Signal, ClientSignal = Net:RemoteSignal(), ClientNet:RemoteSignal()
		local Received = nil

		Signal:ConnectServer(function(player, message)
			Received = {player.UserId, message}
		end)

		ClientSignal:FireServer("Hello")

		expect(Received).toEqual({1, "Hello"})
	end)

	it("sends Server → Client to one player or to all", function()
		local Net, ClientNet, Player = Connect("Test2")
		local Signal, ClientSignal = Net:UnreliableRemoteSignal(), ClientNet:UnreliableRemoteSignal()
		local Received = {}

		ClientSignal:ConnectClient(function(message)
			table.insert(Received, message)
		end)

		Signal:FireClient(AddPlayer(2), "Other")
		Signal:FireClient(Player, "Mine")
		Signal:FireAll("Everyone")

		expect(Received).toEqual({"Mine", "Everyone"})
	end)

	it("guards each method to its realm", function()
		local Net, ClientNet = Connect("Test3")
		local Signal, ClientSignal = Net:RemoteSignal(), ClientNet:RemoteSignal()

		expect(function()
			Signal:FireServer()
		end).toThrow("only be called on the client")

		expect(function()
			ClientSignal:FireAll()
		end).toThrow("only be called on the server")
	end)
end)

describe("RemoteFunction", function()
	it("returns the server's answer to the client", function()
		local Net, ClientNet = Connect("Test4")
		local Function, ClientFunction = Net:RemoteFunction(), ClientNet:RemoteFunction()

		Function:OnServerInvoke(function(player, item)
			return `{player.UserId} bought {item}`
		end)

		expect(ClientFunction:InvokeServer("Sword")).toBe("1 bought Sword")
	end)

	it("guards each method to its realm", function()
		local Net, ClientNet = Connect("Test5")
		local Function, ClientFunction = Net:RemoteFunction(), ClientNet:RemoteFunction()

		expect(function()
			Function:InvokeServer()
		end).toThrow("only be called on the client")

		expect(function()
			ClientFunction:OnServerInvoke(print)
		end).toThrow("only be called on the server")
	end)
end)

it("errors when the client declares remotes in a different order", function()
	local Net, ClientNet = Connect("Test6")
	Net:RemoteSignal()

	expect(function()
		ClientNet:RemoteFunction()
	end).toThrow("Declare remotes in the same order")
end)

it("cannot be destroyed from the client", function()
	local _, ClientNet = Connect("Test7")

	expect(function()
		ClientNet:Destroy()
	end).toThrow("only be called on the server")
end)
