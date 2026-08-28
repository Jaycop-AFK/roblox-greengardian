local InventoryService = {}
local PlayerDataService

local function totalItems(profile)
	local total = 0
	for _, amount in pairs(profile.Inventory.Items) do
		total += amount
	end
	return total
end

function InventoryService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
end

function InventoryService:Add(player, itemId, amount)
	amount = amount or 1
	local profile = PlayerDataService:GetProfile(player)
	if not profile then
		return false, "DataNotReady"
	end

	if totalItems(profile) + amount > profile.Inventory.Capacity then
		return false, "InventoryFull"
	end

	PlayerDataService:Update(player, function(current)
		current.Inventory.Items[itemId] = (current.Inventory.Items[itemId] or 0) + amount
	end)
	return true
end

function InventoryService:DrainAll(player)
	local profile = PlayerDataService:GetProfile(player)
	if not profile then
		return false, "DataNotReady", 0, {}
	end

	local count = totalItems(profile)
	if count <= 0 then
		return false, "InventoryEmpty", 0, {}
	end

	local drained = table.clone(profile.Inventory.Items)
	PlayerDataService:Update(player, function(current)
		current.Inventory.Items = {}
	end)
	return true, nil, count, drained
end

return InventoryService
