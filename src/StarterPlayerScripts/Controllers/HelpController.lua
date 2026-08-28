local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.UITheme)

local HelpController = {}
local screenGui
local panel
local body
local tabButtons = {}
local currentTab
local autoShown = false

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

-- เนื้อหาสร้างจาก Config ตอนรัน ตัวเลขในคู่มือจึงตรงกับเกมเสมอ แก้ balance แล้วคู่มืออัปเดตตาม
local function zoneLines()
	local lines = {}
	for _, zone in ipairs(Config.Zones) do
		local gate = zone.EcoRequired > 0 and string.format("ปลดล็อกที่ %d Eco", zone.EcoRequired) or "เริ่มต้นที่นี่"
		table.insert(lines, {
			Kind = "Row",
			Left = zone.DisplayName,
			Right = string.format("×%s", zone.RewardMultiplier),
			Note = gate,
		})
	end
	return lines
end

-- ลำดับการแสดงถัง (สีอ่อน→อันตรายมาก) เป็นแค่ลำดับ UI ส่วนเนื้อหาแต่ละถังยังดึงจาก Config ทั้งหมด
local BIN_ORDER = { "Green", "Blue", "Red" }
local BIN_ICON = { Green = "🟩", Blue = "🟦", Red = "🟥" }

local function trashLines()
	local blocks = {}
	for _, binId in ipairs(BIN_ORDER) do
		local bin = Config.Trash.Bins[binId]
		if bin then
			local items = {}
			for _, trash in ipairs(Config.Trash.Types) do
				if trash.BinColor == binId then table.insert(items, trash) end
			end
			if #items > 0 then
				table.insert(blocks, { Kind = "Head", Text = string.format("%s  %s — %s", BIN_ICON[binId] or "●", bin.DisplayName, bin.Description) })
				for _, trash in ipairs(items) do
					local where = trash.Zones and table.concat(trash.Zones, " · ") or "ทุกพื้นที่"
					table.insert(blocks, {
						Kind = "Row",
						Left = trash.DisplayName .. (trash.Hazardous and "  ⚠" or ""),
						Right = string.format("%d ♻  %d ●", trash.EcoPoints, trash.Coins),
						Note = where,
					})
				end
			end
		end
	end
	return blocks
end

local function buildContent()
	local backpack = Config.Shop.Catalog.Backpack
	local ecoBonus = Config.Shop.Catalog.EcoBonus
	local maxBag = Config.Inventory.DefaultCapacity + backpack.MaxLevel * backpack.CapacityPerLevel

	return {
		{
			Id = "Play", Label = "🎮  วิธีเล่น",
			Blocks = {
				{ Kind = "Head", Text = "วงจรหลักของเกม" },
				{ Kind = "Step", Num = "1", Title = "เก็บ", Text = string.format("เดินเข้าใกล้ขยะแล้วกด E ได้ Eco และ Coins ทันที กระเป๋าเริ่มต้นจุ %d ชิ้น", Config.Inventory.DefaultCapacity) },
				{ Kind = "Step", Num = "2", Title = "รีไซเคิล", Text = string.format("เอาไปเทที่ Recycling Hub กด E ได้เพิ่มอีกชิ้นละ %d Coins + %d Eco แล้วกระเป๋าว่างพร้อมเก็บต่อ", Config.Recycling.CoinsPerItem, Config.Recycling.EcoPointsPerItem) },
				{ Kind = "Step", Num = "3", Title = "ปลดล็อก", Text = "Eco สะสมคือกุญแจเปิดพื้นที่ใหม่ ยิ่งไกลยิ่งได้รางวัลคูณสูงขึ้น" },
				{ Kind = "Note", Text = "Eco ที่ได้ตอนเก็บ กับตอนรีไซเคิล เป็นคนละก้อนกัน ถ้าไม่เคยไปเทเลย เท่ากับทิ้งรายได้ครึ่งหนึ่ง" },
				{ Kind = "Head", Text = "ปุ่มควบคุม" },
				{ Kind = "Key", Key = "E", Text = "เก็บขยะ · คุย NPC · รีไซเคิล · เปิดร้าน · เดินทาง" },
				{ Kind = "Key", Key = "1/2/3", Text = "สลับถังในมือ: 1=เขียว 2=น้ำเงิน 3=แดง เก็บผิดสีไม่ได้คะแนน (ไม่หัก แค่ 0)" },
				{ Kind = "Key", Key = "B", Text = "เปิดกระเป๋า" },
				{ Kind = "Key", Key = "J", Text = "ภารกิจรายวัน รายสัปดาห์ และความสำเร็จ" },
				{ Kind = "Key", Key = "H", Text = "เปิดคู่มือนี้อีกครั้ง" },
				{ Kind = "Head", Text = "เนื้อเรื่อง" },
				{ Kind = "Text", Text = "แถบ 📖 มุมล่างซ้ายบอกเสมอว่าต้องไปหาใครที่ไหน คุยกับ NPC ด้วยปุ่ม E ทำเงื่อนไขให้ครบแล้วกลับไปคุยอีกครั้งเพื่อไปต่อ" },
			},
		},
		{
			Id = "Zones", Label = "🗺  พื้นที่",
			Blocks = (function()
				local blocks = {
					{ Kind = "Head", Text = "ห้าพื้นที่และตัวคูณรางวัล" },
					{ Kind = "Text", Text = "เดินทางด้วย portal ที่ลานกลางเมือง กด E ที่เสาเรืองแสง" },
				}
				for _, line in ipairs(zoneLines()) do table.insert(blocks, line) end
				table.insert(blocks, { Kind = "Note", Text = "ลำดับที่ปลดล็อกไม่ใช่ลำดับที่น้ำไหล น้ำเริ่มจากป่า ผ่านเมือง ผ่านโรงงาน ลงแม่น้ำ แล้วออกทะเล — เนื้อเรื่องบทที่ 3 จะเฉลยว่าทำไมเรื่องนี้สำคัญ" })
				table.insert(blocks, { Kind = "Head", Text = "Recycling Hub" })
				table.insert(blocks, { Kind = "Text", Text = "ทุกพื้นที่มี Hub ของตัวเอง ไม่ต้องเดินกลับเมืองเวลากระเป๋าเต็ม มองหาหลังคาสีเขียวเข้มกับแท่นเรืองแสง" })
				return blocks
			end)(),
		},
		{
			Id = "Trash", Label = "♻  ขยะ & ร้าน",
			Blocks = (function()
				local blocks = {
					{ Kind = "Head", Text = "แยกขยะให้ถูกถัง" },
					{ Kind = "Text", Text = "ก่อนกด E ต้องสลับถังในมือด้วยปุ่ม 1/2/3 ให้ตรงสีก่อน เก็บผิดสีจะไม่ได้ Eco/Coins เลย (ยังเข้ากระเป๋าปกติ แค่ไม่ได้แต้ม) ตัวเลขด้านล่างคือค่าพื้นฐานก่อนคูณตัวคูณพื้นที่ ตัวคูณอีเวนต์ และโบนัสถุงมือ Eco" },
				}
				for _, line in ipairs(trashLines()) do table.insert(blocks, line) end
				table.insert(blocks, { Kind = "Head", Text = "ร้านอัปเกรด" })
				table.insert(blocks, { Kind = "Row", Left = backpack.DisplayName, Right = string.format("%d Coins", backpack.BasePrice), Note = string.format("%s สูงสุด %d ระดับ จุได้ถึง %d ชิ้น", backpack.Description, backpack.MaxLevel, maxBag) })
				table.insert(blocks, { Kind = "Row", Left = ecoBonus.DisplayName, Right = string.format("%d Coins", ecoBonus.BasePrice), Note = string.format("%s สูงสุด %d ระดับ เพิ่มเฉพาะ Eco ไม่เพิ่ม Coins", ecoBonus.Description, ecoBonus.MaxLevel) })
				table.insert(blocks, { Kind = "Head", Text = "ร้านแต่งตัว" })
				table.insert(blocks, { Kind = "Text", Text = "ซื้อครั้งเดียวถาวร สวมถอดได้ไม่จำกัด มีสัตว์เลี้ยง หมวก รอยทาง และออร่า บางชิ้นต้องปลดล็อกความสำเร็จก่อน" })
				table.insert(blocks, { Kind = "Note", Text = string.format("สัตว์เลี้ยงคุ้มที่สุด — มันเก็บขยะรอบตัวให้เองทุก %d วินาที ในรัศมี %d ก้าว แค่เดินผ่านก็ได้ของโดยไม่ต้องกด E", Config.Pets.CollectSeconds, Config.Pets.CollectRadius) })
				table.insert(blocks, { Kind = "Note", Text = "สัตว์เลี้ยงเก็บอัตโนมัติได้คะแนนเต็มเสมอ ไม่ต้องแยกสีถัง กติกาแยกสีใช้เฉพาะตอนผู้เล่นกด E เอง" })
				return blocks
			end)(),
		},
		{
			Id = "Tips", Label = "💡  เทคนิค",
			Blocks = {
				{ Kind = "Head", Text = "เล่นให้เก่งขึ้น" },
				{ Kind = "Tip", Num = "1", Text = "อัปเกรดกระเป๋าก่อนอย่างอื่นเสมอ ถูกที่สุดและลดจำนวนรอบเดินกลับไปเท ซึ่งคือเวลาที่เสียเปล่ามากที่สุด" },
				{ Kind = "Tip", Num = "2", Text = string.format("ตัวคูณซ้อนกันได้ เก็บถังน้ำมันที่แม่น้ำ (×2) ระหว่าง Cleanup Rush (×%d) เท่ากับได้สี่เท่า นี่คือวิธีหาแต้มเร็วที่สุด", Config.Events.RewardMultiplier) },
				{ Kind = "Tip", Num = "3", Text = "ปลดล็อกพื้นที่ใหม่ได้เมื่อไหร่ย้ายไปเลย ขยะชิ้นเดียวกันที่แม่น้ำมีค่าเป็นสองเท่าของในเมือง" },
				{ Kind = "Tip", Num = "4", Text = string.format("ขยะเกิดใหม่ที่จุดเดิมภายใน %d วินาที วนเก็บเป็นวงกลม พอกลับมาจุดแรกก็มีของใหม่รออยู่แล้ว", Config.Trash.RespawnSeconds) },
				{ Kind = "Tip", Num = "5", Text = "กด J เช็กภารกิจรายวันก่อนเริ่มเล่นทุกครั้ง เลือกเก็บให้ตรงกับที่ภารกิจต้องการจะได้รางวัลสองทางจากงานเดียว" },
				{ Kind = "Tip", Num = "6", Text = "ซื้อสัตว์เลี้ยงทันทีที่เงินพอ มันเก็บให้ฟรีตลอดเวลาที่เล่น ยิ่งซื้อเร็วยิ่งคุ้ม" },
				{ Kind = "Head", Text = "Cleanup Rush" },
				{ Kind = "Text", Text = string.format("โผล่มาเองทุกไม่กี่นาที นาน %d วินาที รางวัลคูณ %d เป็นเป้าหมายร่วมของทุกคนในเซิร์ฟเวอร์ ถ้าช่วยกันเก็บครบ ทุกคนที่ร่วมได้โบนัส %d Coins + %d Eco", Config.Events.DurationSeconds, Config.Events.RewardMultiplier, Config.Events.BonusCoins, Config.Events.BonusEco) },
				{ Kind = "Head", Text = "🌧 ฝนขยะ" },
				{ Kind = "Text", Text = string.format("มาทุก %d นาที นาน %d วินาที ดรอปขยะพิเศษ %d ชิ้นกระจายทั่วแมพ (ทุกชนิด ไม่จำกัดโซน) ช่วงนี้รางวัลคูณ ×%d ทุกชิ้นที่เก็บ รีบไปตามหาให้ทัน", Config.TrashRain.IntervalSeconds // 60, Config.TrashRain.DurationSeconds, Config.TrashRain.DropCount, Config.TrashRain.RewardMultiplier) },
				{ Kind = "Head", Text = "เข้าเกมทุกวัน" },
				{ Kind = "Text", Text = string.format("วันแรกได้ %d Coins + %d Eco แล้วเพิ่มขึ้นทุกวันที่เข้าติดกันจนถึงวันที่ %d ขาดไปหนึ่งวันจะเริ่มนับใหม่", Config.Progression.Login.BaseCoins, Config.Progression.Login.BaseEco, Config.Progression.Login.MaxStreakBonus) },
			},
		},
	}
end

local CONTENT = nil

local function renderBlock(block, order)
	if block.Kind == "Head" then
		local head = create("TextLabel", {
			Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, LayoutOrder = order,
			Text = block.Text, TextColor3 = Theme.Colors.MintDark, TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
			Font = Theme.Typography.Display,
		}, body)
		return head
	elseif block.Kind == "Text" then
		return create("TextLabel", {
			Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, LayoutOrder = order, Text = block.Text,
			TextColor3 = Theme.Colors.MutedInk, TextSize = 13.5, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
		}, body)
	elseif block.Kind == "Note" then
		local note = create("Frame", {
			Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(255, 241, 190), BorderSizePixel = 0, LayoutOrder = order,
		}, body)
		round(note, Theme.Radius.Small)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
		}, note)
		create("TextLabel", {
			Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Text = "💡  " .. block.Text,
			TextColor3 = Theme.Colors.Ink, TextSize = 13, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
		}, note)
		return note
	elseif block.Kind == "Key" then
		local row = create("Frame", {
			Size = UDim2.new(1, -8, 0, 40), BackgroundColor3 = Theme.Colors.Paper,
			BorderSizePixel = 0, LayoutOrder = order,
		}, body)
		round(row, Theme.Radius.Small)
		local cap = create("TextLabel", {
			Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(30, 28),
			BackgroundColor3 = Theme.Colors.MintSoft, BorderSizePixel = 0, Text = block.Key,
			TextColor3 = Theme.Colors.Ink, TextSize = 15, Font = Theme.Typography.Strong,
		}, row)
		round(cap, Theme.Radius.Small)
		stroke(cap, Theme.Colors.MintDark, 0.6, 1.5)
		create("TextLabel", {
			Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -56, 1, 0),
			BackgroundTransparency = 1, Text = block.Text, TextColor3 = Theme.Colors.Ink,
			TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
			Font = Theme.Typography.Body,
		}, row)
		return row
	elseif block.Kind == "Row" then
		local row = create("Frame", {
			Size = UDim2.new(1, -8, 0, 44), BackgroundColor3 = Theme.Colors.Paper,
			BorderSizePixel = 0, LayoutOrder = order,
		}, body)
		round(row, Theme.Radius.Small)
		create("TextLabel", {
			Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -130, 0, 20),
			BackgroundTransparency = 1, Text = block.Left, TextColor3 = Theme.Colors.Ink,
			TextSize = 13.5, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Strong,
		}, row)
		create("TextLabel", {
			Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -130, 0, 18),
			BackgroundTransparency = 1, Text = block.Note or "", TextColor3 = Theme.Colors.MutedInk,
			TextSize = 11.5, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Body,
		}, row)
		create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(112, 24),
			BackgroundTransparency = 1, Text = block.Right, TextColor3 = Theme.Colors.MintDark,
			TextSize = 13.5, TextXAlignment = Enum.TextXAlignment.Right, Font = Theme.Typography.Strong,
		}, row)
		return row
	elseif block.Kind == "Step" or block.Kind == "Tip" then
		local row = create("Frame", {
			Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.Colors.Paper, BorderSizePixel = 0, LayoutOrder = order,
		}, body)
		round(row, Theme.Radius.Small)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 46), PaddingRight = UDim.new(0, 12),
		}, row)
		create("TextLabel", {
			Position = UDim2.fromOffset(-36, 0), Size = UDim2.fromOffset(28, 24),
			BackgroundTransparency = 1, Text = block.Num, TextColor3 = Theme.Colors.Mint,
			TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
		}, row)
		local text = block.Text
		if block.Title then
			text = block.Title .. " — " .. block.Text
		end
		create("TextLabel", {
			Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Text = text, TextColor3 = Theme.Colors.Ink,
			TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			Font = Theme.Typography.Body,
		}, row)
		return row
	end
	return nil
end

local function showTab(tabId)
	if currentTab == tabId then return end
	currentTab = tabId

	for id, button in pairs(tabButtons) do
		local active = id == tabId
		button.BackgroundColor3 = active and Theme.Colors.Mint or Theme.Colors.MintSoft
		button.TextColor3 = Theme.Colors.Ink
	end

	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end

	for _, tab in ipairs(CONTENT) do
		if tab.Id == tabId then
			for index, block in ipairs(tab.Blocks) do
				renderBlock(block, index)
			end
			break
		end
	end
	body.CanvasPosition = Vector2.zero
end

local function closePanel()
	panel.Visible = false
end

local function openPanel()
	panel.Visible = true
	panel.Size = UDim2.fromOffset(panel.AbsoluteSize.X > 0 and panel.AbsoluteSize.X or 560, 0)
	TweenService:Create(panel, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Size = UDim2.new(1, -36, 0, 470) }):Play()
end

local function togglePanel()
	if panel.Visible then closePanel() else openPanel() end
end

local function onState(state)
	if autoShown or not state or not state.Tutorial then return end
	autoShown = true
	if state.Tutorial.SeenGuide then return end
	-- ผู้เล่นใหม่ต้องได้เห็นคู่มือโดยไม่ต้องรู้ว่ามีปุ่ม H
	task.delay(1.2, function()
		if panel and not panel.Visible then
			openPanel()
		end
		ReplicatedStorage.Remotes[Config.Remotes.TutorialSeen]:FireServer()
	end)
end

function HelpController:Init()
	CONTENT = buildContent()

	screenGui = create("ScreenGui", {
		Name = "GreenGuardianHelpUI", ResetOnSpawn = false, IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 44,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))

	local openButton = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 57), Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Theme.Colors.Cream, BorderSizePixel = 0, Text = "?",
		TextColor3 = Theme.Colors.MintDark, TextSize = 20, Font = Theme.Typography.Display,
	}, screenGui)
	round(openButton, Theme.Radius.Pill)
	stroke(openButton, Theme.Colors.MintDark, 0.4, 2)

	panel = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -36, 0, 470), BackgroundColor3 = Theme.Colors.Cream,
		BorderSizePixel = 0, Visible = false, Active = true, ClipsDescendants = true,
	}, screenGui)
	create("UISizeConstraint", { MinSize = Vector2.new(330, 400), MaxSize = Vector2.new(600, 470) }, panel)
	round(panel, Theme.Radius.Large)
	stroke(panel, Theme.Colors.MintDark, 0.2, 3)

	create("TextLabel", {
		Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -74, 0, 28), BackgroundTransparency = 1,
		Text = "📖  คู่มือผู้พิทักษ์", TextColor3 = Theme.Colors.Ink,
		TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Font = Theme.Typography.Display,
	}, panel)
	local close = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = Theme.Colors.MintSoft, BorderSizePixel = 0, Text = "×",
		TextColor3 = Theme.Colors.Ink, TextSize = 18, Font = Theme.Typography.Strong,
	}, panel)
	round(close, Theme.Radius.Pill)

	local tabBar = create("Frame", {
		Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 0, 34),
		BackgroundTransparency = 1,
	}, panel)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabBar)

	for index, tab in ipairs(CONTENT) do
		local button = create("TextButton", {
			Size = UDim2.new(0.25, -5, 1, 0), BackgroundColor3 = Theme.Colors.MintSoft,
			BorderSizePixel = 0, Text = tab.Label, TextColor3 = Theme.Colors.Ink,
			TextSize = 11.5, Font = Theme.Typography.Strong, LayoutOrder = index,
		}, tabBar)
		round(button, Theme.Radius.Pill)
		tabButtons[tab.Id] = button
		button.Activated:Connect(function() showTab(tab.Id) end)
	end

	body = create("ScrollingFrame", {
		Position = UDim2.fromOffset(16, 90), Size = UDim2.new(1, -32, 1, -106),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Colors.MintDark, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, panel)
	create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, body)

	openButton.Activated:Connect(togglePanel)
	close.Activated:Connect(closePanel)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.H then togglePanel() end
	end)

	showTab(CONTENT[1].Id)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild(Config.Remotes.StateChanged).OnClientEvent:Connect(onState)
	local success, state = pcall(function()
		return remotes:WaitForChild(Config.Remotes.RequestSnapshot):InvokeServer()
	end)
	if success then onState(state) end

	print("[Help] In-game guide ready")
	return screenGui
end

function HelpController:SetVisible(visible)
	if screenGui then screenGui.Enabled = visible end
end

return HelpController
