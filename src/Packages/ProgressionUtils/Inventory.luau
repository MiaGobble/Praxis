local Inventory = {}

-- Types
type ItemDataInput = {
	ItemId : string,
	[string] : any,
}

export type ItemData = ItemDataInput & {
	Quantity : number,
}

export type InventoryData = {
	Items : {ItemData},
}

-- Services
const HttpService = game:GetService("HttpService")

-- Imports
local Typer = require("@pkg/Typer")

function Inventory.AddItemToInventory(inventoryData : InventoryData, itemData : ItemDataInput, maxStack : number) : InventoryData
	Typer.TupleAssertion("table", "string")(itemData, itemData.ItemId)

	if not maxStack then
		maxStack = 1
	end

	local OpenStack = nil

	for _, thisItem : ItemData in inventoryData.Items do
		if thisItem.ItemId == itemData.ItemId and thisItem.Quantity < maxStack then
			if OpenStack and OpenStack.Quantity < thisItem.Quantity then
				continue
			end

			OpenStack = thisItem
		end
	end

	if OpenStack then
		OpenStack.Quantity += 1
	else
		itemData = table.clone(itemData)
		itemData.Quantity = 1
		table.insert(inventoryData.Items, itemData)
	end

	return inventoryData
end

function Inventory.RemoveItemFromInventory(inventoryData : InventoryData, itemId : string) : InventoryData
	local OpenStack = nil

	for _, thisItem : ItemData in inventoryData.Items do
		if thisItem.ItemId == itemId then
			if OpenStack and OpenStack.Quantity < thisItem.Quantity then
				continue
			end

			OpenStack = thisItem
		end
	end

	if not OpenStack then
		warn("OpenStack is missing")
		return inventoryData
	end

	if OpenStack.Quantity > 1 then
		OpenStack.Quantity -= 1
	else
		table.remove(inventoryData.Items, table.find(inventoryData.Items, OpenStack))
	end

	return inventoryData
end

function Inventory.DoesOwnItem(inventoryData : InventoryData, itemId : string) : boolean
	for _, thisItem : ItemData in inventoryData.Items do
		if thisItem.ItemId == itemId then
			return true
		end
	end

	return false
end

function Inventory.GetBlankInventoryData() : InventoryData
	local InventoryData : InventoryData = {
		Items = {},
	}

	return InventoryData
end

function Inventory.SerializeInventory(inventoryData : InventoryData) : string
	return HttpService:JSONEncode(inventoryData)
end

function Inventory.UnserializeInventory(serializedData : string) : InventoryData
	return HttpService:JSONDecode(serializedData)
end

return Inventory
