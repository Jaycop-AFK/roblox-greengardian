local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlayerDataService = {}
local profiles = {}
local RemoteService
local SaveDataService

local function defaultProfile()
	local firstMission = Config.Missions[1]
	return {
		Version = Config.Data.ProfileVersion,
		Coins = 0,
		EcoPoints = 0,
		Zone = "City",
		Inventory = {
			Capacity = Config.Inventory.DefaultCapacity,
			Items = {},
		},
		Stats = {
			TrashCollected = 0,
			Recycled = 0,
			HazardCollected = 0,
			ZoneTrash = {},
		},
		Mission = {
			Id = firstMission.Id,
			Text = firstMission.Text,
			Progress = 0,
			Goal = firstMission.Goal,
			Completed = false,
		},
		CompletedMissions = {},
		Story = {
			Chapter = 1,
			Step = 1,
			Completed = false,
		},
		Upgrades = {
			Backpack = 0,
			EcoBonus = 0,
		},
		UnlockedZones = {
			City = true,
		},
		Daily = {
			DayKey = 0,
			Challenges = {},
		},
		Achievements = {},
		Weekly = {
			WeekKey = 0,
			Challenges = {},
		},
		Login = {
			LastDayKey = 0,
			Streak = 0,
		},
		Tutorial = {
			SeenGuide = false,
		},
		Cosmetics = {
			Owned = {},
			-- Equipped[Category] = itemId; ว่างไว้แปลว่ายังไม่สวมอะไรในหมวดนั้น
			Equipped = {},
		},
	}
end

local function reconcile(profile, template)
	for key, value in pairs(template) do
		if profile[key] == nil then
			profile[key] = value
		elseif type(value) == "table" and type(profile[key]) == "table" then
			reconcile(profile[key], value)
		end
	end
	return profile
end

local function inventoryCount(profile)
	local total = 0
	for _, amount in pairs(profile.Inventory.Items) do
		total += amount
	end
	return total
end

local function snapshot(profile)
	return {
		Coins = profile.Coins,
		EcoPoints = profile.EcoPoints,
		Zone = profile.Zone,
		Inventory = profile.Inventory.Items,
		InventoryCount = inventoryCount(profile),
		InventoryCapacity = profile.Inventory.Capacity,
		Stats = profile.Stats,
		Mission = profile.Mission,
		Story = profile.Story,
		Upgrades = profile.Upgrades,
		UnlockedZones = profile.UnlockedZones,
		Daily = profile.Daily,
		Achievements = profile.Achievements,
		Weekly = profile.Weekly,
		Login = profile.Login,
		Tutorial = profile.Tutorial,
		Cosmetics = profile.Cosmetics,
	}
end

function PlayerDataService:GetProfile(player)
	return profiles[player]
end

function PlayerDataService:GetSnapshot(player)
	local profile = profiles[player]
	return profile and snapshot(profile) or nil
end

function PlayerDataService:Push(player)
	local state = self:GetSnapshot(player)
	if state then
		RemoteService:Get(Config.Remotes.StateChanged):FireClient(player, state)
	end
end

function PlayerDataService:Update(player, callback)
	local profile = profiles[player]
	if not profile then
		return false
	end

	callback(profile)
	self:Push(player)
	return true
end

function PlayerDataService:Notify(player, message, tone)
	RemoteService:Get(Config.Remotes.Notice):FireClient(player, message, tone or "Info")
end

-- สัญญาณสำหรับเสียงและเอฟเฟกต์ฝั่ง client เท่านั้น ไม่มีผลต่อ state ใด ๆ
-- payload: { Kind = "Collect"|"Recycle"|"Mission"|"Achievement"|"Purchase"|"Travel"|"Denied", Eco = n, Coins = n, Text = s }
function PlayerDataService:Feedback(player, payload)
	RemoteService:Get(Config.Remotes.Feedback):FireClient(player, payload)
end

function PlayerDataService:AddCollectionRewards(player, trashInfo, zoneId)
	return self:Update(player, function(profile)
		profile.Coins += trashInfo.Coins
		profile.EcoPoints += trashInfo.EcoPoints
		profile.Stats.TrashCollected += 1
		if trashInfo.Hazardous then profile.Stats.HazardCollected += 1 end
		profile.Stats.ZoneTrash[zoneId] = (profile.Stats.ZoneTrash[zoneId] or 0) + 1
	end)
end

function PlayerDataService:AddRecyclingRewards(player, count, coins, ecoPoints)
	return self:Update(player, function(profile)
		profile.Coins += coins
		profile.EcoPoints += ecoPoints
		profile.Stats.Recycled += count
	end)
end

local function loadPlayer(player)
	if profiles[player] then
		return
	end

	local loaded, loadSucceeded = SaveDataService:Load(player.UserId)
	if not loadSucceeded then
		warn("[PlayerData] Aborting join after DataStore load failure:", player.Name)
		player:Kick("โหลดข้อมูลไม่สำเร็จ กรุณาลองเข้าเกมใหม่อีกครั้ง")
		return
	end
	if not player.Parent then
		return
	end
	local profile = SaveDataService:Migrate(loaded or {})
	profile = reconcile(profile, defaultProfile())
	profile.Version = Config.Data.ProfileVersion
	local backpackLevel = math.clamp(tonumber(profile.Upgrades.Backpack) or 0, 0, Config.Shop.Catalog.Backpack.MaxLevel)
	profile.Upgrades.Backpack = backpackLevel
	profile.Upgrades.EcoBonus = math.clamp(tonumber(profile.Upgrades.EcoBonus) or 0, 0, Config.Shop.Catalog.EcoBonus.MaxLevel)
	profile.Inventory.Capacity = math.max(profile.Inventory.Capacity, Config.Inventory.DefaultCapacity + backpackLevel * Config.Shop.Catalog.Backpack.CapacityPerLevel)
	profiles[player] = profile
	PlayerDataService:Push(player)
	print("[PlayerData] Ready:", player.Name)
end

local function savePlayer(player)
	local profile = profiles[player]
	if profile then
		SaveDataService:Save(player.UserId, profile)
		profiles[player] = nil
	end
end

function PlayerDataService:Init(dependencies)
	RemoteService = dependencies.RemoteService
	SaveDataService = dependencies.SaveDataService

	RemoteService:Get(Config.Remotes.RequestSnapshot).OnServerInvoke = function(player)
		return self:GetSnapshot(player)
	end

	-- ธงบอกว่าอ่านคู่มือแล้ว เป็นข้อมูล profile ล้วน ๆ ไม่มีรางวัลผูกอยู่ จึงรับตรงนี้ได้
	RemoteService:Get(Config.Remotes.TutorialSeen).OnServerEvent:Connect(function(player)
		self:Update(player, function(profile)
			profile.Tutorial.SeenGuide = true
		end)
	end)

	Players.PlayerAdded:Connect(loadPlayer)
	Players.PlayerRemoving:Connect(savePlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadPlayer, player)
	end

	task.spawn(function()
		while task.wait(Config.Data.AutoSaveSeconds) do
			for player, profile in pairs(profiles) do
				SaveDataService:Save(player.UserId, profile)
			end
		end
	end)

	game:BindToClose(function()
		for player, profile in pairs(profiles) do
			SaveDataService:Save(player.UserId, profile)
		end
	end)
end

return PlayerDataService
