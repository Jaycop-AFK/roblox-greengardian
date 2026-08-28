local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local FeedbackController = {}
local player = Players.LocalPlayer
local screenGui
local popupLayer
local activePopups = 0

local MAX_POPUPS = 6

local function create(className, properties, parent)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do object[key] = value end
	object.Parent = parent
	return object
end

-- ตัวเลขรางวัลลอยขึ้นกลางจอ เรียงลงมาเมื่อมีหลายอันพร้อมกัน
local function spawnRewardPopup(text, color)
	if activePopups >= MAX_POPUPS then
		return
	end
	activePopups += 1
	local slot = activePopups

	local label = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.56, (slot - 1) * 26),
		Size = UDim2.fromOffset(260, 34),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or Theme.Colors.Mint,
		TextSize = 22,
		TextStrokeTransparency = 0.35,
		TextStrokeColor3 = Theme.Colors.Shadow,
		Font = Theme.Typography.Display,
		ZIndex = 50,
	}, popupLayer)

	local rise = TweenService:Create(label, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.42, (slot - 1) * 26),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	rise:Play()
	rise.Completed:Connect(function()
		label:Destroy()
		activePopups = math.max(0, activePopups - 1)
	end)
end

-- แสงกระพริบขอบจอสำหรับเหตุการณ์ใหญ่ (ภารกิจ/achievement)
local function flashScreen(color)
	local flash = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
		ZIndex = 40,
	}, popupLayer)
	local tween = TweenService:Create(flash, TweenInfo.new(0.55), { BackgroundTransparency = 1 })
	tween:Play()
	tween.Completed:Connect(function()
		flash:Destroy()
	end)
end

-- อนุภาคเล็ก ๆ ตรงตำแหน่งขยะที่เพิ่งเก็บ (client-only จึงไม่กิน bandwidth)
local function burstAt(position, color)
	if typeof(position) ~= "Vector3" then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "GGCollectBurst"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CFrame = CFrame.new(position)
	anchor.Parent = Workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color or Theme.Colors.Mint)
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Speed = NumberRange.new(6, 11)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.55)
	emitter.Transparency = NumberSequence.new(0.2)
	emitter.LightEmission = 0.7
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(16)

	task.delay(1.2, function()
		anchor:Destroy()
	end)
end

local function onFeedback(payload)
	if type(payload) ~= "table" or type(payload.Kind) ~= "string" then
		return
	end

	local eco = tonumber(payload.Eco) or 0
	local coins = tonumber(payload.Coins) or 0
	local kind = payload.Kind

	if kind == "Collect" or kind == "CollectHazard" then
		local color = kind == "CollectHazard" and Theme.Colors.Coral or Theme.Colors.Mint
		spawnRewardPopup(string.format("+%d ♻   +%d ●", eco, coins), color)
		burstAt(payload.Position, color)
	elseif kind == "WrongBin" then
		spawnRewardPopup("ผิดถัง! 0 คะแนน", Theme.Colors.Coral)
		burstAt(payload.Position, Theme.Colors.Coral)
	elseif kind == "Recycle" then
		spawnRewardPopup(string.format("รีไซเคิล!  +%d ♻   +%d ●", eco, coins), Theme.Colors.Blue)
		burstAt(payload.Position, Theme.Colors.Blue)
	elseif kind == "Mission" then
		spawnRewardPopup(string.format("ภารกิจสำเร็จ!  +%d ♻  +%d ●", eco, coins), Theme.Colors.Gold)
		flashScreen(Theme.Colors.Mint)
	elseif kind == "Achievement" then
		spawnRewardPopup(string.format("🏆 %s", tostring(payload.Text or "Achievement")), Theme.Colors.Gold)
		flashScreen(Theme.Colors.Gold)
	elseif kind == "Purchase" then
		spawnRewardPopup(string.format("✨ %s", tostring(payload.Text or "อัปเกรดสำเร็จ")), Theme.Colors.Gold)
	elseif kind == "Travel" then
		spawnRewardPopup(string.format("📍 %s", tostring(payload.Text or "เดินทางแล้ว")), Theme.Colors.Blue)
	end
end

function FeedbackController:Init()
	screenGui = create("ScreenGui", {
		Name = "GreenGuardianFeedbackUI", ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = 60,
	}, player:WaitForChild("PlayerGui"))

	-- ไม่รับ input เพื่อไม่ให้บังปุ่มของ HUD ที่อยู่ข้างใต้
	popupLayer = create("Frame", {
		Name = "PopupLayer", Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, Active = false,
	}, screenGui)

	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Config.Remotes.Feedback).OnClientEvent:Connect(onFeedback)
	print("[Feedback] Reward popups and effects ready")
	return screenGui
end

function FeedbackController:SetVisible(visible)
	if screenGui then screenGui.Enabled = visible end
end

return FeedbackController
