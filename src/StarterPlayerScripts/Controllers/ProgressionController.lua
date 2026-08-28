local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local ProgressionController = {}
local screenGui
local panel
local listFrame
local toggleButton
local loginLabel
local challengeRefs = { Daily = {}, Weekly = {} }
local achievementRefs = {}
local layoutOrder = 0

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
		Transparency = transparency or 0.5,
		Thickness = thickness or 1.5,
	}, object)
end

local function nextOrder()
	layoutOrder += 1
	return layoutOrder
end

local function addHeader(text, subtitle)
	local holder = create("Frame", {
		Size = UDim2.new(1, -8, 0, subtitle and 42 or 26),
		BackgroundTransparency = 1, LayoutOrder = nextOrder(),
	}, listFrame)
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = text,
		TextColor3 = Theme.Colors.Ink, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Strong,
	}, holder)
	if subtitle then
		create("TextLabel", {
			Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1, Text = subtitle, TextColor3 = Theme.Colors.MutedInk, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
		}, holder)
	end
end

local function makeChallengeRow(bucket, definition)
	local row = create("Frame", {
		Size = UDim2.new(1, -8, 0, 46), BackgroundColor3 = Theme.Colors.MintSoft,
		BorderSizePixel = 0, LayoutOrder = nextOrder(),
	}, listFrame)
	round(row, Theme.Radius.Small)

	create("TextLabel", {
		Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -102, 0, 18),
		BackgroundTransparency = 1, Text = definition.Text,
		TextColor3 = Theme.Colors.Ink, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Strong,
	}, row)
	local progress = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 5), Size = UDim2.fromOffset(88, 18),
		BackgroundTransparency = 1, Text = "0 / " .. definition.Goal,
		TextColor3 = Theme.Colors.MutedInk, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Typography.Strong,
	}, row)
	local bar = create("Frame", {
		Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -24, 0, 8),
		BackgroundColor3 = Theme.Colors.Paper, BorderSizePixel = 0,
	}, row)
	round(bar, Theme.Radius.Pill)
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Colors.MintDark, BorderSizePixel = 0 }, bar)
	round(fill, Theme.Radius.Pill)

	challengeRefs[bucket][definition.Id] = { Row = row, Progress = progress, Fill = fill }
end

local function makeAchievementRow(definition)
	local row = create("Frame", {
		Size = UDim2.new(1, -8, 0, 31), BackgroundColor3 = Theme.Colors.Paper,
		BorderSizePixel = 0, LayoutOrder = nextOrder(),
	}, listFrame)
	round(row, Theme.Radius.Small)
	local icon = create("TextLabel", {
		Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(26, 31), BackgroundTransparency = 1,
		Text = "○", TextColor3 = Theme.Colors.MutedInk, TextSize = 16, Font = Theme.Typography.Strong,
	}, row)
	local text = create("TextLabel", {
		Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -46, 1, 0), BackgroundTransparency = 1,
		Text = definition.Text .. "  •  " .. definition.Description,
		TextColor3 = Theme.Colors.MutedInk, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
	}, row)
	achievementRefs[definition.Id] = { Row = row, Icon = icon, Text = text }
end

local function renderChallenges(bucket, definitions, stateTable)
	local completedCount = 0
	local states = stateTable or {}
	for _, definition in ipairs(definitions) do
		local refs = challengeRefs[bucket][definition.Id]
		local challenge = states[definition.Id] or { Progress = 0, Completed = false }
		local progress = math.clamp(challenge.Progress or 0, 0, definition.Goal)
		if challenge.Completed then completedCount += 1 end
		if refs then
			refs.Progress.Text = challenge.Completed and "สำเร็จ ✓" or string.format("%d / %d", progress, definition.Goal)
			refs.Fill.Size = UDim2.fromScale(progress / math.max(1, definition.Goal), 1)
			refs.Fill.BackgroundColor3 = challenge.Completed and Theme.Colors.Gold or Theme.Colors.MintDark
			refs.Row.BackgroundColor3 = challenge.Completed and Color3.fromRGB(255, 241, 190) or Theme.Colors.MintSoft
		end
	end
	return completedCount
end

local function updateState(state)
	if not state then return end

	local dailyDone = renderChallenges("Daily", Config.Progression.DailyChallenges, (state.Daily or {}).Challenges)
	renderChallenges("Weekly", Config.Progression.WeeklyChallenges, (state.Weekly or {}).Challenges)
	toggleButton.Text = string.format("📋 รายวัน %d/%d [J]", dailyDone, #Config.Progression.DailyChallenges)

	local streak = (state.Login or {}).Streak or 0
	loginLabel.Text = streak > 0
		and string.format("🔥  เข้าเกมต่อเนื่อง %d วัน — กลับมาพรุ่งนี้เพื่อรับเพิ่ม", streak)
		or "🔥  เข้าเกมทุกวันเพื่อรับรางวัลต่อเนื่อง"

	local achievements = state.Achievements or {}
	for _, definition in ipairs(Config.Progression.Achievements) do
		local refs = achievementRefs[definition.Id]
		local unlocked = achievements[definition.Id] == true
		if refs then
			refs.Icon.Text = unlocked and "✓" or "○"
			refs.Icon.TextColor3 = unlocked and Theme.Colors.MintDark or Theme.Colors.MutedInk
			refs.Text.TextColor3 = unlocked and Theme.Colors.Ink or Theme.Colors.MutedInk
			refs.Row.BackgroundColor3 = unlocked and Theme.Colors.MintSoft or Theme.Colors.Paper
		end
	end
end

local function togglePanel()
	panel.Visible = not panel.Visible
end

function ProgressionController:Init()
	screenGui = create("ScreenGui", {
		Name = "GreenGuardianProgressionUI", ResetOnSpawn = false, IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 24,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))

	toggleButton = create("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -164, 1, -18), Size = UDim2.fromOffset(142, 42),
		BackgroundColor3 = Theme.Colors.Gold, BorderSizePixel = 0, Text = "📋 รายวัน 0/3 [J]",
		TextColor3 = Theme.Colors.Ink, TextSize = 12, Font = Theme.Typography.Strong,
	}, screenGui)
	round(toggleButton, Theme.Radius.Pill)
	stroke(toggleButton, Theme.Colors.Ink, 0.72, 2)

	panel = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -36, 0, 500), BackgroundColor3 = Theme.Colors.Cream,
		BorderSizePixel = 0, Visible = false, Active = true,
	}, screenGui)
	create("UISizeConstraint", { MinSize = Vector2.new(330, 420), MaxSize = Vector2.new(520, 500) }, panel)
	round(panel, Theme.Radius.Large)
	stroke(panel, Theme.Colors.MintDark, 0.24, 3)

	create("TextLabel", {
		Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -74, 0, 30), BackgroundTransparency = 1,
		Text = "🌱  GREEN GUARDIAN PROGRESS", TextColor3 = Theme.Colors.MintDark,
		TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
	}, panel)
	local close = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = Theme.Colors.MintSoft, BorderSizePixel = 0, Text = "×",
		TextColor3 = Theme.Colors.Ink, TextSize = 18, Font = Theme.Typography.Strong,
	}, panel)
	round(close, Theme.Radius.Pill)

	-- ใช้ ScrollingFrame เพราะตอนนี้มีสี่ส่วน (login/daily/weekly/achievements) เกินความสูงจอมือถือ
	listFrame = create("ScrollingFrame", {
		Position = UDim2.fromOffset(18, 52), Size = UDim2.new(1, -36, 1, -70),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Colors.MintDark, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, panel)
	create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, listFrame)

	loginLabel = create("TextLabel", {
		Size = UDim2.new(1, -8, 0, 34), BackgroundColor3 = Color3.fromRGB(255, 241, 190),
		BorderSizePixel = 0, Text = "🔥  เข้าเกมทุกวันเพื่อรับรางวัลต่อเนื่อง",
		TextColor3 = Theme.Colors.Ink, TextSize = 12, Font = Theme.Typography.Strong,
		LayoutOrder = nextOrder(),
	}, listFrame)
	round(loginLabel, Theme.Radius.Small)

	addHeader("ภารกิจประจำวัน", "รีเซ็ตทุกวันเวลา 00:00 UTC • รับรางวัลทันทีเมื่อครบ")
	for _, definition in ipairs(Config.Progression.DailyChallenges) do makeChallengeRow("Daily", definition) end

	addHeader("ภารกิจประจำสัปดาห์", "เป้าหมายใหญ่ รางวัลใหญ่ • รีเซ็ตทุกวันจันทร์ UTC")
	for _, definition in ipairs(Config.Progression.WeeklyChallenges) do makeChallengeRow("Weekly", definition) end

	addHeader("🏆  ความสำเร็จถาวร")
	for _, definition in ipairs(Config.Progression.Achievements) do makeAchievementRow(definition) end

	toggleButton.Activated:Connect(togglePanel)
	close.Activated:Connect(function() panel.Visible = false end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.J then togglePanel() end
	end)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild(Config.Remotes.StateChanged).OnClientEvent:Connect(updateState)
	local success, state = pcall(function()
		return remotes:WaitForChild(Config.Remotes.RequestSnapshot):InvokeServer()
	end)
	if success then updateState(state) end
	print("[Progression] Daily, weekly and achievements UI ready")
	return screenGui
end

function ProgressionController:SetVisible(visible)
	if screenGui then screenGui.Enabled = visible end
end

return ProgressionController
