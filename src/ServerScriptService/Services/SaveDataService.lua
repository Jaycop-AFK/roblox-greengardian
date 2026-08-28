local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local SaveDataService = {}
local store
local retryQueue = {}
local workerStarted = false

local function canUseDataStore()
	return not RunService:IsStudio() or Config.Data.EnableStudioSave
end

local function getStore()
	if not store then store = DataStoreService:GetDataStore(Config.Data.DataStoreName) end
	return store
end

local function deepCopy(value)
	if type(value) ~= "table" then return value end
	local copy = {}
	for key, child in pairs(value) do copy[deepCopy(key)] = deepCopy(child) end
	return copy
end

local function withRetries(label, callback)
	local lastError
	for attempt = 1, Config.Data.SaveMaxAttempts do
		local success, result = pcall(callback)
		if success then return true, result end
		lastError = result
		warn(string.format("[SaveData] %s attempt %d/%d failed: %s", label, attempt, Config.Data.SaveMaxAttempts, tostring(result)))
		if attempt < Config.Data.SaveMaxAttempts then task.wait(2 ^ (attempt - 1)) end
	end
	return false, lastError
end

function SaveDataService:Migrate(profile)
	if type(profile) ~= "table" then profile = {} end
	local version = tonumber(profile.Version) or 0
	if version < 2 then
		profile.Upgrades = profile.Upgrades or { Backpack = 0, EcoBonus = 0 }
		profile.Version = 2
		print("[SaveData] Migrated profile schema to v2")
	end
	if version < 3 then
		profile.UnlockedZones = profile.UnlockedZones or { City = true }
		profile.UnlockedZones.City = true
		profile.Version = 3
		print("[SaveData] Migrated profile schema to v3")
	end
	if version < 4 then
		profile.UnlockedZones = profile.UnlockedZones or {}
		profile.UnlockedZones.City = true
		profile.CompletedMissions = profile.CompletedMissions or {}
		if profile.Mission and profile.Mission.Completed then
			for _, definition in ipairs(Config.Missions) do
				if not profile.CompletedMissions[definition.Id] then
					profile.Mission = {
						Id = definition.Id,
						Text = definition.Text,
						Progress = 0,
						Goal = definition.Goal,
						Completed = false,
					}
					break
				end
			end
		end
		profile.Version = 4
		print("[SaveData] Migrated profile schema to v4")
	end
	if version < 5 then
		profile.Daily = profile.Daily or { DayKey = 0, Challenges = {} }
		profile.Achievements = profile.Achievements or {}
		profile.Version = 5
		print("[SaveData] Migrated profile schema to v5")
	end
	if version < 6 then
		profile.Stats = profile.Stats or {}
		profile.Stats.HazardCollected = profile.Stats.HazardCollected or 0
		profile.Stats.ZoneTrash = profile.Stats.ZoneTrash or {}
		profile.Story = profile.Story or { Chapter = 1, Step = 1, Completed = false }
		if profile.Story.Chapter == 1 and profile.Story.Completed then
			profile.Story = { Chapter = 2, Step = 1, Completed = false }
		end
		profile.Version = 6
		print("[SaveData] Migrated profile schema to v6")
	end
	if version < 7 then
		profile.Cosmetics = profile.Cosmetics or {}
		profile.Cosmetics.Owned = profile.Cosmetics.Owned or {}
		profile.Cosmetics.Equipped = profile.Cosmetics.Equipped or {}
		profile.Version = 7
		print("[SaveData] Migrated profile schema to v7")
	end
	if version < 8 then
		-- ผู้เล่นที่จบ Chapter 2 ไปแล้วภายใต้กติกาเดิม ให้เริ่ม Chapter 3 ต่อได้ทันที
		profile.Story = profile.Story or { Chapter = 1, Step = 1, Completed = false }
		if profile.Story.Chapter == 2 and profile.Story.Completed then
			profile.Story = { Chapter = 3, Step = 1, Completed = false }
		end
		profile.Version = 8
		print("[SaveData] Migrated profile schema to v8")
	end
	if version < 9 then
		profile.Weekly = profile.Weekly or { WeekKey = 0, Challenges = {} }
		profile.Login = profile.Login or { LastDayKey = 0, Streak = 0 }
		profile.Version = 9
		print("[SaveData] Migrated profile schema to v9")
	end
	if version < 10 then
		-- ผู้เล่นเดิมเคยเล่นมาแล้ว ไม่ต้องเด้งคู่มือใส่หน้า
		profile.Tutorial = profile.Tutorial or { SeenGuide = version > 0 }
		profile.Version = 10
		print("[SaveData] Migrated profile schema to v10")
	end
	return profile
end

function SaveDataService:Load(userId)
	if not canUseDataStore() then return nil, true end
	local success, result = withRetries("Load " .. userId, function()
		return getStore():GetAsync("player_" .. userId)
	end)
	if success then return type(result) == "table" and result or nil, true end
	return nil, false
end

local function performSave(userId, profile)
	local payload = deepCopy(profile)
	payload.Version = Config.Data.ProfileVersion
	payload.LastSavedAt = DateTime.now().UnixTimestampMillis
	payload.LastServerJob = game.JobId
	return withRetries("Save " .. userId, function()
		return getStore():UpdateAsync("player_" .. userId, function(current)
			if type(current) == "table" and (current.LastSavedAt or 0) > payload.LastSavedAt then
				warn("[SaveData] Rejected stale write for:", userId)
				return current
			end
			return payload
		end)
	end)
end

function SaveDataService:Save(userId, profile)
	if not canUseDataStore() then return true end
	local success = performSave(userId, profile)
	if success then
		retryQueue[userId] = nil
	else
		retryQueue[userId] = deepCopy(profile)
		warn("[SaveData] Queued profile for retry:", userId)
	end
	return success
end

function SaveDataService:FlushRetryQueue()
	if not canUseDataStore() then return end
	for userId, profile in pairs(retryQueue) do
		local success = performSave(userId, profile)
		if success then retryQueue[userId] = nil end
	end
end

function SaveDataService:Init()
	if workerStarted then return end
	workerStarted = true
	task.spawn(function()
		while task.wait(Config.Data.RetryQueueSeconds) do self:FlushRetryQueue() end
	end)
	print("[SaveData] Schema migration and retry queue ready")
end

return SaveDataService
