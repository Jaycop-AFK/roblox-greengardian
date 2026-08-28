local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local CosmeticController = {}
local refs = {}
local session
local pending = false

local CATEGORY_LABEL = { Hat = "🎩  หมวก", Trail = "✨  รอยทาง", Aura = "🌟  ออร่า", Pet = "🐾  สัตว์เลี้ยง" }
local CATEGORY_ORDER = { "Pet", "Hat", "Trail", "Aura" }

local errorText = {
	NotEnoughCoins = "Coins ยังไม่พอ เก็บขยะเพิ่มอีกนิดนะ",
	AlreadyOwned = "คุณมีชิ้นนี้อยู่แล้ว",
	Locked = "ยังไม่ปลดล็อกชิ้นนี้",
	NotOwned = "ต้องซื้อก่อนถึงจะสวมได้",
	InvalidSession = "เดินกลับเข้าใกล้ร้านแล้วเปิดใหม่อีกครั้ง",
	InvalidItem = "ไม่พบไอเทมนี้",
	InvalidAction = "คำสั่งไม่ถูกต้อง",
	Busy = "กำลังดำเนินการ กรุณารอสักครู่",
}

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
	return create("UIStroke", { Color = color or Theme.Colors.MintDark, Transparency = transparency or 0.4, Thickness = thickness or 2 }, object)
end

local render

local function sendAction(action, itemId)
	if pending or not session then return end
	pending = true
	refs.Feedback.Text = "กำลังดำเนินการ..."
	local ok, result = pcall(function()
		return ReplicatedStorage.Remotes[Config.Remotes.CosmeticAction]:InvokeServer(session.Token, action, itemId)
	end)
	pending = false

	if not ok or type(result) ~= "table" then
		refs.Feedback.Text = "เชื่อมต่อร้านไม่สำเร็จ ลองใหม่อีกครั้ง"
		return
	end
	if not result.Success then
		refs.Feedback.Text = errorText[result.Error] or "ทำรายการไม่สำเร็จ"
		return
	end

	refs.Feedback.Text = action == "Buy" and "ซื้อสำเร็จ! ✨" or (action == "Equip" and "สวมใส่แล้ว ✓" or "ถอดออกแล้ว")
	session.Coins = result.Coins
	session.Catalog = result.Catalog
	render()
end

local function makeRow(item, layoutOrder)
	local row = create("Frame", {
		Size = UDim2.new(1, -8, 0, 74), BackgroundColor3 = Theme.Colors.Paper,
		BorderSizePixel = 0, LayoutOrder = layoutOrder,
	}, refs.List)
	round(row, Theme.Radius.Medium)
	stroke(row, item.Equipped and Theme.Colors.MintDark or Theme.Colors.MintSoft, item.Equipped and 0.2 or 0.7, item.Equipped and 2.5 or 1.5)

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -150, 0, 22), BackgroundTransparency = 1,
		Text = item.DisplayName .. (item.Equipped and "   ✓ สวมอยู่" or ""),
		TextColor3 = item.Locked and Theme.Colors.MutedInk or Theme.Colors.Ink, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Strong,
	}, row)

	create("TextLabel", {
		Position = UDim2.fromOffset(14, 33), Size = UDim2.new(1, -150, 0, 32), BackgroundTransparency = 1,
		Text = item.Locked and (item.LockReason or "ยังไม่ปลดล็อก") or item.Description,
		TextColor3 = Theme.Colors.MutedInk, TextSize = 12, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Font = Theme.Typography.Body,
	}, row)

	local label, color, action, enabled
	if item.Locked and not item.Owned then
		label, color, action, enabled = "🔒 ล็อก", Theme.Colors.MintSoft, nil, false
	elseif not item.Owned then
		label, color, action, enabled = string.format("● %d", item.Price), Theme.Colors.Gold, "Buy", true
	elseif item.Equipped then
		label, color, action, enabled = "ถอดออก", Theme.Colors.MintSoft, "Unequip", true
	else
		label, color, action, enabled = "สวมใส่", Theme.Colors.Mint, "Equip", true
	end

	local button = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(116, 40),
		BackgroundColor3 = color, BorderSizePixel = 0, Text = label,
		TextColor3 = Theme.Colors.Ink, TextSize = 13, Font = Theme.Typography.Strong,
		Active = enabled, AutoButtonColor = enabled,
	}, row)
	round(button, Theme.Radius.Pill)
	if enabled and action then
		button.Activated:Connect(function() sendAction(action, item.Id) end)
	end
end

render = function()
	if not session then return end
	refs.Coins.Text = string.format("●  %d Coins", session.Coins or 0)
	for _, child in ipairs(refs.List:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end

	local order = 0
	for _, category in ipairs(CATEGORY_ORDER) do
		local header
		for _, item in ipairs(session.Catalog or {}) do
			if item.Category == category then
				if not header then
					order += 1
					header = create("TextLabel", {
						Size = UDim2.new(1, -8, 0, 26), BackgroundTransparency = 1, LayoutOrder = order,
						Text = CATEGORY_LABEL[category] or category, TextColor3 = Theme.Colors.MintDark,
						TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
					}, refs.List)
				end
				order += 1
				makeRow(item, order)
			end
		end
	end
end

local function openShop(payload)
	if type(payload) ~= "table" or type(payload.Token) ~= "string" then return end
	session = payload
	refs.Feedback.Text = "ซื้อครั้งเดียวถาวร • สวม/ถอดได้ไม่จำกัด"
	refs.Panel.Visible = true
	refs.Panel.Size = UDim2.fromOffset(500, 0)
	TweenService:Create(refs.Panel, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(500, 430) }):Play()
	render()
end

function CosmeticController:Init()
	local gui = create("ScreenGui", {
		Name = "GreenGuardianCosmeticUI", ResetOnSpawn = false, IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 42,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))

	refs.Panel = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(500, 430),
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0, Visible = false, ClipsDescendants = true,
	}, gui)
	round(refs.Panel, Theme.Radius.Large)
	stroke(refs.Panel, Theme.Colors.MintDark, 0.2, 3)

	create("TextLabel", {
		Position = UDim2.fromOffset(20, 15), Size = UDim2.new(1, -150, 0, 32), BackgroundTransparency = 1,
		Text = "👒  ร้านแต่งตัว Guardian", TextColor3 = Theme.Colors.Ink, TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
	}, refs.Panel)
	refs.Coins = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 17), Size = UDim2.fromOffset(120, 28),
		BackgroundTransparency = 1, Text = "● 0 Coins", TextColor3 = Theme.Colors.MintDark,
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Typography.Strong,
	}, refs.Panel)
	local close = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 13), Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = Theme.Colors.MintSoft, BorderSizePixel = 0, Text = "×",
		TextColor3 = Theme.Colors.Ink, TextSize = 18, Font = Theme.Typography.Strong,
	}, refs.Panel)
	round(close, Theme.Radius.Pill)

	refs.List = create("ScrollingFrame", {
		Position = UDim2.fromOffset(18, 56), Size = UDim2.new(1, -36, 1, -116),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Colors.MintDark, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, refs.Panel)
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, refs.List)

	refs.Feedback = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -40, 0, 40),
		BackgroundTransparency = 1, Text = "", TextColor3 = Theme.Colors.MutedInk, TextSize = 12,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Font = Theme.Typography.Body,
	}, refs.Panel)

	close.Activated:Connect(function()
		refs.Panel.Visible = false
		session = nil
	end)
	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Config.Remotes.CosmeticOpen).OnClientEvent:Connect(openShop)
	print("[Cosmetic] Cosmetic shop UI ready")
end

return CosmeticController
