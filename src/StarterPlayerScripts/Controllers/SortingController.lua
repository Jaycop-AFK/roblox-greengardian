local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local SortingController = {}
local switchBinRemote
local buttons = {}
local selected = "Green"

-- ปุ่ม 1/2/3 ผูกกับสีถังตรงๆ ไม่ผ่าน Config เพราะปุ่มลัดอื่นในเกม (E/B/J/H) ก็ hardcode แบบเดียวกัน
local BIN_ORDER = { "Green", "Blue", "Red" }
local KEY_TO_COLOR = {
	[Enum.KeyCode.One] = "Green",
	[Enum.KeyCode.Two] = "Blue",
	[Enum.KeyCode.Three] = "Red",
}
local KEY_LABEL = { Green = "1", Blue = "2", Red = "3" }

local function create(className, properties, parent)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do object[key] = value end
	object.Parent = parent
	return object
end

local function refreshButtons()
	for colorId, entry in pairs(buttons) do
		local active = colorId == selected
		entry.Button.BackgroundTransparency = active and 0.05 or 0.45
		entry.Stroke.Transparency = active and 0 or 0.75
		entry.Stroke.Thickness = active and 3 or 1.5
	end
end

-- แถบเลือกถังล่างกลางจอ ทำเองแทน hotbar เริ่มต้นของ Roblox (ปิดไปแล้วกันชนกับปุ่ม 1/2/3)
-- กดคีย์บอร์ดหรือแตะปุ่มก็ได้ผลเหมือนกัน จึงรองรับมือถือไปในตัว
local function buildHotbar()
	local player = Players.LocalPlayer
	local screenGui = create("ScreenGui", {
		Name = "GreenGuardianSortingUI", ResetOnSpawn = false, IgnoreGuiInset = false,
		DisplayOrder = 40,
	}, player:WaitForChild("PlayerGui"))

	local bar = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(198, 60), BackgroundTransparency = 1,
	}, screenGui)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, bar)

	for index, colorId in ipairs(BIN_ORDER) do
		local bin = Config.Trash.Bins[colorId]
		local button = create("TextButton", {
			LayoutOrder = index, Size = UDim2.fromOffset(54, 54),
			BackgroundColor3 = bin.Color, BackgroundTransparency = 0.45,
			AutoButtonColor = false, Text = "", ZIndex = 41,
		}, bar)
		create("UICorner", { CornerRadius = UDim.new(0, Theme.Radius.Medium) }, button)
		local stroke = create("UIStroke", {
			Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5, Transparency = 0.75,
		}, button)

		create("TextLabel", {
			Position = UDim2.fromOffset(5, 2), Size = UDim2.fromOffset(18, 16),
			BackgroundTransparency = 1, Text = KEY_LABEL[colorId],
			TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 12,
			Font = Theme.Typography.Strong, TextXAlignment = Enum.TextXAlignment.Left,
			TextStrokeTransparency = 0.5, ZIndex = 42,
		}, button)
		create("TextLabel", {
			Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1, Text = (bin.DisplayName:gsub("^ถัง", "")),
			TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 12,
			Font = Theme.Typography.Strong, TextWrapped = true,
			TextStrokeTransparency = 0.5, ZIndex = 42,
		}, button)

		buttons[colorId] = { Button = button, Stroke = stroke }
		button.Activated:Connect(function()
			SortingController:SelectBin(colorId)
		end)
	end

	refreshButtons()
end

function SortingController:SelectBin(colorId)
	if not Config.Trash.Bins[colorId] or selected == colorId then
		return
	end
	selected = colorId
	refreshButtons()
	switchBinRemote:FireServer(colorId)
end

function SortingController:Init()
	-- ปิด Backpack เริ่มต้นของ Roblox ไม่งั้นปุ่ม 1/2/3 จะไปสลับ equip/unequip ถังซ้อนกับปุ่มเปลี่ยนสีของเราเอง
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	if not ok then
		warn("[Sorting] Could not disable default Backpack GUI")
	end

	switchBinRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SwitchBin")
	buildHotbar()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local colorId = KEY_TO_COLOR[input.KeyCode]
		if colorId then
			SortingController:SelectBin(colorId)
		end
	end)

	print("[Sorting] Bin switching ready (1=เขียว 2=น้ำเงิน 3=แดง)")
end

return SortingController
