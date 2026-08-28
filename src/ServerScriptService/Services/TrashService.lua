local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local TrashService = {}
local InventoryService
local PlayerDataService
local MissionService
local EventService
local ProgressionService
local SortingService
local occupiedSpawns = {}
-- model -> ข้อมูลที่ต้องใช้เรียก collect() ซ้ำจากที่อื่น (สัตว์เลี้ยงเก็บให้อัตโนมัติ)
local trashRegistry = {}
local trashFolder
-- รายการจุด spawn ทั้งหมดทุกโซน ใช้ตอนอีเวนต์ฝนขยะต้องหาจุดว่างมาบังคับ spawn
local allSpawnPoints = {}

local function getZoneMultiplier(zoneId)
	for _, zone in ipairs(Config.Zones) do
		if zone.Id == zoneId then return zone.RewardMultiplier or 1 end
	end
	return 1
end

local function getTrashPool(zoneId)
	local pool = {}
	for _, info in ipairs(Config.Trash.Types) do
		if not info.Zones or table.find(info.Zones, zoneId) then
			table.insert(pool, info)
		end
	end
	return pool
end

-- ใช้โมเดลของคุณเองแทนของที่สร้างจากโค้ดได้ โดยวาง Model ที่ชื่อตรงกับ Trash Type Id
-- (PlasticBottle, Can, Paper, Glass, EWaste, OilDrum) ไว้ใน ServerStorage.TrashModels
-- Rojo ไม่ได้ map ServerStorage ไว้ ของที่วางเองจึงไม่ถูก sync ทับ
local function buildCustomVisual(model, info, base)
	local library = ServerStorage:FindFirstChild("TrashModels")
	local template = library and library:FindFirstChild(info.Id)
	if not template or not template:IsA("Model") then
		return nil
	end

	local clone = template:Clone()
	local anchor = clone.PrimaryPart or clone:FindFirstChildWhichIsA("BasePart", true)
	if not anchor then
		clone:Destroy()
		warn("[Trash] Custom model has no BasePart, falling back to built-in:", info.Id)
		return nil
	end

	clone:PivotTo(base)
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	anchor.Name = "Collectible"
	for _, child in ipairs(clone:GetChildren()) do
		child.Parent = model
	end
	clone:Destroy()
	return anchor
end

-- ทรงกระบอกของ Roblox วางตามแกน X การหมุน 90° รอบ Z จึงทำให้มัน "ตั้งขึ้น"
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function addPiece(model, name, size, cframe, color, material, shape)
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Size = size
	piece.CFrame = cframe
	piece.Color = color
	piece.Material = material or Enum.Material.SmoothPlastic
	piece.Shape = shape or Enum.PartType.Block
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanTouch = false
	piece.CanQuery = false
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Parent = model
	return piece
end

-- คืนค่า Part หลักที่ใช้ผูก ProximityPrompt และวัดระยะ ส่วนชิ้นอื่นเป็นของตกแต่งล้วน ๆ
local function buildTrashVisual(model, info, base)
	local id = info.Id
	local cylinder = Enum.PartType.Cylinder

	if id == "PlasticBottle" then
		local body = addPiece(model, "Collectible", Vector3.new(2, 1.05, 1.05), base * UPRIGHT, info.Color, Enum.Material.Glass, cylinder)
		body.Transparency = 0.28
		addPiece(model, "Neck", Vector3.new(0.5, 0.58, 0.58), base * CFrame.new(0, 1.22, 0) * UPRIGHT, info.Color, Enum.Material.Glass, cylinder).Transparency = 0.28
		addPiece(model, "Cap", Vector3.new(0.32, 0.66, 0.66), base * CFrame.new(0, 1.58, 0) * UPRIGHT, Color3.fromRGB(240, 245, 250), Enum.Material.SmoothPlastic, cylinder)
		addPiece(model, "Label", Vector3.new(1.12, 1.14, 1.14), base * CFrame.new(0, -0.12, 0) * UPRIGHT, Color3.fromRGB(255, 250, 232), Enum.Material.SmoothPlastic, cylinder)
		return body
	elseif id == "Glass" then
		local body = addPiece(model, "Collectible", Vector3.new(1.75, 1.02, 1.02), base * UPRIGHT, info.Color, Enum.Material.Glass, cylinder)
		body.Transparency = 0.35
		addPiece(model, "Shoulder", Vector3.new(0.4, 0.8, 0.8), base * CFrame.new(0, 1.05, 0) * UPRIGHT, info.Color, Enum.Material.Glass, cylinder).Transparency = 0.35
		addPiece(model, "Neck", Vector3.new(0.85, 0.44, 0.44), base * CFrame.new(0, 1.65, 0) * UPRIGHT, info.Color, Enum.Material.Glass, cylinder).Transparency = 0.35
		addPiece(model, "Lip", Vector3.new(0.16, 0.55, 0.55), base * CFrame.new(0, 2.05, 0) * UPRIGHT, info.Color, Enum.Material.Glass, cylinder).Transparency = 0.2
		return body
	elseif id == "Can" then
		local body = addPiece(model, "Collectible", Vector3.new(1.6, 1.45, 1.45), base * UPRIGHT, info.Color, Enum.Material.Metal, cylinder)
		local rimColor = Color3.fromRGB(150, 160, 168)
		addPiece(model, "TopRim", Vector3.new(0.14, 1.52, 1.52), base * CFrame.new(0, 0.82, 0) * UPRIGHT, rimColor, Enum.Material.Metal, cylinder)
		addPiece(model, "BottomRim", Vector3.new(0.14, 1.52, 1.52), base * CFrame.new(0, -0.82, 0) * UPRIGHT, rimColor, Enum.Material.Metal, cylinder)
		addPiece(model, "Stripe", Vector3.new(0.42, 1.5, 1.5), base * CFrame.new(0, 0.1, 0) * UPRIGHT, Color3.fromRGB(214, 88, 74), Enum.Material.SmoothPlastic, cylinder)
		return body
	elseif id == "Paper" then
		-- กองกระดาษยับ: ซ้อนแผ่นเอียงสลับกันแทนแผ่นแบนแผ่นเดียว
		local body = addPiece(model, "Collectible", Vector3.new(1.95, 0.2, 1.5), base, info.Color, Enum.Material.SmoothPlastic)
		addPiece(model, "Sheet2", Vector3.new(1.7, 0.18, 1.32), base * CFrame.new(0.16, 0.19, 0.12) * CFrame.Angles(0, math.rad(19), math.rad(5)), Color3.fromRGB(246, 238, 205), Enum.Material.SmoothPlastic)
		addPiece(model, "Sheet3", Vector3.new(1.4, 0.16, 1.1), base * CFrame.new(-0.12, 0.36, -0.1) * CFrame.Angles(0, math.rad(-24), math.rad(-4)), Color3.fromRGB(228, 214, 172), Enum.Material.SmoothPlastic)
		return body
	elseif id == "Leaf" then
		-- ใบไม้แห้งวางราบกับพื้น: ใบหลัก + เส้นกลางใบ + ก้าน
		local tilt = base * CFrame.Angles(0, math.rad(20), 0)
		local body = addPiece(model, "Collectible", Vector3.new(1.5, 0.06, 0.85), tilt, info.Color, Enum.Material.SmoothPlastic)
		addPiece(model, "Vein", Vector3.new(1.3, 0.07, 0.1), tilt, Color3.fromRGB(110, 145, 65), Enum.Material.SmoothPlastic)
		addPiece(model, "Stem", Vector3.new(0.5, 0.06, 0.12), tilt * CFrame.new(-0.9, 0, 0), Color3.fromRGB(120, 95, 60), Enum.Material.SmoothPlastic)
		return body
	elseif id == "SnackWrapper" then
		-- ห่อขนมฟอยล์ยับๆ บิดปลายสองข้างแบบห่อลูกอม
		local body = addPiece(model, "Collectible", Vector3.new(1.1, 0.22, 0.55), base, info.Color, Enum.Material.Foil)
		addPiece(model, "TwistLeft", Vector3.new(0.32, 0.14, 0.3), base * CFrame.new(-0.66, 0, 0) * CFrame.Angles(0, math.rad(35), 0), info.Color, Enum.Material.Foil)
		addPiece(model, "TwistRight", Vector3.new(0.32, 0.14, 0.3), base * CFrame.new(0.66, 0, 0) * CFrame.Angles(0, math.rad(-35), 0), info.Color, Enum.Material.Foil)
		addPiece(model, "Shine", Vector3.new(0.85, 0.23, 0.16), base * CFrame.new(0, 0.01, 0), Color3.fromRGB(255, 255, 255), Enum.Material.Foil).Transparency = 0.55
		return body
	elseif id == "EWaste" then
		-- จอคอมเก่า: ตัวเครื่อง + หน้าจอ + ขาตั้ง
		local body = addPiece(model, "Collectible", Vector3.new(2.2, 1.7, 1.85), base * CFrame.new(0, 0.35, 0), info.Color, Enum.Material.Metal)
		addPiece(model, "Screen", Vector3.new(1.72, 1.16, 0.14), base * CFrame.new(0, 0.42, -0.95), Color3.fromRGB(38, 42, 58), Enum.Material.Glass).Reflectance = 0.25
		addPiece(model, "Stand", Vector3.new(1.05, 0.34, 0.8), base * CFrame.new(0, -0.62, 0), Color3.fromRGB(78, 72, 92), Enum.Material.Metal)
		addPiece(model, "PowerLed", Vector3.new(0.16, 0.16, 0.1), base * CFrame.new(0.7, -0.28, -0.95), Color3.fromRGB(255, 120, 120), Enum.Material.Neon)
		return body
	elseif id == "OilDrum" then
		local body = addPiece(model, "Collectible", Vector3.new(2.3, 2.1, 2.1), base * CFrame.new(0, 0.2, 0) * UPRIGHT, info.Color, Enum.Material.Metal, cylinder)
		local bandColor = Color3.fromRGB(70, 62, 55)
		addPiece(model, "BandTop", Vector3.new(0.22, 2.2, 2.2), base * CFrame.new(0, 0.85, 0) * UPRIGHT, bandColor, Enum.Material.Metal, cylinder)
		addPiece(model, "BandBottom", Vector3.new(0.22, 2.2, 2.2), base * CFrame.new(0, -0.45, 0) * UPRIGHT, bandColor, Enum.Material.Metal, cylinder)
		addPiece(model, "Lid", Vector3.new(0.16, 2.05, 2.05), base * CFrame.new(0, 1.28, 0) * UPRIGHT, Color3.fromRGB(96, 88, 78), Enum.Material.Metal, cylinder)
		local spill = addPiece(model, "Spill", Vector3.new(0.12, 2.6, 2.6), base * CFrame.new(0.3, -0.86, 0.2) * UPRIGHT, Color3.fromRGB(137, 218, 64), Enum.Material.Neon, cylinder)
		spill.Transparency = 0.25
		return body
	elseif id == "Lightbulb" then
		-- หลอดไฟเก่า: กระเปาะแก้วทรงกลม + คอคอด + ฐานเกลียวโลหะ
		local ball = Enum.PartType.Ball
		local body = addPiece(model, "Collectible", Vector3.new(1.3, 1.3, 1.3), base * CFrame.new(0, 0.55, 0), info.Color, Enum.Material.Glass, ball)
		body.Transparency = 0.2
		addPiece(model, "Filament", Vector3.new(0.12, 0.5, 0.12), base * CFrame.new(0, 0.55, 0), Color3.fromRGB(255, 210, 120), Enum.Material.Neon)
		addPiece(model, "Neck", Vector3.new(0.55, 0.35, 0.55), base * CFrame.new(0, -0.15, 0) * UPRIGHT, Color3.fromRGB(200, 200, 195), Enum.Material.Glass, cylinder).Transparency = 0.2
		addPiece(model, "Base", Vector3.new(0.62, 0.5, 0.62), base * CFrame.new(0, -0.5, 0) * UPRIGHT, Color3.fromRGB(150, 145, 130), Enum.Material.Metal, cylinder)
		return body
	end

	return addPiece(model, "Collectible", Vector3.new(2, 1, 1.6), base, info.Color, Enum.Material.SmoothPlastic)
end

local function isPlayerNear(player, part)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - part.Position).Magnitude <= Config.Trash.CollectDistance
end

local spawnAtPoint

local function collect(player, model, part, spawnPoint, info, isAutoCollect)
	if not model.Parent or model:GetAttribute("Collected") then
		return
	end
	if not isPlayerNear(player, part) then
		return
	end

	model:SetAttribute("Collected", true)
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = false
	end

	local added, reason = InventoryService:Add(player, info.Id, 1)
	if not added then
		warn("[Trash] Collection rejected:", player.Name, info.Id, reason)
		model:SetAttribute("Collected", false)
		if prompt then
			prompt.Enabled = true
		end
		if reason == "InventoryFull" then
			PlayerDataService:Notify(player, "กระเป๋าเต็ม! ไปที่จุดรีไซเคิลก่อน", "Warning")
			PlayerDataService:Feedback(player, { Kind = "Denied" })
		end
		return
	end

	-- สัตว์เลี้ยงเก็บอัตโนมัติไม่ต้องแยกสี ผู้เล่นเลือกถังเองไม่ได้ตอนนั้น จึงยกเว้นบทลงโทษให้
	local wrongBin = not isAutoCollect and info.BinColor and SortingService:GetEquippedColor(player) ~= info.BinColor

	local multiplier = EventService:GetRewardMultiplier()
	local zoneId = model:GetAttribute("Zone") or "City"
	local zoneMultiplier = getZoneMultiplier(zoneId)
	local rewardInfo = table.clone(info)
	local profile = PlayerDataService:GetProfile(player)
	local ecoLevel = profile and profile.Upgrades and profile.Upgrades.EcoBonus or 0
	local ecoMultiplier = 1 + ecoLevel * Config.Shop.Catalog.EcoBonus.BonusPerLevel
	if wrongBin then
		rewardInfo.EcoPoints = 0
		rewardInfo.Coins = 0
	else
		rewardInfo.EcoPoints = math.max(1, math.floor(info.EcoPoints * multiplier * zoneMultiplier * ecoMultiplier + 0.5))
		rewardInfo.Coins = math.max(1, math.floor(info.Coins * multiplier * zoneMultiplier + 0.5))
	end
	PlayerDataService:AddCollectionRewards(player, rewardInfo, zoneId)
	if wrongBin then
		local correctBin = Config.Trash.Bins[info.BinColor]
		PlayerDataService:Notify(player, string.format("ผิดถัง! %s ต้องลง%s — ไม่ได้คะแนน", info.DisplayName, correctBin and correctBin.DisplayName or info.BinColor), "Warning")
		PlayerDataService:Feedback(player, { Kind = "WrongBin", Position = part.Position })
	else
		PlayerDataService:Notify(player, string.format("เก็บ %s  +%d Eco  +%d Coins", info.DisplayName, rewardInfo.EcoPoints, rewardInfo.Coins), "Success")
		PlayerDataService:Feedback(player, {
			Kind = info.Hazardous and "CollectHazard" or "Collect",
			Eco = rewardInfo.EcoPoints,
			Coins = rewardInfo.Coins,
			Position = part.Position,
		})
	end
	if model:GetAttribute("EventBonus") then
		EventService:RecordTrashRainPickup(player)
	end
	MissionService:RecordTrash(player, zoneId)
	ProgressionService:RecordCollection(player, info.Hazardous == true)
	EventService:RecordContribution(player)
	local state = PlayerDataService:GetSnapshot(player)
	if state then
		print(string.format(
			"[Trash] Collected by %s: %s | Eco=%d Coins=%d Backpack=%d/%d",
			player.Name,
			info.Id,
			state.EcoPoints,
			state.Coins,
			state.InventoryCount,
			state.InventoryCapacity
		))
	end
	occupiedSpawns[spawnPoint] = nil
	trashRegistry[model] = nil
	model:Destroy()

	task.delay(Config.Trash.RespawnSeconds, function()
		if spawnPoint.Parent and not occupiedSpawns[spawnPoint] then
			spawnAtPoint(spawnPoint)
		end
	end)
end

-- forcedInfo/isBonus ใช้ตอนอีเวนต์ฝนขยะบังคับ spawn ชนิดพิเศษข้ามข้อจำกัดโซนปกติ
spawnAtPoint = function(spawnPoint, forcedInfo, isBonus)
	if occupiedSpawns[spawnPoint] then
		return
	end

	local zone = spawnPoint.Parent and spawnPoint.Parent.Parent
	if not zone then
		return
	end

	local info = forcedInfo
	if not info then
		local pool = getTrashPool(zone.Name)
		if #pool == 0 then
			warn("[Trash] No trash types configured for zone:", zone.Name)
			return
		end
		info = pool[math.random(1, #pool)]
	end
	local model = Instance.new("Model")
	model.Name = info.Id
	model:SetAttribute("IsTrash", true)
	model:SetAttribute("TrashType", info.Id)
	model:SetAttribute("Zone", zone.Name)
	model:SetAttribute("Collected", false)
	if isBonus then
		model:SetAttribute("EventBonus", true)
	end
	model.Parent = trashFolder

	local base = spawnPoint.CFrame * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	-- ทั้งสองทางผูก parent ให้เรียบร้อยแล้ว อย่าตั้ง Parent ซ้ำ ไม่งั้นจะดึงชิ้นส่วนออกจากโครงโมเดลที่ผู้ใช้วางเอง
	local part = buildCustomVisual(model, info, base) or buildTrashVisual(model, info, base)
	model.PrimaryPart = part

	local highlight = Instance.new("Highlight")
	highlight.Name = "EcoGlow"
	highlight.FillColor = info.Color
	highlight.FillTransparency = 0.75
	highlight.OutlineColor = Color3.fromRGB(225, 255, 235)
	highlight.OutlineTransparency = 0.15
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "เก็บ"
	prompt.ObjectText = info.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Trash.CollectDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		collect(player, model, part, spawnPoint, info)
	end)

	occupiedSpawns[spawnPoint] = model
	trashRegistry[model] = { SpawnPoint = spawnPoint, Info = info, Part = part }
end

-- ใช้เส้นทางเดียวกับการกด E ทุกประการ (ตรวจระยะ, capacity, รางวัล) สัตว์เลี้ยงจึงโกงไม่ได้
function TrashService:AutoCollect(player, radius)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	for model, entry in pairs(trashRegistry) do
		if model.Parent and entry.Part.Parent and not model:GetAttribute("Collected")
			and (entry.Part.Position - root.Position).Magnitude <= radius then
			collect(player, model, entry.Part, entry.SpawnPoint, entry.Info, true)
			return true
		end
	end
	return false
end

-- เรียกจาก EventService ตอนเริ่มอีเวนต์ฝนขยะ: บังคับ spawn ที่จุดว่างหลายจุด สุ่มชนิดจากทุกแบบไม่จำกัดโซน
function TrashService:SpawnBonus(count)
	local pickable = {}
	for _, point in ipairs(allSpawnPoints) do
		if point.Parent and not occupiedSpawns[point] then
			table.insert(pickable, point)
		end
	end
	for index = #pickable, 2, -1 do
		local swap = math.random(index)
		pickable[index], pickable[swap] = pickable[swap], pickable[index]
	end

	local spawned = 0
	for index = 1, math.min(count, #pickable) do
		local info = Config.Trash.Types[math.random(1, #Config.Trash.Types)]
		spawnAtPoint(pickable[index], info, true)
		spawned += 1
	end
	return spawned
end

function TrashService:Init(dependencies)
	InventoryService = dependencies.InventoryService
	PlayerDataService = dependencies.PlayerDataService
	MissionService = dependencies.MissionService
	EventService = dependencies.EventService
	ProgressionService = dependencies.ProgressionService
	SortingService = dependencies.SortingService

	trashFolder = Workspace:FindFirstChild("TrashObjects")
	if not trashFolder then
		trashFolder = Instance.new("Folder")
		trashFolder.Name = "TrashObjects"
		trashFolder.Parent = Workspace
	end

	local world = Workspace:WaitForChild("GreenGuardianWorld")
	local zones = world:WaitForChild("Zones")
	for _, zone in ipairs(zones:GetChildren()) do
		local spawnFolder = zone:FindFirstChild("TrashSpawns")
		if spawnFolder then
			local tutorialSpawn = spawnFolder:FindFirstChild("TutorialSpawn")
			if tutorialSpawn and tutorialSpawn:IsA("BasePart") then
				spawnAtPoint(tutorialSpawn)
				table.insert(allSpawnPoints, tutorialSpawn)
			end

			local points = {}
			for _, point in ipairs(spawnFolder:GetChildren()) do
				if point:IsA("BasePart") and point ~= tutorialSpawn then
					table.insert(points, point)
					table.insert(allSpawnPoints, point)
				end
			end
			for index = #points, 2, -1 do
				local swap = math.random(index)
				points[index], points[swap] = points[swap], points[index]
			end
			local randomAmount = math.max(Config.Trash.InitialPerZone - (tutorialSpawn and 1 or 0), 0)
			for index = 1, math.min(randomAmount, #points) do
				if points[index]:IsA("BasePart") then
					spawnAtPoint(points[index])
				end
			end
			print(string.format("[Trash] %s ready with %d spawn points", zone.Name, #(spawnFolder:GetChildren())))
		end
	end

end

return TrashService
