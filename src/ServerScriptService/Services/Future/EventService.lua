local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local EventService = {}
local PlayerDataService
local TrashService
local eventRemote
local active = false
local endsAt = 0
local beacon
local sharedGoal = 0
local sharedProgress = 0
local contributions = {}

-- ฝนขยะ: อีเวนต์แยกจาก Cleanup Rush ข้างบน ไม่มีเป้าหมายร่วมแบบเดียวกัน แค่ดรอปของพิเศษให้รีบเก็บ
local rainActive = false
local rainEndsAt = 0
local rainGoal = 0
local rainProgress = 0
local lastRainBroadcast = 0

local function currentGoal()
	local playerCount = math.max(1, #Players:GetPlayers())
	return Config.Events.SharedGoalBase + Config.Events.SharedGoalPerPlayer * playerCount
end

local function payload()
	return {
		Active = active,
		Id = active and "CleanupRush" or nil,
		Name = active and "CLEANUP RUSH!" or nil,
		Description = active and string.format("รางวัล x%d • ช่วยกันเก็บให้ครบ", Config.Events.RewardMultiplier) or nil,
		EndsAt = active and endsAt or 0,
		Duration = Config.Events.DurationSeconds,
		Multiplier = active and Config.Events.RewardMultiplier or 1,
		Goal = active and sharedGoal or 0,
		Progress = active and sharedProgress or 0,
	}
end

local lastBroadcast = 0

local function broadcast()
	lastBroadcast = os.clock()
	eventRemote:FireAllClients(payload())
end

-- ระหว่างอีเวนต์มีคนเก็บขยะรัวมาก ถ้ายิงทุกครั้งจะท่วมเครือข่าย
-- จึงจำกัดไว้ แต่ยังยิงทันทีเมื่อถึงเป้าเพื่อให้เห็นแถบเต็มพร้อมกัน
local function broadcastThrottled(force)
	if force or os.clock() - lastBroadcast >= 0.4 then
		broadcast()
	end
end

local function setBeacon(enabled)
	if not beacon then return end
	beacon.Color = enabled and Color3.fromRGB(250, 190, 72) or Color3.fromRGB(76, 210, 145)
	local light = beacon:FindFirstChildOfClass("PointLight") or Instance.new("PointLight")
	light.Color = beacon.Color
	light.Brightness = enabled and 3 or 1
	light.Range = enabled and 32 or 18
	light.Parent = beacon
end

function EventService:GetRewardMultiplier()
	local cleanupMultiplier = active and Config.Events.RewardMultiplier or 1
	local rainMultiplier = rainActive and Config.TrashRain.RewardMultiplier or 1
	return math.max(cleanupMultiplier, rainMultiplier)
end

-- เรียกจาก TrashService ทุกครั้งที่เก็บขยะสำเร็จ นับเข้าเป้าหมายร่วมเฉพาะตอนอีเวนต์เปิด
function EventService:RecordContribution(player)
	if not active then return end
	sharedProgress += 1
	contributions[player] = (contributions[player] or 0) + 1
	broadcastThrottled(sharedProgress == sharedGoal)
end

local function finish()
	local reached = sharedProgress >= sharedGoal
	local winners = contributions

	active = false
	endsAt = 0
	sharedProgress = 0
	sharedGoal = 0
	contributions = {}
	setBeacon(false)
	broadcast()

	if not PlayerDataService then return end
	for player, amount in pairs(winners) do
		if player.Parent and amount > 0 then
			if reached then
				PlayerDataService:Update(player, function(profile)
					profile.Coins += Config.Events.BonusCoins
					profile.EcoPoints += Config.Events.BonusEco
				end)
				PlayerDataService:Notify(player, string.format(
					"เป้าหมายร่วมสำเร็จ! คุณช่วยเก็บ %d ชิ้น รับโบนัส +%d Coins +%d Eco",
					amount, Config.Events.BonusCoins, Config.Events.BonusEco
				), "Success")
				PlayerDataService:Feedback(player, {
					Kind = "Achievement",
					Coins = Config.Events.BonusCoins,
					Eco = Config.Events.BonusEco,
					Text = "Cleanup Rush สำเร็จ!",
				})
			else
				PlayerDataService:Notify(player, string.format(
					"หมดเวลา! ทั้งเซิร์ฟเวอร์เก็บได้ %d ชิ้น ครั้งหน้าช่วยกันอีกนะ", amount
				), "Info")
			end
		end
	end
	print(string.format("[Event] Cleanup Rush ended (reached=%s)", tostring(reached)))
end

function EventService:StartCleanupRush()
	if active then return end
	active = true
	sharedGoal = currentGoal()
	sharedProgress = 0
	contributions = {}
	endsAt = Workspace:GetServerTimeNow() + Config.Events.DurationSeconds
	setBeacon(true)
	broadcast()
	print(string.format("[Event] Cleanup Rush started (goal=%d)", sharedGoal))
	task.delay(Config.Events.DurationSeconds, finish)
end

local function rainPayload()
	return {
		Active = rainActive,
		Id = rainActive and "TrashRain" or nil,
		Name = rainActive and "🌧 ฝนขยะ!" or nil,
		Description = rainActive and string.format("รางวัล x%d • ของหายากหล่นทั่วแมพ รีบเก็บ!", Config.TrashRain.RewardMultiplier) or nil,
		EndsAt = rainActive and rainEndsAt or 0,
		Duration = Config.TrashRain.DurationSeconds,
		Multiplier = rainActive and Config.TrashRain.RewardMultiplier or 1,
		Goal = rainActive and rainGoal or 0,
		Progress = rainActive and rainProgress or 0,
	}
end

local function broadcastRain()
	lastRainBroadcast = os.clock()
	eventRemote:FireAllClients(rainPayload())
end

local function broadcastRainThrottled(force)
	if force or os.clock() - lastRainBroadcast >= 0.4 then
		broadcastRain()
	end
end

-- เรียกจาก TrashService ทุกครั้งที่เก็บของที่ spawn ด้วย EventBonus สำเร็จ
function EventService:RecordTrashRainPickup(player)
	if not rainActive then return end
	rainProgress = math.min(rainGoal, rainProgress + 1)
	broadcastRainThrottled(rainProgress >= rainGoal)
	if PlayerDataService then
		PlayerDataService:Notify(player, "เก็บของจากฝนขยะ! ได้รางวัลคูณพิเศษ", "Success")
	end
end

local function finishRain()
	rainActive = false
	rainEndsAt = 0
	rainGoal = 0
	rainProgress = 0
	broadcastRain()
	print("[Event] Trash Rain ended")
end

function EventService:StartTrashRain()
	if rainActive or not TrashService then return end
	local spawned = TrashService:SpawnBonus(Config.TrashRain.DropCount)
	if spawned == 0 then
		-- ไม่มีจุดว่างพอให้ดรอปเลย (แมพแน่นเกินไป) ข้ามรอบนี้ไปเฉยๆ
		return
	end
	rainActive = true
	rainGoal = spawned
	rainProgress = 0
	rainEndsAt = Workspace:GetServerTimeNow() + Config.TrashRain.DurationSeconds
	broadcastRain()
	print(string.format("[Event] Trash Rain started (dropped=%d)", spawned))
	task.delay(Config.TrashRain.DurationSeconds, finishRain)
end

function EventService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	TrashService = dependencies.TrashService
	eventRemote = dependencies.RemoteService:Get(Config.Remotes.WorldEvent)
	beacon = Workspace:WaitForChild("GreenGuardianWorld"):WaitForChild("Zones"):WaitForChild("City"):FindFirstChild("EventBeacon")

	Players.PlayerAdded:Connect(function(player)
		task.delay(2, function()
			if not player.Parent then return end
			eventRemote:FireClient(player, payload())
			if rainActive then
				eventRemote:FireClient(player, rainPayload())
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player) contributions[player] = nil end)

	task.spawn(function()
		task.wait(Config.Events.FirstDelaySeconds)
		while true do
			self:StartCleanupRush()
			task.wait(Config.Events.DurationSeconds + Config.Events.IntervalSeconds)
		end
	end)

	task.spawn(function()
		task.wait(Config.TrashRain.FirstDelaySeconds)
		while true do
			self:StartTrashRain()
			task.wait(Config.TrashRain.IntervalSeconds)
		end
	end)

	print("[Event] Phase 12 co-op Cleanup Rush + Trash Rain ready")
end

return EventService
