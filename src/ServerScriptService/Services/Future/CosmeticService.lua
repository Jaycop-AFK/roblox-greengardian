local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local CosmeticService = {}
local PlayerDataService
local terminal
local openRemote
local sessions = {}
local busy = {}

local COSMETIC_PREFIX = "GGCosmetic_"
-- ไม่รวม "Pet" เพราะสัตว์เลี้ยงไม่ได้ติดอยู่บนตัวละคร PetService เป็นคนดูแลการเกิด/ตามตัว/เก็บขยะแยกต่างหาก
local CATEGORIES = { "Hat", "Trail", "Aura" }

local function findItem(itemId)
	for _, item in ipairs(Config.Cosmetics.Catalog) do
		if item.Id == itemId then return item end
	end
	return nil
end

local function isNear(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and terminal and (root.Position - terminal.Position).Magnitude <= Config.Cosmetics.InteractDistance + 3
end

local function isUnlocked(profile, item)
	if not item.RequiresAchievement then return true end
	return profile.Achievements[item.RequiresAchievement] == true
end

local function achievementName(achievementId)
	for _, definition in ipairs(Config.Progression.Achievements) do
		if definition.Id == achievementId then return definition.Text end
	end
	return achievementId
end

local function catalogPayload(profile)
	local catalog = {}
	for _, item in ipairs(Config.Cosmetics.Catalog) do
		table.insert(catalog, {
			Id = item.Id,
			Category = item.Category,
			DisplayName = item.DisplayName,
			Description = item.Description,
			Price = item.Price,
			Owned = profile.Cosmetics.Owned[item.Id] == true,
			Equipped = profile.Cosmetics.Equipped[item.Category] == item.Id,
			Locked = not isUnlocked(profile, item),
			LockReason = item.RequiresAchievement and ("ปลดล็อกด้วย: " .. achievementName(item.RequiresAchievement)) or nil,
		})
	end
	return catalog
end

-- === การแสดงผลบนตัวละคร (server สร้างเพื่อให้ผู้เล่นทุกคนเห็น) ===

local function clearCosmetics(character)
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant.Name:sub(1, #COSMETIC_PREFIX) == COSMETIC_PREFIX then
			descendant:Destroy()
		end
	end
end

local function applyHat(character, item)
	local head = character:FindFirstChild("Head")
	if not head then return end

	local hat = Instance.new("Part")
	hat.Name = COSMETIC_PREFIX .. "Hat"
	hat.Color = item.Color
	hat.Material = Enum.Material.SmoothPlastic
	hat.CanCollide = false
	hat.CanQuery = false
	hat.Massless = true

	if item.Id == "LeafCrown" then
		hat.Size = Vector3.new(1.9, 0.45, 1.9)
		hat.Shape = Enum.PartType.Cylinder
		hat.CFrame = head.CFrame * CFrame.new(0, 0.78, 0) * CFrame.Angles(0, 0, math.rad(90))
	elseif item.Id == "RecycleHelmet" then
		hat.Size = Vector3.new(1.75, 1.75, 1.75)
		hat.Shape = Enum.PartType.Ball
		hat.CFrame = head.CFrame * CFrame.new(0, 0.42, 0)
	else
		hat.Size = Vector3.new(2.4, 0.35, 2.4)
		hat.Shape = Enum.PartType.Cylinder
		hat.CFrame = head.CFrame * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90))
	end
	hat.Parent = character

	local weld = Instance.new("WeldConstraint")
	weld.Name = COSMETIC_PREFIX .. "HatWeld"
	weld.Part0 = hat
	weld.Part1 = head
	weld.Parent = hat
end

local function applyTrail(character, item)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local top = Instance.new("Attachment")
	top.Name = COSMETIC_PREFIX .. "TrailTop"
	top.Position = Vector3.new(0, 1, 0)
	top.Parent = root

	local bottom = Instance.new("Attachment")
	bottom.Name = COSMETIC_PREFIX .. "TrailBottom"
	bottom.Position = Vector3.new(0, -1, 0)
	bottom.Parent = root

	local trail = Instance.new("Trail")
	trail.Name = COSMETIC_PREFIX .. "Trail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.65
	trail.MinLength = 0.1
	trail.Transparency = NumberSequence.new(0.25)
	trail.LightEmission = 0.4
	if item.Id == "RainbowTrail" then
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(247, 125, 104)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 190, 72)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(105, 226, 161)),
		})
	else
		trail.Color = ColorSequence.new(item.Color)
	end
	trail.Parent = root
end

local function applyAura(character, item)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = COSMETIC_PREFIX .. "Aura"
	emitter.Color = ColorSequence.new(item.Color)
	emitter.Lifetime = NumberRange.new(1, 1.7)
	emitter.Rate = item.Id == "FireflyAura" and 12 or 20
	emitter.Speed = NumberRange.new(0.8, 2.2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(item.Id == "BubbleAura" and 0.7 or 0.45)
	emitter.Transparency = NumberSequence.new(0.35)
	emitter.LightEmission = item.Id == "FireflyAura" and 1 or 0.35
	emitter.Parent = root
end

local function applyCosmetics(player)
	local character = player.Character
	local profile = PlayerDataService:GetProfile(player)
	if not character or not profile then return end

	clearCosmetics(character)
	for _, category in ipairs(CATEGORIES) do
		local itemId = profile.Cosmetics.Equipped[category]
		local item = itemId and findItem(itemId)
		-- ป้องกันของที่ยังไม่ได้ซื้อหรือถูกถอดออกจาก catalog ไปแล้ว
		if item and profile.Cosmetics.Owned[item.Id] then
			if category == "Hat" then
				applyHat(character, item)
			elseif category == "Trail" then
				applyTrail(character, item)
			elseif category == "Aura" then
				applyAura(character, item)
			end
		end
	end
end

-- === ร้านและธุรกรรม ===

local function openShop(player)
	if not isNear(player) then return end
	local profile = PlayerDataService:GetProfile(player)
	if not profile then return end
	local token = HttpService:GenerateGUID(false)
	sessions[player] = { Token = token, ExpiresAt = os.clock() + 120 }
	openRemote:FireClient(player, {
		Token = token,
		Coins = profile.Coins,
		Catalog = catalogPayload(profile),
	})
end

local function handleAction(player, token, action, itemId)
	if busy[player] then return { Success = false, Error = "Busy" } end
	local session = sessions[player]
	if type(token) ~= "string" or type(action) ~= "string" or type(itemId) ~= "string"
		or not session or session.Token ~= token or session.ExpiresAt < os.clock() or not isNear(player) then
		return { Success = false, Error = "InvalidSession" }
	end

	local item = findItem(itemId)
	local profile = PlayerDataService:GetProfile(player)
	if not item or not profile then return { Success = false, Error = "InvalidItem" } end

	busy[player] = true
	local result

	if action == "Buy" then
		if profile.Cosmetics.Owned[itemId] then
			result = { Success = false, Error = "AlreadyOwned" }
		elseif not isUnlocked(profile, item) then
			result = { Success = false, Error = "Locked" }
		elseif profile.Coins < item.Price then
			result = { Success = false, Error = "NotEnoughCoins" }
		else
			PlayerDataService:Update(player, function(current)
				current.Coins -= item.Price
				current.Cosmetics.Owned[itemId] = true
				current.Cosmetics.Equipped[item.Category] = itemId
			end)
			applyCosmetics(player)
			PlayerDataService:Notify(player, string.format("ได้รับ %s แล้ว! สวมใส่ให้อัตโนมัติ ✨", item.DisplayName), "Success")
			PlayerDataService:Feedback(player, { Kind = "Purchase", Text = item.DisplayName })
			print(string.format("[Cosmetic] %s bought %s for %d", player.Name, itemId, item.Price))
			result = { Success = true }
		end
	elseif action == "Equip" then
		if not profile.Cosmetics.Owned[itemId] then
			result = { Success = false, Error = "NotOwned" }
		else
			PlayerDataService:Update(player, function(current)
				current.Cosmetics.Equipped[item.Category] = itemId
			end)
			applyCosmetics(player)
			result = { Success = true }
		end
	elseif action == "Unequip" then
		PlayerDataService:Update(player, function(current)
			current.Cosmetics.Equipped[item.Category] = nil
		end)
		applyCosmetics(player)
		result = { Success = true }
	else
		result = { Success = false, Error = "InvalidAction" }
	end

	busy[player] = nil
	if result.Success then
		result.Coins = profile.Coins
		result.Catalog = catalogPayload(profile)
	end
	return result
end

local function connectPlayer(player)
	player.CharacterAppearanceLoaded:Connect(function()
		task.wait(0.2)
		applyCosmetics(player)
	end)
	-- profile อาจโหลดเสร็จหลังตัวละครเกิดแล้ว ถ้าไม่รอ เครื่องแต่งตัวจะไม่ขึ้นจนกว่าจะตายครั้งแรก
	task.spawn(function()
		for _ = 1, 200 do
			if not player.Parent then return end
			if PlayerDataService:GetProfile(player) and player.Character then
				applyCosmetics(player)
				return
			end
			task.wait(0.1)
		end
	end)
end

function CosmeticService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	local RemoteService = dependencies.RemoteService
	openRemote = RemoteService:Get(Config.Remotes.CosmeticOpen)
	RemoteService:Get(Config.Remotes.CosmeticAction).OnServerInvoke = handleAction

	terminal = Workspace:WaitForChild("GreenGuardianWorld"):WaitForChild("Zones"):WaitForChild("City")
		:WaitForChild("CosmeticShop"):WaitForChild("Terminal")

	local prompt = terminal:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
	prompt.ActionText = "เปิดร้านแต่งตัว"
	prompt.ObjectText = "ร้านแต่งตัว Guardian"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Cosmetics.InteractDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = terminal
	prompt.Triggered:Connect(openShop)

	Players.PlayerAdded:Connect(connectPlayer)
	for _, player in ipairs(Players:GetPlayers()) do connectPlayer(player) end
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		busy[player] = nil
	end)

	print("[Cosmetic] Phase 9 cosmetic shop ready")
end

return CosmeticService
