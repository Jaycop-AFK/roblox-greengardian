local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local AdminCommandService = {}
local PlayerDataService
local EventService

local function isAdmin(player)
	if RunService:IsStudio() and Config.Admin.AllowAllInStudio then return true end
	for _, userId in ipairs(Config.Admin.UserIds) do
		if player.UserId == userId then return true end
	end
	return false
end

local function boundedNumber(value)
	local number = tonumber(value)
	if not number then return nil end
	return math.clamp(math.floor(number), 0, Config.Admin.MaxGrant)
end

local function execute(player, message)
	local prefix = message:sub(1, 3):lower()
	if (prefix ~= "/gg" and prefix ~= "!gg") or not isAdmin(player) then return end
	local parts = string.split(message, " ")
	local command = (parts[2] or "help"):lower()

	if command == "help" then
		PlayerDataService:Notify(player, "!gg coins N • eco N • emptybag • event • story2 • story3 • unlockall • stats", "Info")
	elseif command == "coins" or command == "eco" then
		local amount = boundedNumber(parts[3])
		if not amount then
			PlayerDataService:Notify(player, "กรุณาใส่จำนวน 0-" .. Config.Admin.MaxGrant, "Warning")
			return
		end
		PlayerDataService:Update(player, function(profile)
			if command == "coins" then profile.Coins += amount else profile.EcoPoints += amount end
		end)
		PlayerDataService:Notify(player, string.format("Admin: เพิ่ม %s +%d", command, amount), "Success")
	elseif command == "emptybag" then
		PlayerDataService:Update(player, function(profile) profile.Inventory.Items = {} end)
		PlayerDataService:Notify(player, "Admin: ล้างกระเป๋าแล้ว", "Info")
	elseif command == "event" then
		EventService:StartCleanupRush()
		PlayerDataService:Notify(player, "Admin: เริ่ม Cleanup Rush", "Success")
	elseif command == "story2" then
		PlayerDataService:Update(player, function(profile)
			profile.Story = { Chapter = 2, Step = 1, Completed = false }
			profile.EcoPoints = math.max(profile.EcoPoints, 400)
			profile.UnlockedZones.Factory = true
			profile.UnlockedZones.River = true
		end)
		PlayerDataService:Notify(player, "Admin: พร้อมทดสอบ Story Chapter 2 แล้ว", "Success")
	elseif command == "story3" then
		PlayerDataService:Update(player, function(profile)
			profile.Story = { Chapter = 3, Step = 1, Completed = false }
			profile.EcoPoints = math.max(profile.EcoPoints, 400)
			for _, definition in ipairs(Config.Zones) do
				profile.UnlockedZones[definition.Id] = true
			end
		end)
		PlayerDataService:Notify(player, "Admin: พร้อมทดสอบ Story Chapter 3 แล้ว", "Success")
	elseif command == "unlockall" then
		-- ใช้ทดสอบเครื่องแต่งตัวที่ล็อกด้วย achievement โดยไม่ต้องเก็บขยะ 100 ชิ้นจริง
		PlayerDataService:Update(player, function(profile)
			for _, definition in ipairs(Config.Progression.Achievements) do
				profile.Achievements[definition.Id] = true
			end
			profile.Coins = math.max(profile.Coins, 20000)
		end)
		PlayerDataService:Notify(player, "Admin: ปลดล็อก Achievement ทั้งหมด + Coins 20,000", "Success")
	elseif command == "stats" then
		local state = PlayerDataService:GetSnapshot(player)
		if state then
			PlayerDataService:Notify(player, string.format("Trash %d • Recycled %d • Bag %d/%d", state.Stats.TrashCollected, state.Stats.Recycled, state.InventoryCount, state.InventoryCapacity), "Info")
		end
	else
		PlayerDataService:Notify(player, "ไม่รู้จักคำสั่ง ใช้ !gg help", "Warning")
	end
	print(string.format("[Admin] %s used: %s", player.Name, message))
end

local function connectPlayer(player)
	player.Chatted:Connect(function(message) execute(player, message) end)
	if isAdmin(player) then print("[Admin] Authorized:", player.Name) end
end

function AdminCommandService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	EventService = dependencies.EventService
	Players.PlayerAdded:Connect(connectPlayer)
	for _, player in ipairs(Players:GetPlayers()) do connectPlayer(player) end
	print("[Admin] Permission-gated commands ready")
end

return AdminCommandService
