local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local ZoneService = {}
local PlayerDataService
local ProgressionService
local zonesFolder
local zoneVolumes = {}
local travelBusy = {}

local function zoneDefinition(zoneId)
	for _, definition in ipairs(Config.Zones) do
		if definition.Id == zoneId then return definition end
	end
	return nil
end

local function contains(volume, position)
	local localPoint = volume.CFrame:PointToObjectSpace(position)
	local half = volume.Size * 0.5
	return math.abs(localPoint.X) <= half.X and math.abs(localPoint.Y) <= half.Y and math.abs(localPoint.Z) <= half.Z
end

local function isNear(player, portal)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - portal.Position).Magnitude <= 16
end

local function updatePlayerZone(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local profile = PlayerDataService:GetProfile(player)
	if not root or not profile then return end
	for zoneId, volume in pairs(zoneVolumes) do
		if volume.Parent and contains(volume, root.Position) and profile.Zone ~= zoneId then
			PlayerDataService:Update(player, function(current) current.Zone = zoneId end)
			local definition = zoneDefinition(zoneId)
			PlayerDataService:Notify(player, "เข้าสู่ " .. (definition and definition.DisplayName or zoneId), "Info")
			return
		end
	end
end

local function travel(player, portal)
	if travelBusy[player] or not isNear(player, portal) then return end
	local targetZone = portal:GetAttribute("TargetZone")
	local definition = zoneDefinition(targetZone)
	local targetModel = targetZone and zonesFolder:FindFirstChild(targetZone)
	local arrival = targetModel and targetModel:FindFirstChild("Arrival")
	local profile = PlayerDataService:GetProfile(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not definition or not definition.Active or not arrival or not profile or not root then return end

	local unlockedNow = false
	if not profile.UnlockedZones[targetZone] then
		local required = definition.EcoRequired or 0
		if profile.EcoPoints < required then
			PlayerDataService:Notify(player, string.format("ต้องมี %d Eco เพื่อปลดล็อก %s", required, definition.DisplayName), "Warning")
			return
		end
		PlayerDataService:Update(player, function(current) current.UnlockedZones[targetZone] = true end)
		unlockedNow = true
		PlayerDataService:Notify(player, "ปลดล็อก " .. definition.DisplayName .. " แล้ว!", "Success")
	end
	if unlockedNow then ProgressionService:Check(player) end

	travelBusy[player] = true
	PlayerDataService:Feedback(player, { Kind = "Travel", Text = definition.DisplayName })
	root.CFrame = arrival.CFrame * CFrame.new(0, 4, 0)
	PlayerDataService:Update(player, function(current) current.Zone = targetZone end)
	task.delay(1, function() travelBusy[player] = nil end)
end

local function connectPortal(portal)
	local targetZone = portal:GetAttribute("TargetZone")
	local definition = zoneDefinition(targetZone)
	if not definition then return end
	local prompt = portal:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
	prompt.ActionText = "เดินทาง"
	prompt.ObjectText = definition.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = portal
	prompt.Triggered:Connect(function(player) travel(player, portal) end)
end

function ZoneService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	ProgressionService = dependencies.ProgressionService
	zonesFolder = Workspace:WaitForChild("GreenGuardianWorld"):WaitForChild("Zones")
	for _, zone in ipairs(zonesFolder:GetChildren()) do
		local volume = zone:FindFirstChild("ZoneVolume")
		if volume and volume:IsA("BasePart") then zoneVolumes[zone.Name] = volume end
		for _, descendant in ipairs(zone:GetDescendants()) do
			if descendant:IsA("BasePart") and descendant:GetAttribute("TargetZone") then connectPortal(descendant) end
		end
	end
	Players.PlayerRemoving:Connect(function(player) travelBusy[player] = nil end)
	task.spawn(function()
		while task.wait(1) do
			for _, player in ipairs(Players:GetPlayers()) do updatePlayerZone(player) end
		end
	end)
	print("[Zone] Phase 6 five-zone unlock and portal travel ready")
end

return ZoneService
