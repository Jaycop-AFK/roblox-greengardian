local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local ProgressionService = {}
local PlayerDataService

local function currentDayKey()
	return math.floor(os.time() / 86400)
end

local function currentWeekKey()
	return math.floor(os.time() / 604800)
end

local function freshChallenges(definitions)
	local challenges = {}
	for _, definition in ipairs(definitions) do
		challenges[definition.Id] = { Progress = 0, Completed = false }
	end
	return challenges
end

-- Badge ที่ยังไม่ได้ตั้ง ID (0) จะถูกข้ามเงียบ ๆ ไม่ให้ error ระหว่างพัฒนา
-- badgeAttempts กันไม่ให้ยิง web call ซ้ำ เพราะ process() ถูกเรียกทุกครั้งที่เก็บขยะ
local badgeAttempts = {}

local function awardBadge(player, badgeId)
	if type(badgeId) ~= "number" or badgeId <= 0 then
		return
	end
	local attempted = badgeAttempts[player]
	if not attempted then
		attempted = {}
		badgeAttempts[player] = attempted
	end
	if attempted[badgeId] then
		return
	end
	attempted[badgeId] = true

	task.spawn(function()
		local ok, owned = pcall(function()
			return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
		end)
		if not ok or owned then
			return
		end
		local granted, err = pcall(function()
			BadgeService:AwardBadge(player.UserId, badgeId)
		end)
		if not granted then
			warn("[Progression] Failed to award badge", badgeId, err)
		end
	end)
end

local function ensureProgression(profile)
	profile.Daily = profile.Daily or { DayKey = 0, Challenges = {} }
	profile.Daily.Challenges = profile.Daily.Challenges or {}
	profile.Weekly = profile.Weekly or { WeekKey = 0, Challenges = {} }
	profile.Weekly.Challenges = profile.Weekly.Challenges or {}
	profile.Achievements = profile.Achievements or {}

	local reset = false

	local dayKey = currentDayKey()
	if profile.Daily.DayKey ~= dayKey then
		profile.Daily = { DayKey = dayKey, Challenges = freshChallenges(Config.Progression.DailyChallenges) }
		reset = true
	else
		for _, definition in ipairs(Config.Progression.DailyChallenges) do
			profile.Daily.Challenges[definition.Id] = profile.Daily.Challenges[definition.Id] or { Progress = 0, Completed = false }
		end
	end

	local weekKey = currentWeekKey()
	if profile.Weekly.WeekKey ~= weekKey then
		profile.Weekly = { WeekKey = weekKey, Challenges = freshChallenges(Config.Progression.WeeklyChallenges) }
		reset = true
	else
		for _, definition in ipairs(Config.Progression.WeeklyChallenges) do
			profile.Weekly.Challenges[definition.Id] = profile.Weekly.Challenges[definition.Id] or { Progress = 0, Completed = false }
		end
	end

	return reset
end

local function metricValue(profile, metric)
	if metric == "TrashCollected" then
		return profile.Stats.TrashCollected or 0
	elseif metric == "Recycled" then
		return profile.Stats.Recycled or 0
	elseif metric == "UnlockedZones" then
		local count = 0
		for _, unlocked in pairs(profile.UnlockedZones) do
			if unlocked then count += 1 end
		end
		return count
	end
	return 0
end

local function advanceChallenges(profile, definitions, states, increments, completed)
	for _, definition in ipairs(definitions) do
		local amount = increments and increments[definition.Kind] or 0
		local state = states[definition.Id]
		if state and amount > 0 and not state.Completed then
			state.Progress = math.min(definition.Goal, (state.Progress or 0) + amount)
			if state.Progress >= definition.Goal then
				state.Completed = true
				profile.Coins += definition.RewardCoins
				profile.EcoPoints += definition.RewardEco
				table.insert(completed, definition)
			end
		end
	end
end

local function process(player, increments)
	local dailyCompleted = {}
	local weeklyCompleted = {}
	local achievementsCompleted = {}
	local reset = false
	local updated = PlayerDataService:Update(player, function(profile)
		reset = ensureProgression(profile)
		advanceChallenges(profile, Config.Progression.DailyChallenges, profile.Daily.Challenges, increments, dailyCompleted)
		advanceChallenges(profile, Config.Progression.WeeklyChallenges, profile.Weekly.Challenges, increments, weeklyCompleted)

		for _, definition in ipairs(Config.Progression.Achievements) do
			if not profile.Achievements[definition.Id] and metricValue(profile, definition.Metric) >= definition.Goal then
				profile.Achievements[definition.Id] = true
				profile.Coins += definition.RewardCoins
				profile.EcoPoints += definition.RewardEco
				table.insert(achievementsCompleted, definition)
			end
		end
	end)
	if not updated then return end

	if reset then
		print("[Progression] Daily challenges reset for", player.Name)
	end
	for _, definition in ipairs(dailyCompleted) do
		PlayerDataService:Notify(player, string.format("Daily สำเร็จ: %s  +%d Coins +%d Eco", definition.Text, definition.RewardCoins, definition.RewardEco), "Success")
		PlayerDataService:Feedback(player, { Kind = "Mission", Eco = definition.RewardEco, Coins = definition.RewardCoins, Text = definition.Text })
	end
	for _, definition in ipairs(weeklyCompleted) do
		PlayerDataService:Notify(player, string.format("Weekly สำเร็จ: %s  +%d Coins +%d Eco", definition.Text, definition.RewardCoins, definition.RewardEco), "Success")
		PlayerDataService:Feedback(player, { Kind = "Achievement", Eco = definition.RewardEco, Coins = definition.RewardCoins, Text = definition.Text })
	end
	for _, definition in ipairs(achievementsCompleted) do
		PlayerDataService:Notify(player, string.format("Achievement: %s  +%d Coins +%d Eco", definition.Text, definition.RewardCoins, definition.RewardEco), "Success")
		PlayerDataService:Feedback(player, { Kind = "Achievement", Eco = definition.RewardEco, Coins = definition.RewardCoins, Text = definition.Text })
	end

	local profile = PlayerDataService:GetProfile(player)
	if profile then
		if (profile.Stats.TrashCollected or 0) >= 1 then awardBadge(player, Config.Badges.FirstCleanup) end
		if profile.Story and profile.Story.Chapter >= 3 and profile.Story.Completed then awardBadge(player, Config.Badges.StoryComplete) end
		local unlocked = 0
		for _, isUnlocked in pairs(profile.UnlockedZones) do
			if isUnlocked then unlocked += 1 end
		end
		if unlocked >= #Config.Zones then awardBadge(player, Config.Badges.AllZones) end
	end
end

-- รางวัลเข้าเกมรายวัน: ต่อเนื่องกันได้ยิ่งมาก ขาดวันแล้วเริ่มนับใหม่
local function claimLoginReward(player)
	local dayKey = currentDayKey()
	local streak, coins, eco = 0, 0, 0

	local updated = PlayerDataService:Update(player, function(profile)
		profile.Login = profile.Login or { LastDayKey = 0, Streak = 0 }
		if profile.Login.LastDayKey == dayKey then
			return
		end
		streak = (profile.Login.LastDayKey == dayKey - 1) and (profile.Login.Streak or 0) + 1 or 1
		local bonusSteps = math.min(streak - 1, Config.Progression.Login.MaxStreakBonus - 1)
		coins = Config.Progression.Login.BaseCoins + bonusSteps * Config.Progression.Login.PerStreakCoins
		eco = Config.Progression.Login.BaseEco + bonusSteps * Config.Progression.Login.PerStreakEco
		profile.Login = { LastDayKey = dayKey, Streak = streak }
		profile.Coins += coins
		profile.EcoPoints += eco
	end)

	if updated and streak > 0 then
		PlayerDataService:Notify(player, string.format("เข้าเกมต่อเนื่องวันที่ %d! รับ +%d Coins +%d Eco", streak, coins, eco), "Success")
		PlayerDataService:Feedback(player, { Kind = "Achievement", Coins = coins, Eco = eco, Text = string.format("Login วันที่ %d", streak) })
		print(string.format("[Progression] %s login streak %d", player.Name, streak))
	end
end

function ProgressionService:RecordCollection(player, isHazard)
	process(player, { Collect = 1, Hazard = isHazard and 1 or 0 })
end

function ProgressionService:RecordRecycle(player, amount)
	process(player, { Recycle = math.max(0, math.floor(amount or 0)) })
end

function ProgressionService:Check(player)
	process(player, nil)
end

local function initializePlayer(player)
	for _ = 1, 200 do
		if not player.Parent then return end
		if PlayerDataService:GetProfile(player) then
			ProgressionService:Check(player)
			claimLoginReward(player)
			return
		end
		task.wait(0.1)
	end
	warn("[Progression] Timed out waiting for profile:", player.Name)
end

function ProgressionService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	Players.PlayerRemoving:Connect(function(player) badgeAttempts[player] = nil end)
	Players.PlayerAdded:Connect(function(player) task.spawn(initializePlayer, player) end)
	for _, player in ipairs(Players:GetPlayers()) do task.spawn(initializePlayer, player) end
	print("[Progression] Phase 13 daily/weekly challenges, login streak and badges ready")
end

return ProgressionService
