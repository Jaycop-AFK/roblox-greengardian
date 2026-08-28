local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local ShopService = {}
local PlayerDataService
local terminal
local openRemote
local sessions = {}
local busy = {}

local function isNear(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and terminal and (root.Position - terminal.Position).Magnitude <= Config.Shop.InteractDistance + 3
end

local function priceFor(item, level)
	return item.BasePrice + item.PriceStep * level
end

local function catalogPayload(profile)
	local catalog = {}
	for _, itemId in ipairs({ "Backpack", "EcoBonus" }) do
		local item = Config.Shop.Catalog[itemId]
		local level = profile.Upgrades[itemId] or 0
		table.insert(catalog, {
			Id = item.Id,
			DisplayName = item.DisplayName,
			Description = item.Description,
			Level = level,
			MaxLevel = item.MaxLevel,
			Price = level < item.MaxLevel and priceFor(item, level) or 0,
		})
	end
	return catalog
end

local function openShop(player)
	if not isNear(player) then return end
	local profile = PlayerDataService:GetProfile(player)
	if not profile then return end
	local token = HttpService:GenerateGUID(false)
	sessions[player] = { Token = token, ExpiresAt = os.clock() + 120 }
	openRemote:FireClient(player, {
		Token = token,
		Coins = profile.Coins,
		Catalog = catalogPayload(profile),
	})
end

local function purchase(player, token, itemId)
	if busy[player] then return { Success = false, Error = "Busy" } end
	local session = sessions[player]
	if type(token) ~= "string" or type(itemId) ~= "string" or not session or session.Token ~= token or session.ExpiresAt < os.clock() or not isNear(player) then
		return { Success = false, Error = "InvalidSession" }
	end
	local item = Config.Shop.Catalog[itemId]
	local profile = PlayerDataService:GetProfile(player)
	if not item or not profile then return { Success = false, Error = "InvalidItem" } end
	local level = profile.Upgrades[itemId] or 0
	if level >= item.MaxLevel then return { Success = false, Error = "MaxLevel" } end
	local price = priceFor(item, level)
	if profile.Coins < price then return { Success = false, Error = "NotEnoughCoins" } end

	busy[player] = true
	PlayerDataService:Update(player, function(current)
		current.Coins -= price
		current.Upgrades[itemId] = level + 1
		if itemId == "Backpack" then
			current.Inventory.Capacity = Config.Inventory.DefaultCapacity + (level + 1) * item.CapacityPerLevel
		end
	end)
	busy[player] = nil
	PlayerDataService:Notify(player, string.format("อัปเกรด %s เป็น Lv.%d แล้ว!", item.DisplayName, level + 1), "Success")
	PlayerDataService:Feedback(player, { Kind = "Purchase", Text = item.DisplayName })
	print(string.format("[Shop] %s purchased %s level %d", player.Name, itemId, level + 1))
	return {
		Success = true,
		Coins = profile.Coins,
		Catalog = catalogPayload(profile),
	}
end

function ShopService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	local RemoteService = dependencies.RemoteService
	openRemote = RemoteService:Get(Config.Remotes.ShopOpen)
	RemoteService:Get(Config.Remotes.ShopPurchase).OnServerInvoke = purchase
	terminal = Workspace:WaitForChild("GreenGuardianWorld"):WaitForChild("Zones"):WaitForChild("City"):WaitForChild("UpgradeShop"):WaitForChild("Terminal")
	local prompt = terminal:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
	prompt.ActionText = "เปิดร้าน"
	prompt.ObjectText = "ร้านอัปเกรด Eco"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Shop.InteractDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = terminal
	prompt.Triggered:Connect(openShop)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		busy[player] = nil
	end)
	print("[Shop] Upgrade shop ready")
end

return ShopService
