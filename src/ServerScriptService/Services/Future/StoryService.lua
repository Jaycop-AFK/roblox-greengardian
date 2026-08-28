local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local StoryService = {}
local PlayerDataService
local dialogueRemote
local activeSessions = {}
local npcRoots = {}

local function npcDisplayName(npcId)
	local definition = Config.Story.Npcs[npcId]
	return definition and definition.DisplayName or npcId
end

local function isNear(player, npcId)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local npcRoot = npcRoots[npcId]
	return root and npcRoot and npcRoot.Parent and (root.Position - npcRoot.Position).Magnitude <= Config.Story.InteractDistance + 3
end

local function chapterOneDialogue(profile, npcId)
	if npcId ~= "MaliGuide" then
		return { Lines = { "ลองกลับไปคุยกับมะลิที่เมืองก่อนนะ เธอกำลังรอ Green Guardian คนใหม่อยู่" } }
	end
	local step = profile.Story.Step
	if step == 1 then
		return {
			Lines = {
				"สวัสดีจ้ะ! ฉันชื่อมะลิ เป็นผู้ดูแลพื้นที่สีเขียวของเมืองนี้",
				"ช่วงนี้ขยะเริ่มสะสม เราต้องการ Green Guardian คนใหม่มาช่วยกัน",
				"ลองเก็บขยะรอบเมือง แล้วนำไปที่ Recycling Hub นะ!",
			},
			NextStep = 2,
		}
	elseif step == 2 and profile.Stats.TrashCollected >= 10 then
		return {
			Lines = {
				"ยอดเยี่ยมมาก! เมืองดูสะอาดขึ้นทันตาเลย",
				"ขั้นต่อไป นำขยะอย่างน้อย 5 ชิ้นไปรีไซเคิลที่แท่นสีเขียว",
			},
			NextStep = 3,
		}
	elseif step == 2 then
		return { Lines = { string.format("เก็บขยะให้ครบ 10 ชิ้นก่อนนะ ตอนนี้ทำได้ %d/10 ชิ้น", profile.Stats.TrashCollected or 0) } }
	elseif step == 3 and profile.Stats.Recycled >= 5 then
		return {
			Lines = {
				"สำเร็จแล้ว! ขยะเหล่านั้นกลับมาเป็นทรัพยากรที่มีค่าอีกครั้ง",
				"แต่เราพบมลพิษจากโรงงานไหลไปถึงแม่น้ำ ภารกิจบทต่อไปกำลังรอเธออยู่!",
			},
			NextChapter = 2,
			NextStep = 1,
		}
	end
	return { Lines = { string.format("รีไซเคิลให้ครบ 5 ชิ้นก่อนนะ ตอนนี้ทำได้ %d/5 ชิ้น", profile.Stats.Recycled or 0) } }
end

local function chapterTwoDialogue(profile, npcId)
	local step = profile.Story.Step
	local goals = Config.Story.Chapter2
	local zoneTrash = profile.Stats.ZoneTrash or {}
	if profile.Story.Completed then
		return { Lines = { "มลพิษหลักถูกควบคุมแล้ว! ขอบคุณที่ปกป้องทั้งเมือง โรงงาน และแม่น้ำนะ Green Guardian" } }
	elseif step == 1 then
		if npcId ~= "MaliGuide" then
			return { Lines = { "มะลิมีข้อมูลสำคัญเกี่ยวกับต้นตอมลพิษ กลับไปหาเธอที่เมืองก่อนนะ" } }
		end
		return {
			Lines = {
				"เซนเซอร์ตรวจพบสารปนเปื้อนจากเขตโรงงาน ช่างเมฆกำลังตรวจสอบต้นเหตุอยู่",
				"ปลดล็อก Factory ที่ 250 Eco แล้วไปช่วยเขาเก็บขยะในพื้นที่ 5 ชิ้น",
			},
			NextStep = 2,
		}
	elseif step == 2 then
		if npcId ~= "FactoryEngineer" then
			return { Lines = { "ไปพบช่างเมฆที่ Factory เขาจะบอกตำแหน่งต้นตอมลพิษให้เรา" } }
		elseif not profile.UnlockedZones.Factory then
			return { Lines = { "ระบบความปลอดภัยยังไม่อนุญาตให้เข้าพื้นที่ สะสมให้ครบ 250 Eco และปลดล็อก Factory ก่อน" } }
		elseif (zoneTrash.Factory or 0) < goals.FactoryTrashGoal then
			return { Lines = { string.format("เราต้องเคลียร์รอบท่อระบายอีกหน่อย เก็บขยะใน Factory %d/%d ชิ้น", zoneTrash.Factory or 0, goals.FactoryTrashGoal) } }
		end
		return {
			Lines = {
				"เยี่ยมมาก! เราปิดจุดรั่วหลักของโรงงานได้แล้ว",
				"แต่ตัวอย่างน้ำบอกว่าสารปนเปื้อนไหลลง River ไปพบ ดร.ธารา และช่วยตรวจพื้นที่ต่อ",
			},
			NextStep = 3,
		}
	elseif step == 3 then
		if npcId ~= "RiverScientist" then
			return { Lines = { "ดร.ธารารออยู่ที่ River ปลดล็อกพื้นที่ด้วย 400 Eco แล้วไปช่วยเธอเก็บตัวอย่างนะ" } }
		elseif not profile.UnlockedZones.River then
			return { Lines = { "ต้องปลดล็อก River ที่ 400 Eco ก่อน เราจึงจะเริ่มฟื้นฟูพื้นที่ได้" } }
		elseif (zoneTrash.River or 0) < goals.RiverTrashGoal then
			return { Lines = { string.format("คุณภาพน้ำกำลังดีขึ้น ช่วยเก็บขยะใน River อีกหน่อย %d/%d ชิ้น", zoneTrash.River or 0, goals.RiverTrashGoal) } }
		end
		return {
			Lines = {
				"ผลตรวจล่าสุดปลอดภัยขึ้นมาก ระบบนิเวศเริ่มฟื้นตัวแล้ว!",
				"นำรายงานนี้กลับไปให้มะลิที่เมือง เราพร้อมปิดภารกิจครั้งนี้แล้ว",
			},
			NextStep = 4,
		}
	elseif step == 4 and npcId == "MaliGuide" then
		return {
			Lines = {
				"รายงานยอดเยี่ยมมาก! เธอหยุดมลพิษตั้งแต่ต้นทางและช่วยฟื้นฟูแม่น้ำสำเร็จ",
				string.format("รับรางวัล Chapter 2: %d Coins และ %d Eco ไปเลย!", goals.RewardCoins, goals.RewardEco),
				"แต่อย่าเพิ่งวางใจนะ... มีเรื่องเกี่ยวกับทะเลที่ฉันต้องเล่าให้เธอฟัง",
			},
			NextChapter = 3,
			NextStep = 1,
			RewardCoins = goals.RewardCoins,
			RewardEco = goals.RewardEco,
		}
	end
	return { Lines = { "นำรายงานการฟื้นฟูกลับไปให้มะลิที่เมืองนะ" } }
end

-- Chapter 3 "ปลายทางของสายน้ำ": ตามมลพิษที่ออกทะเลไปแล้ว ย้อนกลับขึ้นไปแก้ที่ต้นน้ำ
local function chapterThreeDialogue(profile, npcId)
	local step = profile.Story.Step
	local goals = Config.Story.Chapter3
	local zoneTrash = profile.Stats.ZoneTrash or {}

	if profile.Story.Completed then
		return { Lines = { "สายน้ำสะอาดตั้งแต่ต้นทางถึงปลายทางแล้ว ขอบคุณที่ไม่ยอมแพ้นะ Green Guardian 🌏" } }
	elseif step == 1 then
		if npcId ~= "MaliGuide" then
			return { Lines = { "มะลิมีเรื่องด่วนเกี่ยวกับทะเลจะเล่า กลับไปหาเธอที่เมืองก่อนนะ" } }
		end
		return {
			Lines = {
				"ข่าวดีคือโรงงานหยุดปล่อยของเสียแล้ว แต่ข่าวร้ายคือสิ่งที่ไหลลงแม่น้ำไปก่อนหน้านี้ไม่ได้หายไปไหน",
				"มันไหลออกทะเล แล้วตอนนี้คลื่นกำลังซัดมันกลับขึ้นฝั่ง",
				"กัปตันเกลือที่ชายหาดเห็นมากับตา ไปหาเขาแล้วช่วยกันเก็บที่ Beach นะ",
			},
			NextStep = 2,
		}
	elseif step == 2 then
		if npcId ~= "BeachFisherman" then
			return { Lines = { "กัปตันเกลือรออยู่ที่ชายหาด ปลดล็อก Beach ที่ 75 Eco แล้วไปหาเขาได้เลย" } }
		elseif not profile.UnlockedZones.Beach then
			return { Lines = { "ต้องปลดล็อก Beach ที่ 75 Eco ก่อน ถึงจะลงไปช่วยเก็บที่หาดได้" } }
		elseif (zoneTrash.Beach or 0) < goals.BeachTrashGoal then
			return { Lines = { string.format("คลื่นซัดขึ้นมาไม่หยุดเลย ช่วยเก็บที่ Beach อีกหน่อย %d/%d ชิ้น", zoneTrash.Beach or 0, goals.BeachTrashGoal) } }
		end
		return {
			Lines = {
				"ผมออกเรือมาสามสิบปี ไม่เคยเห็นทะเลเหนื่อยเท่านี้มาก่อน",
				"ขอบคุณที่ช่วยเก็บนะ แต่รู้มั้ย... การไล่เก็บที่ปลายทางมันไม่มีวันจบหรอก",
				"ถ้าอยากแก้ให้ถึงราก ต้องขึ้นไปที่ต้นน้ำ ไปหายายไพรที่ป่า แกรู้เรื่องนี้ดีที่สุด",
			},
			NextStep = 3,
		}
	elseif step == 3 then
		if npcId ~= "ForestKeeper" then
			return { Lines = { "ยายไพรอยู่ที่ป่า ปลดล็อก Forest ที่ 150 Eco แล้วขึ้นไปหาแกนะ" } }
		elseif not profile.UnlockedZones.Forest then
			return { Lines = { "ต้องปลดล็อก Forest ที่ 150 Eco ก่อน ถึงจะขึ้นไปถึงต้นน้ำได้" } }
		elseif (zoneTrash.Forest or 0) < goals.ForestTrashGoal then
			return { Lines = { string.format("ค่อย ๆ เก็บไปนะหลาน ป่าต้องการเวลา เก็บที่ Forest อีก %d/%d ชิ้น", zoneTrash.Forest or 0, goals.ForestTrashGoal) } }
		end
		return {
			Lines = {
				"ป่าผืนนี้แหละคือต้นน้ำ ยายเฝ้ามันมาทั้งชีวิต",
				"น้ำที่ไหลผ่านเมือง ผ่านโรงงาน ลงแม่น้ำ แล้วออกทะเล — มันเริ่มต้นที่นี่ทั้งนั้น",
				"ป่าสมบูรณ์เมื่อไหร่ น้ำก็สะอาดตั้งแต่ต้นทาง เจ้าเข้าใจแล้วใช่มั้ย กลับไปบอกมะลิเถอะ",
			},
			NextStep = 4,
		}
	elseif step == 4 and npcId == "MaliGuide" then
		return {
			Lines = {
				"เธอไปมาครบทั้งห้าพื้นที่แล้ว — เมือง โรงงาน แม่น้ำ ทะเล และป่า",
				"และเธอคงเห็นแล้วว่ามันไม่ใช่ห้าที่ที่แยกจากกัน มันคือที่เดียวกันที่เชื่อมด้วยสายน้ำ",
				string.format("นี่แหละความหมายของ Green Guardian ตัวจริง รับรางวัล %d Coins และ %d Eco ไปเลย!", goals.RewardCoins, goals.RewardEco),
			},
			CompletesChapter = true,
			RewardCoins = goals.RewardCoins,
			RewardEco = goals.RewardEco,
		}
	end
	return { Lines = { "นำสิ่งที่ยายไพรบอกกลับไปเล่าให้มะลิฟังที่เมืองนะ" } }
end

local function dialogueFor(profile, npcId)
	if profile.Story.Chapter == 1 then return chapterOneDialogue(profile, npcId) end
	if profile.Story.Chapter == 2 then return chapterTwoDialogue(profile, npcId) end
	return chapterThreeDialogue(profile, npcId)
end

local function startDialogue(player, npcId)
	local previous = activeSessions[player]
	if previous and previous.ExpiresAt < os.clock() then activeSessions[player] = nil end
	if activeSessions[player] or not isNear(player, npcId) then return end
	local profile = PlayerDataService:GetProfile(player)
	if not profile then return end

	local result = dialogueFor(profile, npcId)
	local token = HttpService:GenerateGUID(false)
	activeSessions[player] = {
		Token = token,
		NpcId = npcId,
		ExpiresAt = os.clock() + 90,
		ExpectedChapter = profile.Story.Chapter,
		ExpectedStep = profile.Story.Step,
		NextChapter = result.NextChapter,
		NextStep = result.NextStep,
		CompletesChapter = result.CompletesChapter,
		RewardCoins = result.RewardCoins,
		RewardEco = result.RewardEco,
	}
	dialogueRemote:FireClient(player, {
		Token = token,
		NpcName = npcDisplayName(npcId),
		Lines = result.Lines,
	})
end

local function finishDialogue(player, token, action)
	local session = activeSessions[player]
	if not session or session.Token ~= token or session.ExpiresAt < os.clock() then return end
	activeSessions[player] = nil
	if action ~= "Complete" or not isNear(player, session.NpcId) then return end

	local profile = PlayerDataService:GetProfile(player)
	if not profile or profile.Story.Chapter ~= session.ExpectedChapter or profile.Story.Step ~= session.ExpectedStep then return end
	if not session.NextStep and not session.CompletesChapter then return end

	-- รางวัลมาจาก session ไม่ใช่ค่าคงที่ของบทใดบทหนึ่ง แต่ละบทจึงจ่ายรางวัลของตัวเองได้ถูกต้อง
	PlayerDataService:Update(player, function(current)
		if session.NextChapter then
			current.Story.Chapter = session.NextChapter
			current.Story.Step = session.NextStep or 1
			current.Story.Completed = false
		elseif session.NextStep then
			current.Story.Step = session.NextStep
		elseif session.CompletesChapter then
			current.Story.Completed = true
		end
		if session.RewardCoins then current.Coins += session.RewardCoins end
		if session.RewardEco then current.EcoPoints += session.RewardEco end
	end)

	if session.NextChapter == 2 then
		PlayerDataService:Notify(player, "Chapter 1 สำเร็จ • Chapter 2: สายน้ำปนเปื้อน เริ่มแล้ว", "Success")
	elseif session.NextChapter == 3 then
		PlayerDataService:Notify(player, "Chapter 2 สำเร็จ • Chapter 3: ปลายทางของสายน้ำ เริ่มแล้ว", "Success")
	elseif session.CompletesChapter then
		PlayerDataService:Notify(player, "Story Chapter 3 สำเร็จ! เรื่องราวจบบริบูรณ์ 🌏", "Success")
	else
		PlayerDataService:Notify(player, "อัปเดตเนื้อเรื่องแล้ว", "Info")
	end

	if session.RewardCoins or session.RewardEco then
		PlayerDataService:Feedback(player, {
			Kind = "Achievement",
			Eco = session.RewardEco,
			Coins = session.RewardCoins,
			Text = session.CompletesChapter and "จบเรื่องราว Green Guardian" or "จบบทแล้ว!",
		})
	end
end

function StoryService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	local RemoteService = dependencies.RemoteService
	dialogueRemote = RemoteService:Get(Config.Remotes.Dialogue)
	RemoteService:Get(Config.Remotes.DialogueAction).OnServerEvent:Connect(finishDialogue)
	Players.PlayerRemoving:Connect(function(player) activeSessions[player] = nil end)

	local zones = Workspace:WaitForChild("GreenGuardianWorld"):WaitForChild("Zones")
	for _, npc in ipairs(zones:GetDescendants()) do
		if npc:IsA("Model") and npc:GetAttribute("StoryNpc") then
			local npcId = npc:GetAttribute("NpcId")
			local root = npc:FindFirstChild("HumanoidRootPart")
			local head = npc:FindFirstChild("Head")
			if type(npcId) == "string" and root and head then
				npcRoots[npcId] = root
				local prompt = head:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
				prompt.ActionText = "พูดคุย"
				prompt.ObjectText = npcDisplayName(npcId)
				prompt.KeyboardKeyCode = Enum.KeyCode.E
				prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
				prompt.HoldDuration = 0
				prompt.MaxActivationDistance = Config.Story.InteractDistance
				prompt.RequiresLineOfSight = false
				prompt.Parent = head
				local capturedId = npcId
				prompt.Triggered:Connect(function(player) startDialogue(player, capturedId) end)
			end
		end
	end
	print("[Story] Phase 8 Chapter 2 multi-zone NPC questline ready")
end

return StoryService
