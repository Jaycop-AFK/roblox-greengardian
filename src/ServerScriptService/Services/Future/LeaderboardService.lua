local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local LeaderboardService = {}
local PlayerDataService
local orderedStore
local cachedTop = {}
local boardLabel
local nameCache = {}

local function canUseDataStore()
	return not RunService:IsStudio() or Config.Data.EnableStudioSave
end

local function getStore()
	if not orderedStore then
		orderedStore = DataStoreService:GetOrderedDataStore(Config.Leaderboard.StoreName)
	end
	return orderedStore
end

local function ensureLeaderstats(player)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end

	local eco = stats:FindFirstChild("Eco")
	if not eco then
		eco = Instance.new("IntValue")
		eco.Name = "Eco"
		eco.Parent = stats
	end

	local coins = stats:FindFirstChild("Coins")
	if not coins then
		coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Parent = stats
	end

	return eco, coins
end

local function syncLeaderstats(player)
	local profile = PlayerDataService:GetProfile(player)
	if not profile then
		return
	end
	local eco, coins = ensureLeaderstats(player)
	eco.Value = math.floor(profile.EcoPoints or 0)
	coins.Value = math.floor(profile.Coins or 0)
end

-- ใน Studio (หรือเมื่อ DataStore ปิด) ใช้ผู้เล่นที่ออนไลน์อยู่แทน เพื่อให้ Play Test เห็นบอร์ดทำงานจริง
local function buildLocalTop()
	local entries = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local profile = PlayerDataService:GetProfile(player)
		if profile then
			table.insert(entries, { Name = player.DisplayName, Eco = math.floor(profile.EcoPoints or 0) })
		end
	end
	table.sort(entries, function(a, b)
		return a.Eco > b.Eco
	end)
	while #entries > Config.Leaderboard.TopCount do
		table.remove(entries)
	end
	return entries
end

local function fetchTop()
	if not canUseDataStore() then
		return buildLocalTop()
	end

	local success, pages = pcall(function()
		return getStore():GetSortedAsync(false, Config.Leaderboard.TopCount)
	end)
	if not success then
		warn("[Leaderboard] Failed to read top entries:", pages)
		return cachedTop
	end

	local entries = {}
	local ok, rows = pcall(function()
		return pages:GetCurrentPage()
	end)
	if not ok then
		warn("[Leaderboard] Failed to read current page:", rows)
		return cachedTop
	end

	for _, row in ipairs(rows) do
		local userId = tonumber(row.key)
		local name = "Guardian"
		if userId then
			-- cache ไว้ เพราะ GetNameFromUserIdAsync เป็น web call และรายชื่อ top ซ้ำเดิมแทบทุกรอบ
			if nameCache[userId] then
				name = nameCache[userId]
			else
				local nameOk, resolved = pcall(function()
					return Players:GetNameFromUserIdAsync(userId)
				end)
				if nameOk and resolved then
					name = resolved
					nameCache[userId] = resolved
				end
			end
		end
		table.insert(entries, { Name = name, Eco = math.floor(row.value or 0) })
	end
	return entries
end

local function renderBoard()
	if not boardLabel then
		return
	end
	if #cachedTop == 0 then
		boardLabel.Text = "ยังไม่มีข้อมูล\nเก็บขยะเพื่อขึ้นอันดับแรก!"
		return
	end

	local lines = {}
	for index, entry in ipairs(cachedTop) do
		table.insert(lines, string.format("%d.  %s  —  %d Eco", index, entry.Name, entry.Eco))
	end
	boardLabel.Text = table.concat(lines, "\n")
end

function LeaderboardService:Refresh()
	cachedTop = fetchTop()
	renderBoard()
end

function LeaderboardService:Publish(userId, ecoPoints)
	if not canUseDataStore() then
		return
	end
	local success, err = pcall(function()
		getStore():SetAsync(tostring(userId), math.floor(ecoPoints or 0))
	end)
	if not success then
		warn("[Leaderboard] Failed to publish score for", userId, err)
	end
end

local function findBoardLabel()
	local world = Workspace:FindFirstChild("GreenGuardianWorld")
	local zones = world and world:FindFirstChild("Zones")
	local city = zones and zones:FindFirstChild("City")
	local board = city and city:FindFirstChild("LeaderboardBoard")
	local surface = board and board:FindFirstChild("Face")
	local gui = surface and surface:FindFirstChildOfClass("SurfaceGui")
	-- "Entries" อยู่ลึกสองชั้น (SurfaceGui > Frame > TextLabel) ต้องค้นแบบ recursive ไม่งั้นหาไม่เจอ
	return gui and gui:FindFirstChild("Entries", true)
end

function LeaderboardService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	boardLabel = findBoardLabel()

	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			for _ = 1, 200 do
				if not player.Parent then
					return
				end
				if PlayerDataService:GetProfile(player) then
					syncLeaderstats(player)
					if not canUseDataStore() then
						-- Studio: อันดับมาจากผู้เล่นที่ออนไลน์ จึงต้อง refresh ทันทีให้บอร์ดอัปเดตตอน Play Test
						LeaderboardService:Refresh()
					end
					return
				end
				task.wait(0.1)
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		local profile = PlayerDataService:GetProfile(player)
		if profile then
			task.spawn(LeaderboardService.Publish, LeaderboardService, player.UserId, profile.EcoPoints)
		end
	end)

	task.spawn(function()
		while task.wait(Config.Leaderboard.LeaderstatsSyncSeconds) do
			for _, player in ipairs(Players:GetPlayers()) do
				syncLeaderstats(player)
			end
		end
	end)

	task.spawn(function()
		while true do
			-- เขียนคะแนนของผู้เล่นที่ออนไลน์อยู่ทุกรอบ refresh แล้วค่อยอ่านอันดับใหม่
			for _, player in ipairs(Players:GetPlayers()) do
				local profile = PlayerDataService:GetProfile(player)
				if profile then
					LeaderboardService:Publish(player.UserId, profile.EcoPoints)
				end
			end
			LeaderboardService:Refresh()
			task.wait(Config.Leaderboard.RefreshSeconds)
		end
	end)

	print("[Leaderboard] Phase 9 eco ranking ready")
end

return LeaderboardService
