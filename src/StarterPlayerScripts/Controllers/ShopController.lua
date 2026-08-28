local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local ShopController = {}
local refs = {}
local session
local purchasing = false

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

local errorText = {
	NotEnoughCoins = "Coins ยังไม่พอ เก็บขยะเพิ่มอีกนิดนะ",
	MaxLevel = "อัปเกรดนี้เต็มระดับแล้ว",
	InvalidSession = "เดินกลับเข้าใกล้ร้านแล้วเปิดใหม่อีกครั้ง",
	Busy = "กำลังดำเนินการ กรุณารอสักครู่",
}

local render

local function purchase(itemId)
	if purchasing or not session then return end
	purchasing = true
	refs.Feedback.Text = "กำลังอัปเกรด..."
	local ok, result = pcall(function()
		return ReplicatedStorage.Remotes[Config.Remotes.ShopPurchase]:InvokeServer(session.Token, itemId)
	end)
	purchasing = false
	if not ok or type(result) ~= "table" then
		refs.Feedback.Text = "เชื่อมต่อร้านไม่สำเร็จ ลองใหม่อีกครั้ง"
		return
	end
	if not result.Success then
		refs.Feedback.Text = errorText[result.Error] or "ซื้อไม่สำเร็จ"
		return
	end
	refs.Feedback.Text = "อัปเกรดสำเร็จ! ✨"
	session.Coins = result.Coins
	session.Catalog = result.Catalog
	render()
end

render = function()
	if not session then return end
	refs.Coins.Text = string.format("●  %d Coins", session.Coins or 0)
	for _, child in ipairs(refs.List:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	for _, item in ipairs(session.Catalog or {}) do
		local atMax = item.Level >= item.MaxLevel
		local row = create("Frame", {
			Size = UDim2.new(1, 0, 0, 82), BackgroundColor3 = Theme.Colors.Paper,
			BorderSizePixel = 0,
		}, refs.List)
		round(row, Theme.Radius.Medium)
		stroke(row, Theme.Colors.MintDark, 0.72, 1.5)
		create("TextLabel", {
			Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -150, 0, 25), BackgroundTransparency = 1,
			Text = item.DisplayName, TextColor3 = Theme.Colors.Ink, TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Strong,
		}, row)
		create("TextLabel", {
			Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -150, 0, 30), BackgroundTransparency = 1,
			Text = string.format("%s  •  Lv.%d/%d", item.Description, item.Level, item.MaxLevel),
			TextColor3 = Theme.Colors.MutedInk, TextSize = 12, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
		}, row)
		local button = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(124, 42),
			BackgroundColor3 = atMax and Theme.Colors.MintSoft or Theme.Colors.Gold, BorderSizePixel = 0,
			Text = atMax and "เต็มระดับ ✓" or string.format("● %d", item.Price),
			TextColor3 = Theme.Colors.Ink, TextSize = 13, Font = Theme.Typography.Strong,
			Active = not atMax, AutoButtonColor = not atMax,
		}, row)
		round(button, Theme.Radius.Pill)
		if not atMax then button.Activated:Connect(function() purchase(item.Id) end) end
	end
end

local function openShop(payload)
	if type(payload) ~= "table" or type(payload.Token) ~= "string" then return end
	session = payload
	refs.Feedback.Text = "อัปเกรดถาวรและบันทึกกับ PlayerData"
	refs.Panel.Visible = true
	refs.Panel.Size = UDim2.fromOffset(470, 0)
	TweenService:Create(refs.Panel, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(470, 330) }):Play()
	render()
end

function ShopController:Init()
	local gui = create("ScreenGui", {
		Name = "GreenGuardianShopUI", ResetOnSpawn = false, IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 40,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	refs.Panel = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(470, 330),
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0, Visible = false, ClipsDescendants = true,
	}, gui)
	round(refs.Panel, Theme.Radius.Large)
	stroke(refs.Panel, Theme.Colors.MintDark, 0.2, 3)
	create("TextLabel", {
		Position = UDim2.fromOffset(20, 15), Size = UDim2.new(1, -150, 0, 32), BackgroundTransparency = 1,
		Text = "🛠  ร้านอัปเกรด Eco", TextColor3 = Theme.Colors.Ink, TextSize = 20,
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
	refs.List = create("Frame", {
		Position = UDim2.fromOffset(18, 61), Size = UDim2.new(1, -36, 0, 177), BackgroundTransparency = 1,
	}, refs.Panel)
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, refs.List)
	refs.Feedback = create("TextLabel", {
		Position = UDim2.fromOffset(20, 252), Size = UDim2.new(1, -40, 0, 28), BackgroundTransparency = 1,
		Text = "", TextColor3 = Theme.Colors.MutedInk, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center, Font = Theme.Typography.Body,
	}, refs.Panel)
	create("TextLabel", {
		Position = UDim2.fromOffset(20, 286), Size = UDim2.new(1, -40, 0, 25), BackgroundTransparency = 1,
		Text = "เดินออกจากร้านเพื่อกลับไปผจญภัย 🌱", TextColor3 = Theme.Colors.MintDark,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Font = Theme.Typography.Strong,
	}, refs.Panel)
	close.Activated:Connect(function() refs.Panel.Visible = false session = nil end)
	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Config.Remotes.ShopOpen).OnClientEvent:Connect(openShop)
	print("[Shop] Cartoon minimal shop UI ready")
end

return ShopController
