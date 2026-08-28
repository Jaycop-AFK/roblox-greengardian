local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local HUDController = {}
local player = Players.LocalPlayer
local screenGui
local refs = {}
local latestState
local zoneNames = {}
for _, zone in ipairs(Config.Zones) do zoneNames[zone.Id] = zone.DisplayName end

local function create(className, properties, parent)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do object[key] = value end
	object.Parent = parent
	return object
end

local function round(object, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or Theme.Radius.Medium) }, object)
end

local function stroke(object, color, transparency, thickness)
	return create("UIStroke", {
		Color = color or Theme.Colors.MintDark,
		Transparency = transparency or 0.62,
		Thickness = thickness or 1.5,
	}, object)
end

local function addShadow(parent, position, size, radius)
	local shadow = create("Frame", {
		Position = position + UDim2.fromOffset(0, 4), Size = size,
		BackgroundColor3 = Theme.Colors.Shadow, BackgroundTransparency = 0.72,
		BorderSizePixel = 0, ZIndex = 0,
	}, parent)
	round(shadow, radius)
	return shadow
end

local function makeStat(parent, icon, accent, label)
	local frame = create("Frame", { Size = UDim2.fromOffset(112, 40), BackgroundTransparency = 1 }, parent)
	local bubble = create("Frame", {
		Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = accent, BorderSizePixel = 0,
	}, frame)
	round(bubble, Theme.Radius.Pill)
	create("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = icon,
		TextColor3 = Theme.Colors.Ink, TextSize = 17, Font = Theme.Typography.Strong,
	}, bubble)
	return create("TextLabel", {
		Position = UDim2.fromOffset(41, 0), Size = UDim2.new(1, -43, 1, 0),
		BackgroundTransparency = 1, Text = label, TextColor3 = Theme.Colors.Ink,
		TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Strong,
	}, frame)
end

local displayNames = {}
for _, trashType in ipairs(Config.Trash.Types) do
	displayNames[trashType.Id] = trashType.DisplayName
end

local function buildInventory(parent)
	local panel = create("Frame", {
		Name = "InventoryPanel", AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(286, 330),
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0, Visible = false, ZIndex = 5,
	}, parent)
	round(panel, Theme.Radius.Large)
	stroke(panel, Theme.Colors.MintDark, 0.4, 2)
	create("TextLabel", {
		Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -36, 0, 30), BackgroundTransparency = 1,
		Text = "🎒  กระเป๋ารักษ์โลก", TextColor3 = Theme.Colors.Ink, TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display, ZIndex = 6,
	}, panel)
	refs.InventorySummary = create("TextLabel", {
		Position = UDim2.fromOffset(18, 44), Size = UDim2.new(1, -36, 0, 22), BackgroundTransparency = 1,
		Text = "0 / 20 ชิ้น", TextColor3 = Theme.Colors.MutedInk, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body, ZIndex = 6,
	}, panel)
	refs.InventoryList = create("Frame", {
		Position = UDim2.fromOffset(14, 78), Size = UDim2.new(1, -28, 1, -92),
		BackgroundTransparency = 1, ZIndex = 6,
	}, panel)
	create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, refs.InventoryList)
	refs.InventoryPanel = panel
end

local function renderInventory(state)
	refs.InventorySummary.Text = string.format("%d / %d ชิ้น", state.InventoryCount or 0, state.InventoryCapacity or 0)
	for _, child in ipairs(refs.InventoryList:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	local hasItems = false
	for itemId, amount in pairs(state.Inventory or {}) do
		hasItems = true
		local row = create("Frame", {
			Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Theme.Colors.MintSoft,
			BorderSizePixel = 0, ZIndex = 6,
		}, refs.InventoryList)
		round(row, Theme.Radius.Small)
		create("TextLabel", {
			Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -66, 1, 0), BackgroundTransparency = 1,
			Text = displayNames[itemId] or itemId, TextColor3 = Theme.Colors.Ink, TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body, ZIndex = 7,
		}, row)
		create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(48, 44),
			BackgroundTransparency = 1, Text = "×" .. amount, TextColor3 = Theme.Colors.MintDark,
			TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Typography.Strong, ZIndex = 7,
		}, row)
	end
	if not hasItems then
		create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1,
			Text = "กระเป๋ายังว่าง 🌱\nเดินใกล้ขยะแล้วกด E เพื่อเก็บ",
			TextColor3 = Theme.Colors.MutedInk, TextSize = 13, TextWrapped = true,
			Font = Theme.Typography.Body, ZIndex = 7,
		}, refs.InventoryList)
	end
end

local function updateState(state)
	if not state then return end
	latestState = state
	print(string.format("[HUD] State received: Eco=%d Coins=%d Backpack=%d/%d", state.EcoPoints or 0, state.Coins or 0, state.InventoryCount or 0, state.InventoryCapacity or 0))
	refs.Eco.Text = tostring(state.EcoPoints or 0)
	refs.Coins.Text = tostring(state.Coins or 0)
	refs.Bag.Text = string.format("%d/%d", state.InventoryCount or 0, state.InventoryCapacity or 0)
	local zoneId = state.Zone or "City"
	refs.Zone.Text = "📍 " .. (zoneNames[zoneId] or zoneId)
	local mission = state.Mission or {}
	refs.MissionText.Text = mission.Text or "กำลังเตรียมภารกิจ..."
	refs.MissionProgress.Text = string.format("%d / %d", mission.Progress or 0, mission.Goal or 0)
	refs.MissionFill.Size = UDim2.fromScale(math.clamp((mission.Progress or 0) / math.max(mission.Goal or 1, 1), 0, 1), 1)
	renderInventory(state)
end

local function showNotice(message, tone)
	local colors = { Success = Theme.Colors.Mint, Warning = Theme.Colors.Gold, Info = Theme.Colors.Blue }
	refs.Notice.BackgroundColor3 = colors[tone] or colors.Info
	refs.NoticeText.Text = message
	refs.Notice.Position = UDim2.new(0.5, 0, 0, -70)
	refs.Notice.Visible = true
	TweenService:Create(refs.Notice, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 66) }):Play()
	task.delay(2.5, function()
		if refs.Notice and refs.Notice.Parent then
			local tween = TweenService:Create(refs.Notice, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -70) })
			tween:Play()
			tween.Completed:Wait()
			refs.Notice.Visible = false
		end
	end)
end

function HUDController:Init()
	screenGui = create("ScreenGui", {
		Name = "GreenGuardianHUD", ResetOnSpawn = false, IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 20,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	local safe = create("Frame", { Name = "SafeArea", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, screenGui)

	local statusSize = UDim2.fromOffset(374, 50)
	addShadow(safe, UDim2.new(0.5, -187, 0, 12), statusSize, Theme.Radius.Large)
	local status = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = statusSize,
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0,
	}, safe)
	round(status, Theme.Radius.Large)
	stroke(status, Theme.Colors.MintDark, 0.48, 2)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
	}, status)
	refs.Eco = makeStat(status, "♻", Theme.Colors.Mint, "0")
	refs.Coins = makeStat(status, "●", Theme.Colors.Gold, "0")
	refs.Bag = makeStat(status, "▣", Theme.Colors.Blue, "0/20")

	refs.Zone = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 15), Size = UDim2.fromOffset(150, 34),
		BackgroundColor3 = Theme.Colors.Cream, BackgroundTransparency = 0.05, BorderSizePixel = 0,
		Text = "📍 City", TextColor3 = Theme.Colors.Ink, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center, Font = Theme.Typography.Strong,
	}, safe)
	round(refs.Zone, Theme.Radius.Pill)
	stroke(refs.Zone, Theme.Colors.MintDark, 0.55)

	local missionSize = UDim2.fromOffset(292, 92)
	addShadow(safe, UDim2.new(0, 18, 1, -106), missionSize, Theme.Radius.Large)
	local mission = create("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -18), Size = missionSize,
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0,
	}, safe)
	round(mission, Theme.Radius.Large)
	stroke(mission, Theme.Colors.MintDark, 0.45, 2)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -28, 0, 18), BackgroundTransparency = 1,
		Text = "🌿  ภารกิจ", TextColor3 = Theme.Colors.MintDark, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
	}, mission)
	refs.MissionText = create("TextLabel", {
		Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -78, 0, 25), BackgroundTransparency = 1,
		Text = "เก็บขยะในเมือง", TextColor3 = Theme.Colors.Ink, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
	}, mission)
	refs.MissionProgress = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 29), Size = UDim2.fromOffset(58, 25),
		BackgroundTransparency = 1, Text = "0 / 10", TextColor3 = Theme.Colors.MutedInk, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Typography.Strong,
	}, mission)
	local bar = create("Frame", {
		Position = UDim2.fromOffset(14, 64), Size = UDim2.new(1, -28, 0, 10),
		BackgroundColor3 = Theme.Colors.MintSoft, BorderSizePixel = 0,
	}, mission)
	round(bar, Theme.Radius.Pill)
	refs.MissionFill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Colors.MintDark, BorderSizePixel = 0 }, bar)
	round(refs.MissionFill, Theme.Radius.Pill)

	local bagButton = create("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18), Size = UDim2.fromOffset(132, 42),
		BackgroundColor3 = Theme.Colors.Mint, BorderSizePixel = 0, Text = "🎒  กระเป๋า [B]",
		TextColor3 = Theme.Colors.Ink, TextSize = 13, Font = Theme.Typography.Strong, AutoButtonColor = true,
	}, safe)
	round(bagButton, Theme.Radius.Pill)
	stroke(bagButton, Theme.Colors.MintDark, 0.32, 2)
	buildInventory(safe)
	bagButton.Activated:Connect(function() refs.InventoryPanel.Visible = not refs.InventoryPanel.Visible end)

	refs.Notice = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -70), Size = UDim2.fromOffset(390, 44),
		BackgroundColor3 = Theme.Colors.Mint, BorderSizePixel = 0, Visible = false, ZIndex = 10,
	}, safe)
	round(refs.Notice, Theme.Radius.Pill)
	stroke(refs.Notice, Theme.Colors.Paper, 0.2, 2)
	refs.NoticeText = create("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", TextColor3 = Theme.Colors.Ink,
		TextSize = 14, TextWrapped = true, Font = Theme.Typography.Strong, ZIndex = 11,
	}, refs.Notice)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then refs.InventoryPanel.Visible = not refs.InventoryPanel.Visible end
	end)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild(Config.Remotes.StateChanged).OnClientEvent:Connect(updateState)
	remotes:WaitForChild(Config.Remotes.Notice).OnClientEvent:Connect(showNotice)
	local success, state = pcall(function() return remotes:WaitForChild(Config.Remotes.RequestSnapshot):InvokeServer() end)
	if success and state then updateState(state) end
	return screenGui
end

function HUDController:SetVisible(visible)
	if screenGui then screenGui.Enabled = visible end
end

function HUDController:GetState()
	return latestState
end

return HUDController
