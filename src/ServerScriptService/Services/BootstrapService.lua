local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local BootstrapService = {}

local WORLD_NAME = "GreenGuardianWorld"
-- เพิ่มค่านี้ใน Config ทุกครั้งที่แก้ฉาก มิฉะนั้นโลกเดิมที่ถูก save ไว้จะไม่ถูกสร้างใหม่
local WORLD_VERSION = Config.GeneratedWorldVersion

local COLORS = {
	Grass = Color3.fromRGB(93, 160, 84),
	Road = Color3.fromRGB(55, 62, 66),
	Concrete = Color3.fromRGB(185, 195, 190),
	Accent = Color3.fromRGB(76, 210, 145),
	DarkGreen = Color3.fromRGB(28, 83, 62),
	Water = Color3.fromRGB(55, 155, 205),
}

local function makePart(parent, name, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Terrain water จริงของ Roblox: ว่ายน้ำได้ มีคลื่น การหักเห และสะท้อนแสง ต่างจาก Part + Material.Glass เดิม
-- ความละเอียด voxel คือ 4 studs ขนาดที่ใส่จึงถูกปัดเล็กน้อย
local function fillWater(center, size)
	Workspace.Terrain:FillBlock(CFrame.new(center), size, Enum.Material.Water)
end

local function configureWaterLook()
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(60, 145, 185)
	terrain.WaterTransparency = 0.62
	terrain.WaterReflectance = 0.35
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
end

local function addLabel(parent, text, color)
	local gui = Instance.new("BillboardGui")
	gui.Name = "WorldLabel"
	gui.Size = UDim2.fromOffset(190, 42)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = 75
	gui.AlwaysOnTop = false
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextSize = 17
	label.TextWrapped = true
	label.TextStrokeTransparency = 0.6
	label.Parent = gui
end

local function makeTree(parent, position, scale)
	local model = Instance.new("Model")
	model.Name = "Tree"
	model.Parent = parent

	makePart(model, "Trunk", Vector3.new(2, 7, 2) * scale, CFrame.new(position + Vector3.new(0, 3.5 * scale, 0)), Color3.fromRGB(105, 76, 48), Enum.Material.Wood)
	local crown = makePart(model, "Crown", Vector3.new(8, 8, 8) * scale, CFrame.new(position + Vector3.new(0, 9 * scale, 0)), Color3.fromRGB(55, 148, 77), Enum.Material.Grass)
	crown.Shape = Enum.PartType.Ball
end

local function makeBuilding(parent, name, position, size, color)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent

	makePart(model, "Body", size, CFrame.new(position + Vector3.new(0, size.Y / 2, 0)), color, Enum.Material.Concrete)
	local glass = makePart(model, "Glass", Vector3.new(size.X * 0.72, size.Y * 0.56, 0.35), CFrame.new(position + Vector3.new(0, size.Y * 0.55, -size.Z / 2 - 0.19)), Color3.fromRGB(90, 170, 205), Enum.Material.Glass)
	glass.Transparency = 0.25
	makePart(model, "RoofGarden", Vector3.new(size.X * 0.75, 1, size.Z * 0.75), CFrame.new(position + Vector3.new(0, size.Y + 0.5, 0)), COLORS.Grass, Enum.Material.Grass)
end

-- หน้าตาของ NPC แต่ละตัว ใช้กับ HumanoidDescription เพื่อสร้างตัวละคร R15 จริง
--
-- ช่องที่ใส่เพิ่มได้ (ดูวิธีหา ID ที่ docs/NPC_GUIDE.md):
--   UserId        ลอกอวตารของบัญชี Roblox นั้นมาทั้งชุด — วิธีที่ได้ผลสวยเร็วที่สุด
--   Shirt / Pants ID เสื้อและกางเกงแบบ Classic
--   Face          ID หน้า
--   Hair / Hat    ID ผมและหมวก
--   IdleAnimation ID ท่ายืน ทำให้ NPC ขยับหายใจแทนที่จะยืนแข็ง
-- เว้นว่างไว้ = ใช้สีล้วนตามด้านล่าง
local NPC_LOOKS = {
	MaliGuide = { Body = Color3.fromRGB(92, 205, 135), Skin = Color3.fromRGB(255, 218, 181), Height = 1.00, Width = 0.94, Head = 1.00, Badge = Color3.fromRGB(76, 210, 145), Hair = Color3.fromRGB(76, 51, 38) },
	FactoryEngineer = { Body = Color3.fromRGB(238, 160, 67), Skin = Color3.fromRGB(232, 190, 150), Height = 1.05, Width = 1.08, Head = 1.00, Badge = Color3.fromRGB(255, 224, 88), Hair = Color3.fromRGB(62, 56, 52) },
	RiverScientist = { Body = Color3.fromRGB(76, 173, 214), Skin = Color3.fromRGB(245, 205, 170), Height = 1.00, Width = 0.92, Head = 1.00, Badge = Color3.fromRGB(113, 235, 232), Hair = Color3.fromRGB(38, 62, 74) },
	BeachFisherman = { Body = Color3.fromRGB(58, 96, 148), Skin = Color3.fromRGB(214, 168, 120), Height = 1.02, Width = 1.12, Head = 0.98, Badge = Color3.fromRGB(126, 214, 240), Hair = Color3.fromRGB(216, 214, 208) },
	ForestKeeper = { Body = Color3.fromRGB(122, 148, 88), Skin = Color3.fromRGB(238, 205, 175), Height = 0.90, Width = 0.98, Head = 1.05, Badge = Color3.fromRGB(148, 228, 132), Hair = Color3.fromRGB(228, 228, 222) },
}

-- ทางที่ 1: ใช้ Model ที่ผู้ใช้วางเองใน ServerStorage.StoryNpcModels (สร้างด้วย Rig Builder แล้วแต่งตัวได้เต็มที่)
local function cloneCustomNpc(npcId)
	local library = ServerStorage:FindFirstChild("StoryNpcModels")
	local template = library and library:FindFirstChild(npcId)
	if template and template:IsA("Model") then
		return template:Clone()
	end
	return nil
end

-- ของตกแต่งเสริม (prop) จาก Toolbox ที่ผู้ใช้เอาไปวางเองใน ServerStorage.PropOverrides
-- Rojo ไม่ sync ServerStorage จึงไม่โดนลบทับตอนโลก rebuild เหมือน StoryNpcModels ด้านบน
-- ถ้ายังไม่มีคนใส่ prop ชื่อนั้นไว้ ฟังก์ชันนี้จะคืนค่า nil เฉยๆ ไม่ error กันเผื่อยังใส่ไม่ครบทุกชิ้น
-- targetHeight ปรับสเกลของทุก prop ให้สูงเท่ากันตามที่ตั้งใจ เพราะโมเดลจาก Toolbox แต่ละอันสัดส่วนจริงต่างกันมาก
-- (วัดจริงเจอ Billboard สูงถึง 48 หน่วย ในขณะที่ FireHydrant สูงแค่ 3.5 หน่วย) สเกลคำนวณสดจาก bounding box จริง ณ ตอนวาง
local function placeProp(zone, offset, propName, localPosition, rotationDegrees, targetHeight)
	local library = ServerStorage:FindFirstChild("PropOverrides")
	local template = library and library:FindFirstChild(propName)
	if not template then
		return nil
	end

	local clone = template:Clone()

	if targetHeight and clone:IsA("Model") then
		local ok = pcall(function()
			local _, size = clone:GetBoundingBox()
			if size.Y > 0.01 then
				clone:ScaleTo(targetHeight / size.Y)
			end
		end)
		if not ok then
			warn("[Prop] Could not scale", propName)
		end
	end

	local cframe = CFrame.new(offset + localPosition) * CFrame.Angles(0, math.rad(rotationDegrees or 0), 0)
	clone.Parent = zone
	-- แปะ tag ไว้ให้สคริปต์ export (ดูคู่มือ) หาเจอง่ายๆ ตอนพี่ปรับตำแหน่งเองใน Play mode แล้วอยากบันทึกกลับ
	clone:SetAttribute("PropTemplate", propName)

	if clone:IsA("Model") then
		clone:PivotTo(cframe)
		for _, descendant in ipairs(clone:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
			end
		end
	elseif clone:IsA("BasePart") then
		clone.CFrame = cframe
		clone.Anchored = true
	end

	return clone
end

-- ถ้ามีโมเดลตึกจริงชื่อตรงกันใน ServerStorage.PropOverrides ใช้อันนั้นแทนกล่องธรรมดาของ makeBuilding
-- position คือจุดพื้นเหมือน makeBuilding ทุกประการ (แปลงเป็นจุดกึ่งกลางให้ placeProp เอง)
-- NPC/ประตู/ร้านที่อยู่ใกล้ตึกวางพิกัดแยกต่างหากอยู่แล้ว จึงไม่ต้องย้ายอะไรเพิ่มตอนสลับโมเดล
local function placeBuildingOrProp(zone, name, position, size, color)
	local replaced = placeProp(zone, Vector3.zero, name, position + Vector3.new(0, size.Y / 2, 0), 0, size.Y)
	if replaced then
		return replaced
	end
	return makeBuilding(zone, name, position, size, color)
end

-- ทั้งโซนสร้างจาก ServerStorage.ZoneTemplates.<ZoneId> ได้ทั้งหมด (พี่จัดฉากเองใน Studio ได้เต็มที่)
-- ในโมเดล template ถ้าวาง Part ชื่อ Marker_xxx ไว้ โค้ดจะเอาตำแหน่งนั้นไปวางองค์ประกอบเกม (ร้าน/NPC/พอร์ทัล ฯลฯ)
-- ไม่มี template ก็ fallback ไปสร้างแบบเดิมทั้งหมด ผสมกันได้ (มี template แต่ไม่มี marker บางอัน ก็ใช้ตำแหน่งเริ่มต้น)
local function findZoneTemplate(zoneId)
	local templates = ServerStorage:FindFirstChild("ZoneTemplates")
	return templates and templates:FindFirstChild(zoneId)
end

local function findMarker(root, markerName)
	if not root then
		return nil
	end
	local marker = root:FindFirstChild(markerName, true)
	if marker and marker:IsA("BasePart") then
		return marker.Position
	end
	return nil
end

-- โคลนภาพรวมทั้ง template (พื้น/ถนน/ตึก/ของตกแต่งที่พี่จัดเอง) เข้าไปในโซน แล้ว anchor ให้หมด
local function applyZoneTemplate(zone, template)
	local visuals = template:Clone()
	visuals.Name = "CustomVisuals"
	visuals.Parent = zone
	for _, descendant in ipairs(visuals:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	return visuals
end

-- ทางที่ 2: ให้ engine สร้างตัวละคร R15 จริง
-- ถ้าใส่ UserId จะลอกหน้าตาอวตารของบัญชีนั้นมาทั้งชุด ไม่งั้นก็ประกอบจากสีและ asset ที่ระบุไว้
local function buildDescription(look)
	local description

	if look.UserId and look.UserId > 0 then
		description = Players:GetHumanoidDescriptionFromUserId(look.UserId)
	else
		description = Instance.new("HumanoidDescription")
		description.HeadColor = look.Skin
		description.TorsoColor = look.Body
		description.LeftArmColor = look.Skin
		description.RightArmColor = look.Skin
		description.LeftLegColor = look.Body
		description.RightLegColor = look.Body
	end

	-- ค่าที่ระบุเองจะทับของที่ลอกมาเสมอ เว้นว่างไว้ = ใช้ของเดิม
	if look.Shirt then description.Shirt = look.Shirt end
	if look.Pants then description.Pants = look.Pants end
	if look.Face then description.Face = look.Face end
	if look.Hair then description.HairAccessory = tostring(look.Hair) end
	if look.Hat then description.HatAccessory = tostring(look.Hat) end
	if look.IdleAnimation then description.IdleAnimation = look.IdleAnimation end

	description.HeightScale = look.Height
	description.WidthScale = look.Width
	description.HeadScale = look.Head
	return description
end

local function createRigNpc(look)
	local success, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(buildDescription(look), Enum.HumanoidRigType.R15)
	end)
	if success and model then
		return model
	end
	warn("[Bootstrap] R15 rig unavailable, using block NPC instead:", model)
	return nil
end

-- ทางที่ 3 (สำรอง): ตุ๊กตาบล็อกแบบเดิม ใช้เมื่อสองทางบนใช้ไม่ได้ จะได้ไม่มีวันไม่มี NPC เลย
local function makeBlockNpc(parent, npcId, footPosition, look)
	local bodyColor, badgeColor, hairColor = look.Body, look.Badge, look.Hair
	local model = Instance.new("Model")
	model.Name = npcId
	model.Parent = parent

	local root = makePart(model, "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(footPosition + Vector3.new(0, 3, 0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	root.Transparency = 1
	root.CanCollide = false
	local body = makePart(model, "Body", Vector3.new(3.2, 4, 2), CFrame.new(footPosition + Vector3.new(0, 4, 0)), bodyColor, Enum.Material.SmoothPlastic)
	local leftLeg = makePart(model, "LeftLeg", Vector3.new(1.05, 2, 1.05), CFrame.new(footPosition + Vector3.new(-0.72, 1, 0)), Color3.fromRGB(55, 75, 72), Enum.Material.SmoothPlastic)
	local rightLeg = makePart(model, "RightLeg", Vector3.new(1.05, 2, 1.05), CFrame.new(footPosition + Vector3.new(0.72, 1, 0)), Color3.fromRGB(55, 75, 72), Enum.Material.SmoothPlastic)
	local leftArm = makePart(model, "LeftArm", Vector3.new(0.75, 3.2, 0.9), CFrame.new(footPosition + Vector3.new(-1.92, 4.1, 0)), bodyColor, Enum.Material.SmoothPlastic)
	local rightArm = makePart(model, "RightArm", Vector3.new(0.75, 3.2, 0.9), CFrame.new(footPosition + Vector3.new(1.92, 4.1, 0)), bodyColor, Enum.Material.SmoothPlastic)
	local head = makePart(model, "Head", Vector3.new(2.7, 2.7, 2.7), CFrame.new(footPosition + Vector3.new(0, 7.2, 0)), Color3.fromRGB(255, 218, 181), Enum.Material.SmoothPlastic)
	head.Shape = Enum.PartType.Ball
	local hair = makePart(model, "Hair", Vector3.new(2.9, 1.25, 2.9), CFrame.new(footPosition + Vector3.new(0, 8.05, 0)), hairColor or Color3.fromRGB(76, 51, 38), Enum.Material.SmoothPlastic)
	hair.Shape = Enum.PartType.Ball
	local badge = makePart(model, "Badge", Vector3.new(1.1, 1.1, 0.25), CFrame.new(footPosition + Vector3.new(0, 4.5, -1.12)), badgeColor, Enum.Material.Neon)
	badge.Shape = Enum.PartType.Ball
	body.CanCollide = false
	leftLeg.CanCollide = false
	rightLeg.CanCollide = false
	leftArm.CanCollide = false
	rightArm.CanCollide = false
	head.CanCollide = false
	hair.CanCollide = false
	badge.CanCollide = false
	model.PrimaryPart = root
	return model
end

local function makeStoryNpc(parent, npcId, footPosition)
	local definition = Config.Story.Npcs[npcId]
	local displayName = definition and definition.DisplayName or npcId
	local look = NPC_LOOKS[npcId] or NPC_LOOKS.MaliGuide

	local model = cloneCustomNpc(npcId) or createRigNpc(look)
	local isRig = model ~= nil
	if not isRig then
		model = makeBlockNpc(parent, npcId, footPosition, look)
	end

	model.Name = npcId
	model:SetAttribute("StoryNpc", true)
	model:SetAttribute("NpcId", npcId)
	model:SetAttribute("DisplayName", displayName)
	model.Parent = parent

	if isRig then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayName = displayName
			-- ปิดป้ายชื่อของ Humanoid เพราะเรามี BillboardGui ธีมเกมอยู่แล้ว
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.WalkSpeed = 0
			humanoid.JumpHeight = 0
			humanoid.BreakJointsOnDeath = false
		end

		-- ยึดเฉพาะ HumanoidRootPart ส่วนอื่นห้อยไว้กับ Motor6D
		-- ถ้ายึดหมดทุกชิ้นจะใส่อนิเมชันยืนหายใจทีหลังไม่ได้
		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.CanCollide = false
				descendant.Massless = true
				descendant.Anchored = descendant.Name == "HumanoidRootPart"
			end
		end
		model:PivotTo(CFrame.new(footPosition + Vector3.new(0, 3, 0)))
	end

	local head = model:FindFirstChild("Head")
	if head then
		addLabel(head, displayName, Color3.fromRGB(238, 255, 244))
	end
	return model
end

-- origin = จุดกึ่งกลางสถานีในพิกัดโลก; compact ใช้กับโซนนอกเมืองให้เล็กลง
-- ถังขยะ 3 สีที่มองเห็นได้จริงหน้า Recycling Hub อ่านชื่อ/สี/คำอธิบายจาก Config.Trash.Bins ทั้งหมด
-- ไม่ใช่กลไกเก็บ (ยังกด E ที่แท่น Intake เหมือนเดิม) แต่ทำให้แนวคิด "แยกสีถัง" มองเห็นได้จริงในโลกเกม
local function makeSortingBins(parent, origin, compact)
	local binZ = compact and 4.8 or 5.6
	local spacing = compact and 3.6 or 4.8
	local xs = { -spacing, 0, spacing }
	local order = { "Green", "Blue", "Red" }
	local trim = Color3.fromRGB(56, 60, 56)
	local cylinder = Enum.PartType.Cylinder

	for index, binId in ipairs(order) do
		local bin = Config.Trash.Bins[binId]
		if bin then
			local base = CFrame.new(origin + Vector3.new(xs[index], 0, binZ))

			-- ฐานวงแหวนแตะพื้น กว้างกว่าตัวถังเล็กน้อยให้ดูตั้งมั่นคง
			local foot = makePart(parent, "BinFoot_" .. binId, Vector3.new(0.22, 2.3, 2.3), base * CFrame.new(0, 0.11, 0), trim, Enum.Material.Metal)
			foot.Shape = cylinder
			foot.CFrame *= CFrame.Angles(0, 0, math.rad(90))

			-- ตัวถังหลัก สูงประมาณครึ่งตัวละคร มองเห็นชัดจากระยะไกล
			local body = makePart(parent, "BinBody_" .. binId, Vector3.new(3.0, 2.0, 2.0), base * CFrame.new(0, 1.6, 0), bin.Color, Enum.Material.SmoothPlastic)
			body.Shape = cylinder
			body.CFrame *= CFrame.Angles(0, 0, math.rad(90))

			-- ขอบปากถังสีเข้ม ตัดกับสีถังให้แยกชั้นตัวถัง/ฝาชัดเจน
			local rim = makePart(parent, "BinRim_" .. binId, Vector3.new(0.22, 2.24, 2.24), base * CFrame.new(0, 3.05, 0), trim, Enum.Material.Metal)
			rim.Shape = cylinder
			rim.CFrame *= CFrame.Angles(0, 0, math.rad(90))

			-- ฝาถังแบนกว้างกว่าตัวถัง
			local lid = makePart(parent, "BinLid_" .. binId, Vector3.new(0.3, 2.4, 2.4), base * CFrame.new(0, 3.32, 0), trim, Enum.Material.SmoothPlastic)
			lid.Shape = cylinder
			lid.CFrame *= CFrame.Angles(0, 0, math.rad(90))

			-- ช่องทิ้งขยะสีเข้มบนฝา ทำให้เห็นชัดว่าเป็น "ถังขยะ" ไม่ใช่เสาหรือถังน้ำมัน
			makePart(parent, "BinSlot_" .. binId, Vector3.new(1.0, 0.1, 0.32), base * CFrame.new(0, 3.48, 0), Color3.fromRGB(20, 22, 20), Enum.Material.SmoothPlastic)

			addLabel(rim, string.format("%s\n%s", bin.DisplayName, bin.Description), Color3.fromRGB(255, 255, 255))
		end
	end
end

local function makeRecyclingStation(parent, origin, compact)
	origin = origin or Vector3.new(0, 0, -66)
	local model = Instance.new("Model")
	model.Name = "RecyclingStation"
	model.Parent = parent

	local width = compact and 15 or 22
	local depth = compact and 11 or 13
	local postX = compact and 6 or 9
	local postZ = compact and 4 or 5

	makePart(model, "Base", Vector3.new(width, 1, depth), CFrame.new(origin + Vector3.new(0, 1.5, 0)), COLORS.Concrete, Enum.Material.Concrete)
	makePart(model, "Roof", Vector3.new(width, 1, depth), CFrame.new(origin + Vector3.new(0, 11, 0)), COLORS.DarkGreen, Enum.Material.Metal)
	for _, x in ipairs({ -postX, postX }) do
		for _, z in ipairs({ -postZ, postZ }) do
			makePart(model, "Post", Vector3.new(1, 10, 1), CFrame.new(origin + Vector3.new(x, 6, z)), COLORS.DarkGreen, Enum.Material.Metal)
		end
	end

	local sign = makePart(model, "Sign", Vector3.new(13, 4, 1), CFrame.new(origin + Vector3.new(0, 8, -6)), COLORS.Accent, Enum.Material.Neon)
	addLabel(sign, "♻ RECYCLING HUB", Color3.fromRGB(240, 255, 247))
	local intake = makePart(model, "Intake", Vector3.new(8, 1.2, 8), CFrame.new(origin + Vector3.new(0, 2.7, 0)), COLORS.Accent, Enum.Material.Neon)
	intake.Shape = Enum.PartType.Cylinder
	intake.CFrame *= CFrame.Angles(0, 0, math.rad(90))
	addLabel(intake, "กด E เพื่อรีไซเคิล", Color3.fromRGB(240, 255, 247))

	makeSortingBins(model, origin, compact)
end

local function makeUpgradeShop(parent, origin)
	origin = origin or Vector3.new(36, 0, 20)
	local model = Instance.new("Model")
	model.Name = "UpgradeShop"
	model.Parent = parent

	makePart(model, "Counter", Vector3.new(12, 4, 5), CFrame.new(origin + Vector3.new(0, 3.2, 0)), Color3.fromRGB(255, 225, 139), Enum.Material.SmoothPlastic)
	makePart(model, "Awning", Vector3.new(14, 1, 7), CFrame.new(origin + Vector3.new(0, 6.2, 0)), COLORS.DarkGreen, Enum.Material.SmoothPlastic)
	local terminal = makePart(model, "Terminal", Vector3.new(4.5, 4.5, 1.2), CFrame.new(origin + Vector3.new(0, 4.4, -3.2)), COLORS.Accent, Enum.Material.Neon)
	terminal:SetAttribute("ShopTerminal", true)
	addLabel(terminal, "ร้านอัปเกรด Eco", Color3.fromRGB(240, 255, 247))
	local coin = makePart(model, "CoinSign", Vector3.new(2.2, 2.2, 0.4), CFrame.new(origin + Vector3.new(0, 4.8, -0.7)), Color3.fromRGB(250, 190, 72), Enum.Material.Neon)
	coin.Shape = Enum.PartType.Cylinder
	coin.CFrame *= CFrame.Angles(0, math.rad(90), 0)
end

local function makeCosmeticShop(parent, origin)
	origin = origin or Vector3.new(-36, 0, 20)
	local model = Instance.new("Model")
	model.Name = "CosmeticShop"
	model.Parent = parent

	makePart(model, "Counter", Vector3.new(12, 4, 5), CFrame.new(origin + Vector3.new(0, 3.2, 0)), Color3.fromRGB(238, 205, 255), Enum.Material.SmoothPlastic)
	makePart(model, "Awning", Vector3.new(14, 1, 7), CFrame.new(origin + Vector3.new(0, 6.2, 0)), Color3.fromRGB(150, 96, 190), Enum.Material.SmoothPlastic)
	local terminal = makePart(model, "Terminal", Vector3.new(4.5, 4.5, 1.2), CFrame.new(origin + Vector3.new(0, 4.4, -3.2)), Color3.fromRGB(196, 132, 240), Enum.Material.Neon)
	terminal:SetAttribute("CosmeticTerminal", true)
	addLabel(terminal, "ร้านแต่งตัว Guardian", Color3.fromRGB(252, 245, 255))
	local mirror = makePart(model, "Mirror", Vector3.new(3.4, 4.6, 0.4), CFrame.new(origin + Vector3.new(4.6, 5.4, -1.2)), Color3.fromRGB(215, 240, 255), Enum.Material.Glass)
	mirror.Transparency = 0.25
end

local function makeLeaderboardBoard(parent, origin, facePosition)
	origin = origin or Vector3.new(0, 0, 42)
	local model = Instance.new("Model")
	model.Name = "LeaderboardBoard"
	model.Parent = parent

	-- วางไว้หน้าจุดเกิดเสมอ ให้ผู้เล่นเห็นอันดับทันทีที่เข้าเกม
	local spawnPosition = facePosition or Vector3.new(0, 8.5, 25)
	makePart(model, "PostLeft", Vector3.new(0.9, 9, 0.9), CFrame.new(origin + Vector3.new(-6, 4.5, 0)), COLORS.DarkGreen, Enum.Material.Metal)
	makePart(model, "PostRight", Vector3.new(0.9, 9, 0.9), CFrame.new(origin + Vector3.new(6, 4.5, 0)), COLORS.DarkGreen, Enum.Material.Metal)

	-- Front (-Z) คือหน้าที่ SurfaceGui ใช้ และ lookAt ทำให้ -Z ชี้กลับไปที่จุดเกิด
	local face = makePart(model, "Face", Vector3.new(15, 9.5, 0.6), CFrame.lookAt(origin + Vector3.new(0, 8.5, 0), spawnPosition), Color3.fromRGB(255, 250, 232), Enum.Material.SmoothPlastic)
	face.CanCollide = false

	local surface = Instance.new("SurfaceGui")
	surface.Name = "BoardGui"
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(560, 360)
	surface.LightInfluence = 0.2
	surface.MaxDistance = 140
	surface.Parent = face

	local background = Instance.new("Frame")
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Color3.fromRGB(255, 250, 232)
	background.BorderSizePixel = 0
	background.Parent = surface

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = UDim2.fromOffset(0, 14)
	title.Size = UDim2.new(1, 0, 0, 52)
	title.BackgroundTransparency = 1
	title.Text = "🏆  อันดับผู้พิทักษ์สีเขียว"
	title.TextColor3 = Color3.fromRGB(39, 139, 91)
	title.TextSize = 36
	title.Font = Enum.Font.GothamBlack
	title.Parent = background

	local entries = Instance.new("TextLabel")
	entries.Name = "Entries"
	entries.Position = UDim2.fromOffset(26, 74)
	entries.Size = UDim2.new(1, -52, 1, -92)
	entries.BackgroundTransparency = 1
	entries.Text = "กำลังโหลดอันดับ..."
	entries.TextColor3 = Color3.fromRGB(29, 62, 48)
	entries.TextSize = 26
	entries.TextXAlignment = Enum.TextXAlignment.Left
	entries.TextYAlignment = Enum.TextYAlignment.Top
	entries.Font = Enum.Font.GothamMedium
	entries.Parent = background
end

local function makeCinematicAnchors(world)
	local folder = Instance.new("Folder")
	folder.Name = "CinematicAnchors"
	folder.Parent = world

	local targets = {
		{ "01_Opening", Vector3.new(0, 72, 120), Vector3.new(0, 8, 0) },
		{ "02_CitySweep", Vector3.new(-105, 38, 45), Vector3.new(0, 8, -15) },
		{ "03_Recycling", Vector3.new(35, 25, -100), Vector3.new(0, 7, -62) },
		{ "04_Hero", Vector3.new(0, 18, 38), Vector3.new(0, 6, 0) },
	}

	for _, data in ipairs(targets) do
		local anchor = makePart(folder, data[1], Vector3.one, CFrame.lookAt(data[2], data[3]), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		anchor.Transparency = 1
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
	end
end

local function makeTrashSpawns(zone, offset, includeTutorial, customPositions)
	offset = offset or Vector3.zero
	local folder = Instance.new("Folder")
	folder.Name = "TrashSpawns"
	folder.Parent = zone

	if includeTutorial then
		local tutorialSpawn = makePart(
			folder, "TutorialSpawn", Vector3.new(2, 0.2, 2),
			CFrame.new(offset + Vector3.new(6, 2.2, 25)), Color3.fromRGB(255, 80, 80), Enum.Material.Neon
		)
		tutorialSpawn.Transparency = 1
		tutorialSpawn.CanCollide = false
		tutorialSpawn.CanQuery = false
		tutorialSpawn.CanTouch = false
	end

	local positions = customPositions or {
		Vector3.new(-72, 2.2, -42), Vector3.new(-55, 2.2, -12), Vector3.new(-70, 2.2, 36),
		Vector3.new(-35, 2.2, 62), Vector3.new(-12, 2.2, 48), Vector3.new(18, 2.2, 67),
		Vector3.new(55, 2.2, 48), Vector3.new(70, 2.2, 19), Vector3.new(62, 2.2, -25),
		Vector3.new(74, 2.2, -53), Vector3.new(36, 2.2, -45), Vector3.new(20, 2.2, -20),
		Vector3.new(-20, 2.2, -26), Vector3.new(-38, 2.2, -48), Vector3.new(-18, 2.2, 18),
		Vector3.new(16, 2.2, 23), Vector3.new(42, 2.2, 8), Vector3.new(-46, 2.2, 10),
		Vector3.new(88, 2.2, 72), Vector3.new(-88, 2.2, 70), Vector3.new(88, 2.2, -72),
		Vector3.new(-88, 2.2, -72), Vector3.new(8, 2.2, 88), Vector3.new(-8, 2.2, -88),
	}

	for index, position in ipairs(positions) do
		local spawn = makePart(folder, string.format("Spawn%02d", index), Vector3.new(2, 0.2, 2), CFrame.new(offset + position), Color3.fromRGB(255, 80, 80), Enum.Material.Neon)
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.CanTouch = false
	end
end

local function makeArrival(zone, position)
	local arrival = makePart(zone, "Arrival", Vector3.new(8, 0.4, 8), CFrame.new(position), COLORS.Accent, Enum.Material.Neon)
	arrival.Transparency = 0.35
	arrival.CanCollide = false
	arrival:SetAttribute("ZoneArrival", true)
	return arrival
end

local function makePortal(parent, name, position, targetZone, labelText, color)
	local portal = makePart(parent, name, Vector3.new(0.7, 10, 10), CFrame.new(position), color or COLORS.Accent, Enum.Material.Neon)
	portal.Shape = Enum.PartType.Cylinder
	portal.CFrame *= CFrame.Angles(0, 0, math.rad(90))
	portal.CanCollide = false
	portal:SetAttribute("TargetZone", targetZone)
	addLabel(portal, labelText, Color3.fromRGB(245, 255, 248))
	return portal
end

local function makeZoneVolume(zone, center)
	local volume = makePart(zone, "ZoneVolume", Vector3.new(220, 80, 220), CFrame.new(center + Vector3.new(0, 39, 0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	volume.Transparency = 1
	volume.CanCollide = false
	volume.CanQuery = false
	volume.CanTouch = false
	return volume
end

local function zoneWeatherKind(zoneId)
	for _, zone in ipairs(Config.Zones) do
		if zone.Id == zoneId then
			return zone.Weather
		end
	end
	return nil
end

-- บรรยากาศประจำโซนล้วนๆ (อนุภาค/หมอก/ฟ้าร้อง) ไม่แตะสูตรคะแนน ความเร็ว หรือระยะมองเห็นที่ใช้เล่นจริง
local WEATHER_PRESETS = {
	Breezy = {
		ParticleColor = Color3.fromRGB(235, 220, 180), ParticleRate = 4, ParticleSize = 0.35,
		ParticleSpeed = NumberRange.new(4, 7), ParticleLifetime = NumberRange.new(3, 5), Height = 22,
	},
	Misty = {
		CanopyColor = Color3.fromRGB(210, 220, 215), CanopyTransparency = 0.9,
		ParticleColor = Color3.fromRGB(230, 235, 232), ParticleRate = 6, ParticleSize = 3.2,
		ParticleSpeed = NumberRange.new(1, 2.5), ParticleLifetime = NumberRange.new(6, 10), Height = 14,
	},
	Hazy = {
		CanopyColor = Color3.fromRGB(150, 138, 118), CanopyTransparency = 0.84,
		ParticleColor = Color3.fromRGB(140, 128, 108), ParticleRate = 8, ParticleSize = 2.6,
		ParticleSpeed = NumberRange.new(1, 2), ParticleLifetime = NumberRange.new(5, 8), Height = 30,
	},
	Stormy = {
		CanopyColor = Color3.fromRGB(58, 66, 78), CanopyTransparency = 0.72,
		ParticleColor = Color3.fromRGB(190, 205, 225), ParticleRate = 60, ParticleSize = 0.15,
		ParticleSpeed = NumberRange.new(40, 55), ParticleLifetime = NumberRange.new(1, 1.4),
		Height = 78, Rain = true, Lightning = true,
	},
}

local function makeZoneWeather(parent, center, kind)
	local preset = kind and WEATHER_PRESETS[kind]
	if not preset then
		return
	end

	if preset.CanopyColor then
		local canopy = makePart(parent, "WeatherCanopy", Vector3.new(230, 1, 230), CFrame.new(center + Vector3.new(0, 85, 0)), preset.CanopyColor, Enum.Material.SmoothPlastic)
		canopy.Transparency = preset.CanopyTransparency
		canopy.CanCollide = false
		canopy.CanQuery = false
	end

	local anchor = makePart(parent, "WeatherEmitter", Vector3.new(200, 0.2, 200), CFrame.new(center + Vector3.new(0, preset.Height, 0)), preset.ParticleColor, Enum.Material.SmoothPlastic)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(preset.ParticleColor)
	emitter.Size = NumberSequence.new(preset.ParticleSize)
	emitter.Lifetime = preset.ParticleLifetime
	emitter.Rate = preset.ParticleRate
	emitter.Speed = preset.ParticleSpeed
	emitter.SpreadAngle = preset.Rain and Vector2.new(2, 2) or Vector2.new(180, 40)
	emitter.Transparency = NumberSequence.new(preset.Rain and 0.3 or 0.55)
	emitter.Acceleration = preset.Rain and Vector3.new(0, -80, 0) or Vector3.new(0, 0, 0)
	emitter.Parent = anchor

	if preset.Lightning then
		local flash = Instance.new("PointLight")
		flash.Color = Color3.fromRGB(220, 230, 255)
		flash.Brightness = 0
		flash.Range = 90
		flash.Parent = anchor
		task.spawn(function()
			while anchor.Parent do
				task.wait(math.random(8, 16))
				if not anchor.Parent then
					break
				end
				flash.Brightness = 6
				task.wait(0.08)
				if anchor.Parent then
					flash.Brightness = 0
				end
			end
		end)
	end
end

local function buildBeach(zones)
	local offset = Vector3.new(300, 0, 0)
	local beach = Instance.new("Model")
	beach.Name = "Beach"
	beach:SetAttribute("ZoneId", "Beach")
	beach.Parent = zones
	makeZoneVolume(beach, offset)
	makeZoneWeather(beach, offset, zoneWeatherKind("Beach"))
	-- หาดสิ้นสุดที่ z = 44 แล้วปล่อยให้เป็นทะเลจริงที่ว่ายน้ำได้ต่อจากนั้น
	makePart(beach, "Sand", Vector3.new(220, 2, 154), CFrame.new(offset + Vector3.new(0, 0, -33)), Color3.fromRGB(239, 213, 150), Enum.Material.Sand)
	fillWater(offset + Vector3.new(0, -3.7, 77), Vector3.new(220, 8.6, 66))
	for _, relative in ipairs({
		Vector3.new(-72, 1, -48), Vector3.new(-45, 1, 30), Vector3.new(55, 1, -35), Vector3.new(78, 1, 28),
	}) do makeTree(beach, offset + relative, 0.85) end
	local title = makePart(beach, "BeachSign", Vector3.new(16, 5, 1), CFrame.new(offset + Vector3.new(0, 5, -82)), Color3.fromRGB(85, 190, 220), Enum.Material.Neon)
	addLabel(title, "🏖 ชายหาดสะอาด", Color3.fromRGB(245, 255, 250))
	makeStoryNpc(beach, "BeachFisherman", offset + Vector3.new(-40, 1, 20))
	makeArrival(beach, offset + Vector3.new(0, 2.5, -68))
	makePortal(beach, "ReturnPortal", offset + Vector3.new(0, 2.3, -88), "City", "กลับเมือง", COLORS.Accent)
	makeRecyclingStation(beach, offset + Vector3.new(58, 0, -58), true)
	-- หาดจบที่ z = 44 จุดเกิดขยะจึงต้องอยู่ในเขตทราย ยกเว้นสองจุดสุดท้ายที่ตั้งใจให้ลอยในทะเล
	makeTrashSpawns(beach, offset, false, {
		Vector3.new(-72, 2.2, -42), Vector3.new(-55, 2.2, -12), Vector3.new(-70, 2.2, 20),
		Vector3.new(-35, 2.2, 30), Vector3.new(-12, 2.2, 12), Vector3.new(18, 2.2, 35),
		Vector3.new(55, 2.2, 18), Vector3.new(70, 2.2, -19), Vector3.new(62, 2.2, -25),
		Vector3.new(74, 2.2, -53), Vector3.new(36, 2.2, -45), Vector3.new(20, 2.2, -20),
		Vector3.new(-20, 2.2, -26), Vector3.new(-38, 2.2, -48), Vector3.new(-18, 2.2, 18),
		Vector3.new(16, 2.2, 23), Vector3.new(42, 2.2, 8), Vector3.new(-46, 2.2, 10),
		Vector3.new(88, 2.2, 30), Vector3.new(-88, 2.2, 28), Vector3.new(88, 2.2, -72),
		Vector3.new(-88, 2.2, -72), Vector3.new(-30, 0.2, 62), Vector3.new(25, 0.2, 70),
	})
end

local function buildForest(zones)
	local offset = Vector3.new(-300, 0, 0)
	local forest = Instance.new("Model")
	forest.Name = "Forest"
	forest:SetAttribute("ZoneId", "Forest")
	forest.Parent = zones
	makeZoneVolume(forest, offset)
	makeZoneWeather(forest, offset, zoneWeatherKind("Forest"))
	makePart(forest, "Ground", Vector3.new(220, 2, 220), CFrame.new(offset), Color3.fromRGB(67, 132, 72), Enum.Material.Grass)
	makePart(forest, "Trail", Vector3.new(18, 0.45, 200), CFrame.new(offset + Vector3.new(0, 1.3, 0)), Color3.fromRGB(143, 113, 78), Enum.Material.Ground)
	for x = -80, 80, 32 do
		for z = -78, 78, 38 do
			if math.abs(x) > 18 then makeTree(forest, offset + Vector3.new(x, 1, z), 0.9 + ((x + z) % 3) * 0.08) end
		end
	end
	fillWater(offset + Vector3.new(58, 0.2, 36), Vector3.new(42, 3, 30))
	local title = makePart(forest, "ForestSign", Vector3.new(16, 5, 1), CFrame.new(offset + Vector3.new(0, 5, -82)), Color3.fromRGB(45, 125, 72), Enum.Material.Neon)
	addLabel(title, "🌲 ป่าผู้พิทักษ์", Color3.fromRGB(245, 255, 248))
	makeStoryNpc(forest, "ForestKeeper", offset + Vector3.new(-38, 1, 18))
	makeArrival(forest, offset + Vector3.new(0, 2.5, -68))
	makePortal(forest, "ReturnPortal", offset + Vector3.new(0, 2.3, -88), "City", "กลับเมือง", COLORS.Accent)
	makeRecyclingStation(forest, offset + Vector3.new(58, 0, -58), true)
	makeTrashSpawns(forest, offset, false)
end

local function buildFactory(zones)
	local offset = Vector3.new(0, 0, 300)
	local factory = Instance.new("Model")
	factory.Name = "Factory"
	factory:SetAttribute("ZoneId", "Factory")
	factory.Parent = zones
	makeZoneVolume(factory, offset)
	makeZoneWeather(factory, offset, zoneWeatherKind("Factory"))

	makePart(factory, "IndustrialGround", Vector3.new(220, 2, 220), CFrame.new(offset), Color3.fromRGB(112, 111, 105), Enum.Material.Concrete)
	makePart(factory, "ServiceRoad", Vector3.new(32, 0.5, 210), CFrame.new(offset + Vector3.new(0, 1.25, 0)), Color3.fromRGB(47, 50, 53), Enum.Material.Asphalt)

	for index, data in ipairs({
		{ Vector3.new(-60, 1, -35), Vector3.new(62, 30, 54), Color3.fromRGB(112, 126, 133) },
		{ Vector3.new(62, 1, 38), Vector3.new(58, 24, 66), Color3.fromRGB(126, 111, 103) },
	}) do
		local position, size, color = data[1], data[2], data[3]
		makeBuilding(factory, "FactoryHall" .. index, offset + position, size, color)
	end

	for index, position in ipairs({ Vector3.new(-78, 1, 34), Vector3.new(-57, 1, 47), Vector3.new(71, 1, -45) }) do
		local stack = makePart(factory, "SmokeStack" .. index, Vector3.new(42, 9, 9), CFrame.new(offset + position + Vector3.new(0, 21, 0)), Color3.fromRGB(91, 86, 82), Enum.Material.Brick)
		stack.Shape = Enum.PartType.Cylinder
		stack.CFrame *= CFrame.Angles(0, 0, math.rad(90))
		local band = makePart(factory, "StackBand" .. index, Vector3.new(3, 9.4, 9.4), CFrame.new(offset + position + Vector3.new(0, 29, 0)), Color3.fromRGB(238, 175, 61), Enum.Material.Metal)
		band.Shape = Enum.PartType.Cylinder
		band.CFrame *= CFrame.Angles(0, 0, math.rad(90))
	end

	local toxicPool = makePart(factory, "ToxicPool", Vector3.new(43, 0.8, 29), CFrame.new(offset + Vector3.new(62, 1.5, -52)), Color3.fromRGB(137, 218, 64), Enum.Material.Neon)
	toxicPool.Transparency = 0.18
	toxicPool.CanCollide = false
	local title = makePart(factory, "FactorySign", Vector3.new(19, 5, 1), CFrame.new(offset + Vector3.new(0, 5, -82)), Color3.fromRGB(225, 133, 51), Enum.Material.Neon)
	addLabel(title, "⚠ เขตโรงงานฟื้นฟู", Color3.fromRGB(255, 248, 229))
	makeStoryNpc(factory, "FactoryEngineer", offset + Vector3.new(24, 1, -8))
	makeArrival(factory, offset + Vector3.new(0, 2.5, -68))
	makePortal(factory, "ReturnPortal", offset + Vector3.new(0, 2.3, -88), "City", "กลับเมือง", COLORS.Accent)
	-- เลี่ยง ToxicPool ที่ (62, -52) จึงวางสถานีฝั่งตรงข้าม
	makeRecyclingStation(factory, offset + Vector3.new(-58, 0, 62), true)
	makeTrashSpawns(factory, offset, false, {
		Vector3.new(-20, 2.2, -72), Vector3.new(20, 2.2, -72), Vector3.new(-20, 2.2, -48),
		Vector3.new(20, 2.2, -48), Vector3.new(-20, 2.2, -24), Vector3.new(20, 2.2, -24),
		Vector3.new(-20, 2.2, 0), Vector3.new(20, 2.2, 0), Vector3.new(-20, 2.2, 24),
		Vector3.new(20, 2.2, 24), Vector3.new(-20, 2.2, 48), Vector3.new(20, 2.2, 48),
		Vector3.new(-20, 2.2, 72), Vector3.new(20, 2.2, 72), Vector3.new(-94, 2.2, -80),
		Vector3.new(94, 2.2, -80), Vector3.new(-94, 2.2, 80), Vector3.new(94, 2.2, 80),
		Vector3.new(-15, 2.2, 90), Vector3.new(15, 2.2, 90), Vector3.new(-15, 2.2, -92),
		Vector3.new(15, 2.2, -92), Vector3.new(-4, 2.2, 58), Vector3.new(4, 2.2, -58),
	})
end

local function buildRiver(zones)
	local offset = Vector3.new(0, 0, -300)
	local river = Instance.new("Model")
	river.Name = "River"
	river:SetAttribute("ZoneId", "River")
	river.Parent = zones
	makeZoneVolume(river, offset)
	makeZoneWeather(river, offset, zoneWeatherKind("River"))

	-- แยกตลิ่งซ้าย-ขวาเพื่อเปิดร่องน้ำตรงกลาง (x = -27..27) ให้เป็น Terrain water ที่ว่ายน้ำได้จริง
	makePart(river, "LeftBank", Vector3.new(83, 2, 220), CFrame.new(offset + Vector3.new(-68.5, 0, 0)), Color3.fromRGB(93, 148, 79), Enum.Material.Grass)
	makePart(river, "RightBank", Vector3.new(83, 2, 220), CFrame.new(offset + Vector3.new(68.5, 0, 0)), Color3.fromRGB(93, 148, 79), Enum.Material.Grass)
	fillWater(offset + Vector3.new(0, -3.7, 0), Vector3.new(54, 8.6, 220))
	for index, z in ipairs({ -48, 38 }) do
		makePart(river, "Bridge" .. index, Vector3.new(72, 1.4, 12), CFrame.new(offset + Vector3.new(0, 2.2, z)), Color3.fromRGB(139, 104, 70), Enum.Material.WoodPlanks)
	end
	for _, relative in ipairs({
		Vector3.new(-78, 1, -52), Vector3.new(-64, 1, 30), Vector3.new(-82, 1, 73),
		Vector3.new(76, 1, -68), Vector3.new(68, 1, 16), Vector3.new(82, 1, 67),
	}) do
		makeTree(river, offset + relative, 0.9)
	end
	for index, relative in ipairs({ Vector3.new(-36, 2, -10), Vector3.new(37, 2, 66), Vector3.new(34, 2, -74) }) do
		local pipe = makePart(river, "DrainPipe" .. index, Vector3.new(8, 8, 12), CFrame.new(offset + relative), Color3.fromRGB(91, 105, 108), Enum.Material.Metal)
		pipe.Shape = Enum.PartType.Cylinder
	end
	-- ป้าย จุดมาถึง และ portal ต้องอยู่บนตลิ่งซ้าย ไม่งั้นผู้เล่นจะโผล่กลางแม่น้ำ
	local title = makePart(river, "RiverSign", Vector3.new(18, 5, 1), CFrame.new(offset + Vector3.new(-50, 5, -82)), Color3.fromRGB(43, 157, 190), Enum.Material.Neon)
	addLabel(title, "💧 ภารกิจฟื้นฟูแม่น้ำ", Color3.fromRGB(240, 253, 255))
	makeStoryNpc(river, "RiverScientist", offset + Vector3.new(-44, 1, 38))
	makeArrival(river, offset + Vector3.new(-50, 2.5, -68))
	makePortal(river, "ReturnPortal", offset + Vector3.new(-50, 2.3, -88), "City", "กลับเมือง", COLORS.Accent)
	makeRecyclingStation(river, offset + Vector3.new(58, 0, -58), true)
	-- ร่องน้ำอยู่ที่ x = -27..27 จุดเกิดขยะจึงแบ่งเป็นสองตลิ่ง และหกจุดสุดท้ายลอยกลางแม่น้ำ
	makeTrashSpawns(river, offset, false, {
		Vector3.new(-40, 2.2, -80), Vector3.new(-58, 2.2, -55), Vector3.new(-45, 2.2, -20),
		Vector3.new(-70, 2.2, 5), Vector3.new(-38, 2.2, 25), Vector3.new(-62, 2.2, 55),
		Vector3.new(-90, 2.2, -35), Vector3.new(-48, 2.2, 80), Vector3.new(-85, 2.2, 45),
		Vector3.new(40, 2.2, -85), Vector3.new(58, 2.2, -42), Vector3.new(45, 2.2, -15),
		Vector3.new(70, 2.2, 10), Vector3.new(38, 2.2, 30), Vector3.new(62, 2.2, 58),
		Vector3.new(90, 2.2, -30), Vector3.new(48, 2.2, 85), Vector3.new(85, 2.2, 42),
		Vector3.new(-12, 0.2, -70), Vector3.new(10, 0.2, -30), Vector3.new(-8, 0.2, 5),
		Vector3.new(14, 0.2, 45), Vector3.new(-15, 0.2, 78), Vector3.new(5, 0.2, 95),
	})
end

local function buildCity(world)
	local zones = Instance.new("Folder")
	zones.Name = "Zones"
	zones.Parent = world

	local city = Instance.new("Model")
	city.Name = "City"
	city:SetAttribute("ZoneId", "City")
	city.Parent = zones

	makeZoneVolume(city, Vector3.zero)
	makeZoneWeather(city, Vector3.zero, zoneWeatherKind("City"))

	-- ถ้าพี่สร้าง ServerStorage.ZoneTemplates.City เองไว้ ใช้ทั้งฉากนั้นแทนพื้น/ถนน/ตึก/ต้นไม้ที่โค้ดสร้างเอง
	local template = findZoneTemplate("City")

	if template then
		applyZoneTemplate(city, template)
	else
		makePart(city, "Ground", Vector3.new(220, 2, 220), CFrame.new(0, 0, 0), COLORS.Grass, Enum.Material.Grass)
		makePart(city, "Road_NS", Vector3.new(28, 0.5, 220), CFrame.new(0, 1.25, 0), COLORS.Road, Enum.Material.Asphalt)
		makePart(city, "Road_EW", Vector3.new(220, 0.5, 28), CFrame.new(0, 1.25, 0), COLORS.Road, Enum.Material.Asphalt)
		makePart(city, "Plaza", Vector3.new(54, 0.8, 54), CFrame.new(0, 1.55, 0), COLORS.Concrete, Enum.Material.Concrete)
		local emblem = makePart(city, "GuardianEmblem", Vector3.new(18, 0.3, 18), CFrame.new(0, 2.1, 0), COLORS.Accent, Enum.Material.Neon)
		emblem.Shape = Enum.PartType.Cylinder
		emblem.CFrame = emblem.CFrame * CFrame.Angles(0, 0, math.rad(90))
		addLabel(emblem, "GREEN GUARDIAN", Color3.fromRGB(235, 255, 242))

		placeBuildingOrProp(city, "EcoTower", Vector3.new(-72, 1, -70), Vector3.new(32, 45, 30), Color3.fromRGB(222, 226, 220))
		placeBuildingOrProp(city, "CommunityCenter", Vector3.new(69, 1, -72), Vector3.new(36, 29, 30), Color3.fromRGB(235, 193, 105))
		placeBuildingOrProp(city, "GreenLab", Vector3.new(-74, 1, 69), Vector3.new(31, 35, 34), Color3.fromRGB(165, 205, 183))
		placeBuildingOrProp(city, "TransitHub", Vector3.new(72, 1, 70), Vector3.new(38, 24, 31), Color3.fromRGB(180, 190, 207))

		for _, position in ipairs({
			Vector3.new(-44, 1, -40), Vector3.new(44, 1, -40), Vector3.new(-44, 1, 40), Vector3.new(44, 1, 40),
			Vector3.new(-92, 1, 0), Vector3.new(92, 1, 0), Vector3.new(0, 1, 92), Vector3.new(0, 1, -94),
		}) do
			makeTree(city, position, 1)
		end

		-- ของตกแต่งเสริมจาก ServerStorage.PropOverrides (ถ้ายังไม่มีชื่อไหนก็แค่ข้ามไปเงียบๆ)
		placeProp(city, Vector3.zero, "MarketStall", Vector3.new(20, 1, 20), 225, 13)
		placeProp(city, Vector3.zero, "MarketStall", Vector3.new(-22, 1, -18), 45, 13)
		placeProp(city, Vector3.zero, "StreetLamp", Vector3.new(16, 0, 36), 0, 12)
		placeProp(city, Vector3.zero, "StreetLamp", Vector3.new(-16, 0, 36), 0, 12)
		placeProp(city, Vector3.zero, "StreetLamp", Vector3.new(16, 0, -36), 0, 12)
		placeProp(city, Vector3.zero, "StreetLamp", Vector3.new(-16, 0, -36), 0, 12)
		placeProp(city, Vector3.zero, "Bench", Vector3.new(14, 1, -14), 135, 3)
		placeProp(city, Vector3.zero, "Bench", Vector3.new(-14, 1, 14), -45, 3)
		placeProp(city, Vector3.zero, "Planter", Vector3.new(8, 1, 24), 0, 2.5)
		placeProp(city, Vector3.zero, "Planter", Vector3.new(-8, 1, -24), 0, 2.5)
		placeProp(city, Vector3.zero, "BusStop", Vector3.new(58, 0, 58), 200, 9)
		placeProp(city, Vector3.zero, "Billboard", Vector3.new(22, 0, -8), 250, 13)
		placeProp(city, Vector3.zero, "Statue", Vector3.new(-24, 0, 6), 30, 6)
		placeProp(city, Vector3.zero, "Mailbox", Vector3.new(24, 0, -22), 0, 3.5)
		placeProp(city, Vector3.zero, "FireHydrant", Vector3.new(13, 0, 55), 0, 2.2)
		placeProp(city, Vector3.zero, "FireHydrant", Vector3.new(-13, 0, -55), 0, 2.2)
		placeProp(city, Vector3.zero, "Bush", Vector3.new(-40, 1, -36), 0, 4.5)
		placeProp(city, Vector3.zero, "Bush", Vector3.new(48, 1, -44), 0, 4.5)
		placeProp(city, Vector3.zero, "Bush", Vector3.new(-48, 1, 44), 0, 4.5)
		placeProp(city, Vector3.zero, "Bush", Vector3.new(40, 1, 36), 0, 4.5)

		fillWater(Vector3.new(92, 0.2, 0), Vector3.new(18, 3, 74))
	end

	-- องค์ประกอบที่เกมต้องมีเสมอ (ร้าน/NPC/พอร์ทัล ฯลฯ): ใช้ตำแหน่ง Marker_xxx จาก template ถ้ามี
	-- ไม่มีก็ใช้ตำแหน่งเริ่มต้นเดิมทั้งหมด — วิธีตั้งชื่อ marker ดู docs/ASSETS.md หัวข้อ 3.6
	local recyclingPos = findMarker(template, "Marker_RecyclingHub") or Vector3.new(0, 0, -66)
	local upgradeShopPos = findMarker(template, "Marker_UpgradeShop") or Vector3.new(36, 0, 20)
	local cosmeticShopPos = findMarker(template, "Marker_CosmeticShop") or Vector3.new(-36, 0, 20)
	local leaderboardPos = findMarker(template, "Marker_Leaderboard") or Vector3.new(0, 0, 42)
	local eventBeaconPos = findMarker(template, "Marker_EventBeacon") or Vector3.new(0, 2.4, 0)
	local npcPos = findMarker(template, "Marker_Npc_MaliGuide") or Vector3.new(-12, 1, 18)
	local beachPortalPos = findMarker(template, "Marker_Portal_Beach") or Vector3.new(72, 2.3, 4)
	local forestPortalPos = findMarker(template, "Marker_Portal_Forest") or Vector3.new(-72, 2.3, 4)
	local factoryPortalPos = findMarker(template, "Marker_Portal_Factory") or Vector3.new(4, 2.3, 72)
	local riverPortalPos = findMarker(template, "Marker_Portal_River") or Vector3.new(34, 2.3, -72)
	local arrivalPos = findMarker(template, "Marker_Arrival") or Vector3.new(0, 2.5, 25)
	local spawnPos = findMarker(template, "Marker_Spawn") or Vector3.new(0, 2.5, 25)

	makeRecyclingStation(city, recyclingPos, false)
	makeUpgradeShop(city, upgradeShopPos)
	makeCosmeticShop(city, cosmeticShopPos)
	makeLeaderboardBoard(city, leaderboardPos, spawnPos)
	makeStoryNpc(city, "MaliGuide", npcPos)
	local eventBeacon = makePart(city, "EventBeacon", Vector3.new(7, 0.45, 7), CFrame.new(eventBeaconPos), COLORS.Accent, Enum.Material.Neon)
	eventBeacon.Shape = Enum.PartType.Cylinder
	eventBeacon.CFrame *= CFrame.Angles(0, 0, math.rad(90))
	eventBeacon:SetAttribute("WorldEventBeacon", true)
	local portals = Instance.new("Folder")
	portals.Name = "TravelPortals"
	portals.Parent = city
	makePortal(portals, "BeachPortal", beachPortalPos, "Beach", "Beach • 75 Eco", Color3.fromRGB(85, 190, 220))
	makePortal(portals, "ForestPortal", forestPortalPos, "Forest", "Forest • 150 Eco", Color3.fromRGB(65, 170, 92))
	makePortal(portals, "FactoryPortal", factoryPortalPos, "Factory", "Factory • 250 Eco", Color3.fromRGB(225, 133, 51))
	makePortal(portals, "RiverPortal", riverPortalPos, "River", "River • 400 Eco", Color3.fromRGB(43, 157, 190))
	makeArrival(city, arrivalPos)

	-- จุดเกิดขยะ: ถ้า template มี Marker_TrashSpawn (วางกี่จุดก็ได้) ใช้ตำแหน่งพวกนั้นแทนชุดสุ่มเดิมทั้งหมด
	local trashSpawnPositions
	if template then
		trashSpawnPositions = {}
		for _, descendant in ipairs(template:GetDescendants()) do
			if descendant:IsA("BasePart") and descendant.Name == "Marker_TrashSpawn" then
				table.insert(trashSpawnPositions, descendant.Position)
			end
		end
		if #trashSpawnPositions == 0 then
			trashSpawnPositions = nil
		end
	end
	makeTrashSpawns(city, Vector3.zero, true, trashSpawnPositions)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CitySpawn"
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(spawnPos)
	spawn.Color = COLORS.Accent
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.25
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Parent = city
end

local function configureLighting()
	Lighting.Ambient = Color3.fromRGB(110, 125, 120)
	Lighting.OutdoorAmbient = Color3.fromRGB(145, 155, 150)
	Lighting.ColorShift_Top = Color3.fromRGB(248, 244, 220)

	if not Lighting:FindFirstChild("GreenGuardianAtmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "GreenGuardianAtmosphere"
		atmosphere.Density = 0.24
		atmosphere.Offset = 0.1
		atmosphere.Color = Color3.fromRGB(205, 231, 219)
		atmosphere.Decay = Color3.fromRGB(103, 140, 132)
		atmosphere.Glare = 0.12
		atmosphere.Haze = 1.35
		atmosphere.Parent = Lighting
	end
end

function BootstrapService:Init()
	local existing = Workspace:FindFirstChild(WORLD_NAME)
	local zones = existing and existing:FindFirstChild("Zones")
	-- เช็คแค่ attribute เวอร์ชันไม่พอ ถ้าโลกเดิมถูกแก้ไข/ลบบางส่วนจากภายนอก (เช่น Studio, เครื่องมืออื่น)
	-- แต่ตัว Model กับ attribute ยังอยู่ ระบบจะเข้าใจผิดว่าโลกสมบูรณ์แล้วและข้ามการสร้างใหม่
	local intact = existing
		and existing:GetAttribute("GeneratedVersion") == WORLD_VERSION
		and zones
		and zones:FindFirstChild("City")
		and zones:FindFirstChild("Beach")
		and zones:FindFirstChild("Forest")
		and zones:FindFirstChild("Factory")
		and zones:FindFirstChild("River")
	if intact then
		return existing
	end
	if existing then
		existing:Destroy()
	end

	-- โปรเจกต์นี้สร้างโลกจากโค้ดทั้งหมด จึงล้าง terrain เดิมได้ปลอดภัย
	-- ถ้าไม่ล้าง น้ำจากเวอร์ชันก่อนจะทับซ้อนกับน้ำใหม่
	Workspace.Terrain:Clear()
	configureWaterLook()

	local world = Instance.new("Model")
	world.Name = WORLD_NAME
	world.Parent = Workspace

	buildCity(world)
	buildBeach(world.Zones)
	buildForest(world.Zones)
	buildFactory(world.Zones)
	buildRiver(world.Zones)
	makeCinematicAnchors(world)
	configureLighting()
	-- ตั้ง attribute หลังสร้างครบทุกโซนแล้วเท่านั้น เพื่อไม่ให้โลกที่สร้างไม่เสร็จถูกนับว่า "สมบูรณ์"
	world:SetAttribute("GeneratedVersion", WORLD_VERSION)
	print("[Bootstrap] Generated five zones, terrain water, story NPCs, portals, cinematic anchors, and trash spawns")
	return world
end

return BootstrapService
