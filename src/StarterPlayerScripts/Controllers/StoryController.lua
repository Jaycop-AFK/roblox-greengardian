local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local StoryController = {}
local refs = {}
local screenGui
local currentDialogue
local eventRunId = 0

local function storyObjective(story)
	story = story or { Chapter = 1, Step = 1 }
	if story.Chapter == 1 then
		if story.Step == 1 then return "บท 1 • คุยกับมะลิที่เมือง" end
		if story.Step == 2 then return "บท 1 • เก็บขยะให้ครบ 10 ชิ้น" end
		return "บท 1 • รีไซเคิล 5 ชิ้น แล้วกลับหามะลิ"
	end
	if story.Chapter == 2 then
		if story.Completed then return "บท 2 • ฟื้นฟูสายน้ำสำเร็จ ✓" end
		if story.Step == 1 then return "บท 2 • คุยกับมะลิที่เมือง" end
		if story.Step == 2 then return "บท 2 • ช่วยช่างเมฆที่ Factory" end
		if story.Step == 3 then return "บท 2 • ช่วย ดร.ธารา ที่ River" end
		return "บท 2 • นำรายงานกลับไปให้มะลิ"
	end
	if story.Completed then return "บท 3 • เรื่องราวจบบริบูรณ์ 🌏" end
	if story.Step == 1 then return "บท 3 • คุยกับมะลิที่เมือง" end
	if story.Step == 2 then return "บท 3 • ช่วยกัปตันเกลือที่ Beach" end
	if story.Step == 3 then return "บท 3 • ขึ้นไปหายายไพรที่ Forest" end
	return "บท 3 • กลับไปเล่าให้มะลิฟัง"
end

local function updateStoryState(state)
	if state and refs.StoryTracker then refs.StoryTracker.Text = "📖  " .. storyObjective(state.Story) end
end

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
		Transparency = transparency or 0.4,
		Thickness = thickness or 2,
	}, object)
end

local function closeDialogue(action)
	if not currentDialogue then return end
	local token = currentDialogue.Token
	currentDialogue = nil
	refs.Dialogue.Visible = false
	ReplicatedStorage.Remotes[Config.Remotes.DialogueAction]:FireServer(token, action or "Close")
end

local function showLine()
	if not currentDialogue then return end
	local line = currentDialogue.Lines[currentDialogue.Index]
	refs.DialogueText.Text = line
	refs.Page.Text = string.format("%d / %d", currentDialogue.Index, #currentDialogue.Lines)
	refs.Next.Text = currentDialogue.Index == #currentDialogue.Lines and "เสร็จสิ้น ✓" or "ถัดไป  ›"
end

local function receiveDialogue(payload)
	if type(payload) ~= "table" or type(payload.Token) ~= "string" or type(payload.Lines) ~= "table" or #payload.Lines == 0 then return end
	local lines = {}
	for _, line in ipairs(payload.Lines) do
		if type(line) == "string" then table.insert(lines, line) end
	end
	if #lines == 0 then return end
	currentDialogue = { Token = payload.Token, Lines = lines, Index = 1 }
	refs.Speaker.Text = "🌼  " .. (payload.NpcName or "ผู้ดูแลเมือง")
	refs.Dialogue.Visible = true
	refs.Dialogue.Position = UDim2.new(0.5, 0, 1, 30)
	TweenService:Create(refs.Dialogue, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 1, -22) }):Play()
	showLine()
end

local function receiveWorldEvent(payload)
	eventRunId += 1
	local runId = eventRunId
	if type(payload) ~= "table" or not payload.Active then
		refs.EventBanner.Visible = false
		return
	end

	local goal = math.max(1, tonumber(payload.Goal) or 1)
	local progress = math.clamp(tonumber(payload.Progress) or 0, 0, goal)
	refs.EventFill.Size = UDim2.fromScale(progress / goal, 1)
	refs.EventFill.BackgroundColor3 = progress >= goal and Theme.Colors.Mint or Theme.Colors.MintDark

	local wasVisible = refs.EventBanner.Visible
	refs.EventBanner.Visible = true
	if not wasVisible then
		refs.EventBanner.Size = UDim2.fromOffset(0, 54)
		TweenService:Create(refs.EventBanner, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(370, 54) }):Play()
	end

	-- นับถอยหลังเดินต่อเองระหว่างรอ payload ก้อนถัดไป ส่วนความคืบหน้าอัปเดตจาก server ทุกครั้งที่มีคนเก็บขยะ
	task.spawn(function()
		while runId == eventRunId and refs.EventBanner.Visible do
			local remaining = math.max(0, math.ceil((payload.EndsAt or 0) - Workspace:GetServerTimeNow()))
			refs.EventText.Text = string.format("⚡ %s   %ds", payload.Name or "WORLD EVENT", remaining)
			refs.EventProgress.Text = string.format("ช่วยกันเก็บ  %d / %d", progress, goal)
			if remaining <= 0 then refs.EventBanner.Visible = false break end
			task.wait(0.5)
		end
	end)
end

function StoryController:Init()
	screenGui = create("ScreenGui", {
		Name = "GreenGuardianStoryUI", ResetOnSpawn = false, IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 30,
	}, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
	local gui = screenGui

	refs.StoryTracker = create("TextLabel", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -118), Size = UDim2.fromOffset(292, 34),
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0, Text = "📖  บท 1 • คุยกับมะลิที่เมือง",
		TextColor3 = Theme.Colors.Ink, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		Font = Theme.Typography.Strong,
	}, gui)
	round(refs.StoryTracker, Theme.Radius.Pill)
	stroke(refs.StoryTracker, Theme.Colors.MintDark, 0.5, 1.5)
	create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, refs.StoryTracker)

	refs.EventBanner = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.fromOffset(370, 54),
		BackgroundColor3 = Theme.Colors.Gold, BorderSizePixel = 0, Visible = false, ClipsDescendants = true,
	}, gui)
	round(refs.EventBanner, Theme.Radius.Large)
	stroke(refs.EventBanner, Theme.Colors.Paper, 0.15, 2)
	refs.EventText = create("TextLabel", {
		Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -28, 0, 18), BackgroundTransparency = 1, Text = "",
		TextColor3 = Theme.Colors.Ink, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		Font = Theme.Typography.Strong,
	}, refs.EventBanner)
	refs.EventProgress = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 5), Size = UDim2.fromOffset(140, 18),
		BackgroundTransparency = 1, Text = "", TextColor3 = Theme.Colors.Ink, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Typography.Strong,
	}, refs.EventBanner)
	local eventBar = create("Frame", {
		Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 12),
		BackgroundColor3 = Theme.Colors.Paper, BorderSizePixel = 0,
	}, refs.EventBanner)
	round(eventBar, Theme.Radius.Pill)
	refs.EventFill = create("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Colors.MintDark, BorderSizePixel = 0,
	}, eventBar)
	round(refs.EventFill, Theme.Radius.Pill)

	refs.Dialogue = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(580, 166),
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0, Visible = false, Active = true,
	}, gui)
	round(refs.Dialogue, Theme.Radius.Large)
	stroke(refs.Dialogue, Theme.Colors.MintDark, 0.25, 3)
	refs.Speaker = create("TextLabel", {
		Position = UDim2.fromOffset(20, 13), Size = UDim2.new(1, -80, 0, 27), BackgroundTransparency = 1,
		Text = "🌼  มะลิ", TextColor3 = Theme.Colors.MintDark, TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
	}, refs.Dialogue)
	local close = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Theme.Colors.MintSoft, BorderSizePixel = 0, Text = "×",
		TextColor3 = Theme.Colors.Ink, TextSize = 18, Font = Theme.Typography.Strong,
	}, refs.Dialogue)
	round(close, Theme.Radius.Pill)
	refs.DialogueText = create("TextLabel", {
		Position = UDim2.fromOffset(20, 48), Size = UDim2.new(1, -40, 0, 58), BackgroundTransparency = 1,
		Text = "", TextColor3 = Theme.Colors.Ink, TextSize = 16, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Theme.Typography.Body,
	}, refs.Dialogue)
	refs.Page = create("TextLabel", {
		Position = UDim2.fromOffset(20, 124), Size = UDim2.fromOffset(80, 28), BackgroundTransparency = 1,
		Text = "1 / 1", TextColor3 = Theme.Colors.MutedInk, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
	}, refs.Dialogue)
	refs.Next = create("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -14), Size = UDim2.fromOffset(126, 38),
		BackgroundColor3 = Theme.Colors.Mint, BorderSizePixel = 0, Text = "ถัดไป  ›",
		TextColor3 = Theme.Colors.Ink, TextSize = 14, Font = Theme.Typography.Strong,
	}, refs.Dialogue)
	round(refs.Next, Theme.Radius.Pill)

	close.Activated:Connect(function() closeDialogue("Close") end)
	refs.Next.Activated:Connect(function()
		if not currentDialogue then return end
		if currentDialogue.Index < #currentDialogue.Lines then
			currentDialogue.Index += 1
			showLine()
		else
			closeDialogue("Complete")
		end
	end)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild(Config.Remotes.Dialogue).OnClientEvent:Connect(receiveDialogue)
	remotes:WaitForChild(Config.Remotes.WorldEvent).OnClientEvent:Connect(receiveWorldEvent)
	remotes:WaitForChild(Config.Remotes.StateChanged).OnClientEvent:Connect(updateStoryState)
	local success, state = pcall(function() return remotes:WaitForChild(Config.Remotes.RequestSnapshot):InvokeServer() end)
	if success then updateStoryState(state) end
	print("[Story] Dialogue and world event UI ready")
end

function StoryController:SetVisible(visible)
	if screenGui then screenGui.Enabled = visible end
end

return StoryController
