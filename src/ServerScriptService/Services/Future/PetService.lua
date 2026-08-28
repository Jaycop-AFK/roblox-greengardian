local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local PetService = {}
local PlayerDataService
local TrashService
local pets = {}
local petFolder

local function findPet(itemId)
	for _, item in ipairs(Config.Cosmetics.Catalog) do
		if item.Id == itemId and item.Category == "Pet" then
			return item
		end
	end
	return nil
end

-- รับ CFrame ไม่ใช่แค่ offset เพราะทรงกระบอกต้องหมุนถึงจะเป็นแผ่นกลมแนวนอน
local function addPart(model, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Neon
	part.Shape = shape or Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = model
	return part
end

local function buildPet(item)
	local model = Instance.new("Model")
	model.Name = "Pet_" .. item.Id

	local body = addPart(model, "Body", Vector3.new(1.9, 1.9, 1.9), CFrame.new(0, 0, 0), item.Color, Enum.Material.Neon)
	body.Transparency = 0.1
	model.PrimaryPart = body

	local eyeColor = Color3.fromRGB(28, 42, 38)
	addPart(model, "EyeLeft", Vector3.new(0.34, 0.34, 0.34), CFrame.new(-0.42, 0.24, -0.82), eyeColor, Enum.Material.SmoothPlastic)
	addPart(model, "EyeRight", Vector3.new(0.34, 0.34, 0.34), CFrame.new(0.42, 0.24, -0.82), eyeColor, Enum.Material.SmoothPlastic)

	if item.Id == "LeafBuddy" then
		local leafColor = Color3.fromRGB(64, 168, 104)
		addPart(model, "LeafLeft", Vector3.new(1.3, 0.22, 0.75), CFrame.new(-1.1, 0.5, 0.2) * CFrame.Angles(0, 0, math.rad(24)), leafColor, Enum.Material.Grass, Enum.PartType.Block)
		addPart(model, "LeafRight", Vector3.new(1.3, 0.22, 0.75), CFrame.new(1.1, 0.5, 0.2) * CFrame.Angles(0, 0, math.rad(-24)), leafColor, Enum.Material.Grass, Enum.PartType.Block)
	elseif item.Id == "DropletBuddy" then
		addPart(model, "Tip", Vector3.new(0.85, 1.1, 0.85), CFrame.new(0, 1.05, 0), item.Color, Enum.Material.Neon)
		-- ทรงกระบอกยาวตามแกน X จึงต้องหมุน 90° รอบ Z ให้กลายเป็นแผ่นกลมแนวนอน
		local ripple = addPart(model, "Ripple", Vector3.new(0.14, 2.5, 2.5), CFrame.new(0, -1.05, 0) * CFrame.Angles(0, 0, math.rad(90)), item.Color, Enum.Material.Neon, Enum.PartType.Cylinder)
		ripple.Transparency = 0.45
	else
		for index = 0, 4 do
			local angle = math.rad(index * 72)
			addPart(
				model, "Spike" .. index, Vector3.new(0.42, 1.15, 0.42),
				CFrame.new(math.cos(angle) * 1.05, math.sin(angle) * 1.05, 0) * CFrame.Angles(0, 0, -angle),
				item.Color, Enum.Material.Neon, Enum.PartType.Block
			)
		end
	end

	local light = Instance.new("PointLight")
	light.Color = item.Color
	light.Brightness = 1.4
	light.Range = 12
	light.Parent = body

	return model
end

-- ตำแหน่งเป้าหมายของสัตว์เลี้ยง ณ เวลาหนึ่ง ใช้ร่วมกันทั้งตอนเกิดใหม่และตอนตามตัว
local function targetPivot(root, now)
	local anchor = root.CFrame * CFrame.new(Config.Pets.FollowOffset)
	local bob = math.sin(now * Config.Pets.BobSpeed) * Config.Pets.BobHeight
	local target = anchor.Position + Vector3.new(0, bob, 0)
	return CFrame.lookAt(target, target + root.CFrame.LookVector)
end

local function removePet(player)
	local entry = pets[player]
	if entry then
		entry.Model:Destroy()
		pets[player] = nil
	end
end

-- poll แทน event เพราะโปรเจกต์นี้ไม่มีระบบ observer และรูปแบบนี้ตรงกับ ZoneService ที่มีอยู่แล้ว
local function syncPet(player)
	local profile = PlayerDataService:GetProfile(player)
	if not profile then
		return
	end

	local equippedId = profile.Cosmetics.Equipped.Pet
	-- กันกรณีถูกถอดออกจาก catalog หรือข้อมูลเก่าที่ยังไม่ได้ซื้อจริง
	local wanted = equippedId and profile.Cosmetics.Owned[equippedId] and equippedId or nil

	local entry = pets[player]
	if entry and entry.ItemId == wanted then
		return
	end
	removePet(player)
	if not wanted then
		return
	end

	local item = findPet(wanted)
	if not item then
		return
	end
	local model = buildPet(item)
	-- วางไว้ข้างตัวผู้เล่นตั้งแต่แรก ไม่งั้นมันจะเกิดที่พิกัด (0,0,0) กลางเมืองแล้วบินข้ามแมพมาหา
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		model:PivotTo(targetPivot(root, os.clock()))
	end
	model.Parent = petFolder
	pets[player] = { Model = model, ItemId = wanted, NextCollect = 0 }
end

local function updatePets()
	local now = os.clock()
	for player, entry in pairs(pets) do
		-- ถ้าโมเดลหายไปด้วยเหตุใดก็ตาม ต้องล้าง entry ทิ้ง ไม่งั้น syncPet จะคิดว่ายังมีอยู่และไม่สร้างใหม่ตลอดกาล
		if not entry.Model.Parent then
			pets[player] = nil
			continue
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local goal = targetPivot(root, now)
			local pivot = entry.Model:GetPivot()
			-- ถ้าตกไกลมาก (เกิดใหม่หลังตาย หรือเพิ่งเดินทางข้ามโซน) ให้วาร์ปมาเลย ไม่ต้องบินข้ามแมพ
			if (pivot.Position - goal.Position).Magnitude > 80 then
				entry.Model:PivotTo(goal)
			else
				entry.Model:PivotTo(pivot:Lerp(goal, Config.Pets.FollowAlpha))
			end

			if now >= entry.NextCollect then
				entry.NextCollect = now + Config.Pets.CollectSeconds
				TrashService:AutoCollect(player, Config.Pets.CollectRadius)
			end
		end
	end
end

function PetService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	TrashService = dependencies.TrashService

	petFolder = Workspace:FindFirstChild("GreenGuardianPets")
	if not petFolder then
		petFolder = Instance.new("Folder")
		petFolder.Name = "GreenGuardianPets"
		petFolder.Parent = Workspace
	end

	Players.PlayerRemoving:Connect(removePet)
	RunService.Heartbeat:Connect(updatePets)

	task.spawn(function()
		while task.wait(1) do
			for _, player in ipairs(Players:GetPlayers()) do
				syncPet(player)
			end
		end
	end)

	print("[Pet] Phase 12 companion pets ready")
end

return PetService
