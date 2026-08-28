local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local RecyclingService = {}
local InventoryService
local PlayerDataService
local MissionService
local ProgressionService
local busy = {}

local function isNear(player, part)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - part.Position).Magnitude <= Config.Recycling.PromptDistance + 3
end

local function recycle(player, intake)
	if busy[player] or not isNear(player, intake) then return end
	busy[player] = true

	local success, reason, count = InventoryService:DrainAll(player)
	if not success then
		if reason == "InventoryEmpty" then
			PlayerDataService:Notify(player, "กระเป๋ายังว่าง เก็บขยะก่อนนะ", "Info")
		end
		busy[player] = nil
		return
	end

	local coins = count * Config.Recycling.CoinsPerItem
	local eco = count * Config.Recycling.EcoPointsPerItem
	PlayerDataService:AddRecyclingRewards(player, count, coins, eco)
	PlayerDataService:Notify(player, string.format("รีไซเคิล %d ชิ้น  +%d Coins  +%d Eco", count, coins, eco), "Success")
	PlayerDataService:Feedback(player, { Kind = "Recycle", Eco = eco, Coins = coins, Position = intake.Position })
	MissionService:RecordRecycle(player, count)
	ProgressionService:RecordRecycle(player, count)
	print(string.format("[Recycling] %s recycled %d items", player.Name, count))

	task.delay(0.75, function() busy[player] = nil end)
end

function RecyclingService:Init(dependencies)
	InventoryService = dependencies.InventoryService
	PlayerDataService = dependencies.PlayerDataService
	MissionService = dependencies.MissionService
	ProgressionService = dependencies.ProgressionService

	local world = Workspace:WaitForChild("GreenGuardianWorld")
	local zones = world:WaitForChild("Zones")
	local bound = 0
	for _, zone in ipairs(zones:GetChildren()) do
		local station = zone:FindFirstChild("RecyclingStation")
		local intake = station and station:FindFirstChild("Intake")
		if intake and intake:IsA("BasePart") then
			local prompt = intake:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
			prompt.ActionText = "รีไซเคิลทั้งหมด"
			prompt.ObjectText = "ECO RECYCLING HUB"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
			prompt.HoldDuration = 0.35
			prompt.MaxActivationDistance = Config.Recycling.PromptDistance
			prompt.RequiresLineOfSight = false
			prompt.Parent = intake
			local capturedIntake = intake
			prompt.Triggered:Connect(function(player) recycle(player, capturedIntake) end)
			bound += 1
		end
	end
	Players.PlayerRemoving:Connect(function(player) busy[player] = nil end)
	print(string.format("[Recycling] Phase 9 hubs ready in %d zones", bound))
end

return RecyclingService
