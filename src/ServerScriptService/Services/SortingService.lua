local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local SortingService = {}
local equippedColor = {}

local BIN_ORDER = { "Green", "Blue", "Red" }
local DEFAULT_COLOR = "Green"
local TOOL_NAME = "ถังคัดแยก"
local TRIM = Color3.fromRGB(56, 60, 56)

-- ถังคัดแยกจิ๋วถือในมือ: ตัวถัง (สีตามหมวด) + ขอบปากถัง เชื่อมกันด้วย WeldConstraint
local function buildBinTool(colorId)
	local bin = Config.Trash.Bins[colorId]
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.RequiresHandle = true
	tool.CanBeDropped = false

	-- Handle เป็นทรงกระบอก แกนยาวอยู่ตามแกน X ของตัว part เองเสมอ (ไม่ขึ้นกับ CFrame ที่ตั้งตอนสร้าง)
	-- ตอน equip แล้ว Roblox จะวางทับ CFrame นี้ด้วย Tool.Grip เสมอ ตั้ง CFrame ตรงนี้ไว้แค่ให้ Rim อ้างอิงตำแหน่งสัมพัทธ์ได้ถูก
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.1, 1.15, 1.15)
	handle.Color = bin.Color
	handle.Material = Enum.Material.SmoothPlastic
	handle.Shape = Enum.PartType.Cylinder
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local rim = Instance.new("Part")
	rim.Name = "Rim"
	rim.Size = Vector3.new(0.12, 1.3, 1.3)
	rim.Color = TRIM
	rim.Material = Enum.Material.Metal
	rim.Shape = Enum.PartType.Cylinder
	rim.CanCollide = false
	rim.Massless = true
	rim.CFrame = handle.CFrame * CFrame.new(0.5, 0, 0)
	rim.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = rim
	weld.Parent = handle

	-- แกนยาวของ Handle (local X) ต้องหมุนให้ชี้ขึ้นตามกำ (grip identity จะให้ local X ชี้ออกด้านข้างแทน
	-- ซึ่งคือสาเหตุที่ถังเคยถือเอียงข้าง) แล้วยกขึ้นครึ่งความสูงถังไม่ให้จมมือ
	tool.Grip = CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90))

	tool:SetAttribute("BinColor", colorId)
	return tool
end

local function applyColor(tool, colorId)
	local bin = Config.Trash.Bins[colorId]
	if not bin then
		return
	end
	tool:SetAttribute("BinColor", colorId)
	local handle = tool:FindFirstChild("Handle")
	if handle then
		handle.Color = bin.Color
	end
end

local function findTool(player)
	local character = player.Character
	local onCharacter = character and character:FindFirstChild(TOOL_NAME)
	if onCharacter then
		return onCharacter
	end
	local backpack = player:FindFirstChild("Backpack")
	return backpack and backpack:FindFirstChild(TOOL_NAME)
end

-- สร้างถังใหม่ทุกครั้งที่ตัวละครเกิด (ถูกกว่าและชัวร์กว่าพยายามรักษาถังเดิมข้ามการตาย)
local function giveTool(player)
	local character = player.Character
	if not character or not character.Parent then
		return
	end
	local backpack = player:FindFirstChild("Backpack")
	if not backpack then
		return
	end

	local old = findTool(player)
	if old then
		old:Destroy()
	end

	local tool = buildBinTool(equippedColor[player] or DEFAULT_COLOR)
	tool.Parent = backpack

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:EquipTool(tool)
	end
end

local function connectPlayer(player)
	if equippedColor[player] == nil then
		equippedColor[player] = DEFAULT_COLOR
	end
	player.CharacterAppearanceLoaded:Connect(function()
		task.wait(0.2)
		giveTool(player)
	end)
	if player.Character then
		giveTool(player)
	end
end

function SortingService:GetEquippedColor(player)
	return equippedColor[player] or DEFAULT_COLOR
end

function SortingService:SwitchBin(player, colorId)
	if not table.find(BIN_ORDER, colorId) then
		return
	end
	equippedColor[player] = colorId
	local tool = findTool(player)
	if tool then
		applyColor(tool, colorId)
	end
end

function SortingService:Init(dependencies)
	local RemoteService = dependencies.RemoteService

	Players.PlayerAdded:Connect(connectPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		connectPlayer(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		equippedColor[player] = nil
	end)

	RemoteService:Get(Config.Remotes.SwitchBin).OnServerEvent:Connect(function(player, colorId)
		if type(colorId) == "string" then
			SortingService:SwitchBin(player, colorId)
		end
	end)
end

return SortingService
