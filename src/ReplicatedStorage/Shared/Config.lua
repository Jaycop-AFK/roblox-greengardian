local Config = {
	GameName = "GREEN GUARDIAN",
	GeneratedWorldVersion = 21,

	Data = {
		DataStoreName = "GreenGuardian_PlayerData_v1",
		ProfileVersion = 10,
		EnableStudioSave = false,
		AutoSaveSeconds = 90,
		SaveMaxAttempts = 3,
		RetryQueueSeconds = 30,
	},

	Inventory = {
		DefaultCapacity = 20,
	},

	Shop = {
		InteractDistance = 12,
		Catalog = {
			Backpack = {
				Id = "Backpack", DisplayName = "กระเป๋าใบใหญ่", Description = "+5 ช่องต่อระดับ",
				MaxLevel = 4, BasePrice = 80, PriceStep = 70, CapacityPerLevel = 5,
			},
			EcoBonus = {
				Id = "EcoBonus", DisplayName = "ถุงมือ Eco", Description = "+10% Eco ต่อระดับ",
				MaxLevel = 3, BasePrice = 120, PriceStep = 100, BonusPerLevel = 0.1,
			},
		},
	},

	Admin = {
		AllowAllInStudio = true,
		UserIds = {},
		MaxGrant = 100000,
	},

	-- เสียงทั้งหมดใช้ไฟล์ built-in ของ Roblox engine (rbxasset://) เป็น placeholder ที่การันตีว่ามีจริง
	-- ต้องการเสียงจริงจัง: อัปโหลดเสียงเองแล้วแทนที่เป็น "rbxassetid://<id>" ได้เลย ไม่ต้องแก้โค้ดส่วนอื่น
	Audio = {
		MasterVolume = 0.5,
		Sfx = {
			Collect = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45, Pitch = 1.35 },
			CollectHazard = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, Pitch = 0.85 },
			Recycle = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.55, Pitch = 1.1 },
			MissionComplete = { Id = "rbxasset://sounds/bass.wav", Volume = 0.5, Pitch = 1.2 },
			Achievement = { Id = "rbxasset://sounds/bass.wav", Volume = 0.6, Pitch = 1.45 },
			Purchase = { Id = "rbxasset://sounds/snap.wav", Volume = 0.5, Pitch = 1.1 },
			Travel = { Id = "rbxasset://sounds/switch3.wav", Volume = 0.5, Pitch = 1 },
			Denied = { Id = "rbxasset://sounds/switch.wav", Volume = 0.4, Pitch = 0.7 },
			UiClick = { Id = "rbxasset://sounds/clickfast.wav", Volume = 0.3, Pitch = 1 },
		},
		-- Ambient รายโซน: เว้น Id = "" ไว้แปลว่ายังไม่มีเสียงบรรยากาศสำหรับโซนนั้น
		Ambient = {
			City = { Id = "", Volume = 0.2 },
			Beach = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.12, Pitch = 0.55 },
			Forest = { Id = "", Volume = 0.2 },
			Factory = { Id = "", Volume = 0.2 },
			River = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.15, Pitch = 0.7 },
		},
	},

	Leaderboard = {
		StoreName = "GreenGuardian_EcoLeaderboard_v1",
		TopCount = 10,
		RefreshSeconds = 60,
		LeaderstatsSyncSeconds = 5,
	},

	Cosmetics = {
		InteractDistance = 12,
		-- ทางระบายของ Coins หลังอัปเกรดเต็ม: ซื้อครั้งเดียวถาวร สวม/ถอดได้ไม่จำกัด
		-- RequiresAchievement อ้าง Id ใน Progression.Achievements
		Catalog = {
			{ Id = "ExplorerHat", Category = "Hat", DisplayName = "หมวกนักสำรวจ", Description = "หมวกปีกกว้างสีดิน", Price = 500, Color = Color3.fromRGB(176, 137, 84) },
			{ Id = "RecycleHelmet", Category = "Hat", DisplayName = "หมวกกันน็อครีไซเคิล", Description = "ทำจากพลาสติกรีไซเคิล 100%", Price = 1200, Color = Color3.fromRGB(96, 200, 232) },
			{ Id = "LeafCrown", Category = "Hat", DisplayName = "มงกุฎใบไม้", Description = "สัญลักษณ์ของฮีโร่รักษ์โลก", Price = 2500, Color = Color3.fromRGB(88, 214, 132), RequiresAchievement = "cleanup_hero" },
			{ Id = "LeafTrail", Category = "Trail", DisplayName = "รอยใบไม้", Description = "ใบไม้ปลิวตามทุกก้าว", Price = 700, Color = Color3.fromRGB(105, 226, 161) },
			{ Id = "WaterTrail", Category = "Trail", DisplayName = "ประกายน้ำใส", Description = "สายน้ำที่คุณช่วยฟื้นฟู", Price = 1400, Color = Color3.fromRGB(91, 188, 235) },
			{ Id = "RainbowTrail", Category = "Trail", DisplayName = "สายรุ้ง Eco", Description = "เปล่งประกายเจ็ดสี", Price = 3000, Color = Color3.fromRGB(247, 125, 104), RequiresAchievement = "recycle_master" },
			{ Id = "GreenAura", Category = "Aura", DisplayName = "ออร่าสีเขียว", Description = "พลังธรรมชาติรอบตัว", Price = 600, Color = Color3.fromRGB(105, 226, 161) },
			{ Id = "BubbleAura", Category = "Aura", DisplayName = "ฟองสบู่ใส", Description = "ฟองอากาศลอยรอบตัว", Price = 1300, Color = Color3.fromRGB(180, 230, 255) },
			{ Id = "FireflyAura", Category = "Aura", DisplayName = "หิ่งห้อยราตรี", Description = "แสงวิบวับของป่าที่สมบูรณ์", Price = 2800, Color = Color3.fromRGB(250, 190, 72), RequiresAchievement = "world_guardian" },
			-- หมวด Pet ใช้ระบบซื้อ/สวมใส่เดียวกัน แต่ PetService เป็นคนสร้างตัวจริงและสั่งให้เก็บขยะ
			{ Id = "LeafBuddy", Category = "Pet", DisplayName = "น้องใบไม้", Description = "เก็บขยะรอบตัวให้อัตโนมัติทุก 3 วินาที", Price = 1500, Color = Color3.fromRGB(105, 226, 161) },
			{ Id = "DropletBuddy", Category = "Pet", DisplayName = "น้องหยดน้ำ", Description = "เพื่อนจากสายน้ำที่คุณฟื้นฟู เก็บขยะให้เหมือนกัน", Price = 2500, Color = Color3.fromRGB(91, 188, 235) },
			{ Id = "StarBuddy", Category = "Pet", DisplayName = "น้องแสงดาว", Description = "เพื่อนคู่ใจของผู้พิทักษ์ทั้งโลก", Price = 4000, Color = Color3.fromRGB(250, 190, 72), RequiresAchievement = "world_guardian" },
		},
	},

	Recycling = {
		CoinsPerItem = 2,
		EcoPointsPerItem = 1,
		PromptDistance = 13,
	},

	Missions = {
		{ Id = "city_cleanup_01", Kind = "Collect", Text = "เก็บขยะในเมือง 10 ชิ้น", Goal = 10, RewardCoins = 25, RewardEco = 15 },
		{ Id = "recycle_first_batch", Kind = "Recycle", Text = "นำขยะไปรีไซเคิล 5 ชิ้น", Goal = 5, RewardCoins = 35, RewardEco = 20 },
		{ Id = "city_guardian_01", Kind = "Collect", Text = "เก็บขยะเพิ่มอีก 20 ชิ้น", Goal = 20, RewardCoins = 60, RewardEco = 35 },
		{ Id = "beach_cleanup_01", Kind = "Collect", Zone = "Beach", Text = "เก็บขยะที่ชายหาด 15 ชิ้น", Goal = 15, RewardCoins = 85, RewardEco = 50 },
		{ Id = "forest_cleanup_01", Kind = "Collect", Zone = "Forest", Text = "ฟื้นฟูป่าด้วยการเก็บขยะ 20 ชิ้น", Goal = 20, RewardCoins = 120, RewardEco = 75 },
		{ Id = "factory_cleanup_01", Kind = "Collect", Zone = "Factory", Text = "เก็บกวาดขยะในเขตโรงงาน 25 ชิ้น", Goal = 25, RewardCoins = 170, RewardEco = 110 },
		{ Id = "river_cleanup_01", Kind = "Collect", Zone = "River", Text = "ฟื้นฟูแม่น้ำด้วยการเก็บขยะ 30 ชิ้น", Goal = 30, RewardCoins = 240, RewardEco = 150 },
	},

	Trash = {
		InitialPerZone = 12,
		RespawnSeconds = 12,
		CollectDistance = 12,
		-- ถังคัดแยก 3 สีที่ใช้สอนผู้เล่นว่าขยะแต่ละชนิดควรทิ้งถังไหน (โชว์ในคู่มือ H เท่านั้น ไม่ผูกกับกลไกเก็บของ)
		Bins = {
			Green = { DisplayName = "ถังเขียว", Description = "ทั่วไป / ย่อยสลายได้", Color = Color3.fromRGB(105, 226, 161) },
			Blue = { DisplayName = "ถังน้ำเงิน", Description = "รีไซเคิลได้", Color = Color3.fromRGB(91, 188, 235) },
			Red = { DisplayName = "ถังแดง", Description = "ขยะอันตราย", Color = Color3.fromRGB(230, 96, 88) },
		},
		Types = {
			{ Id = "PlasticBottle", DisplayName = "ขวดพลาสติก", Color = Color3.fromRGB(70, 190, 240), EcoPoints = 3, Coins = 2, BinColor = "Blue" },
			{ Id = "Can", DisplayName = "กระป๋อง", Color = Color3.fromRGB(180, 195, 205), EcoPoints = 4, Coins = 3, BinColor = "Blue" },
			{ Id = "Paper", DisplayName = "กระดาษ", Color = Color3.fromRGB(235, 220, 160), EcoPoints = 2, Coins = 1, BinColor = "Blue" },
			{ Id = "Glass", DisplayName = "ขวดแก้ว", Color = Color3.fromRGB(75, 185, 130), EcoPoints = 5, Coins = 4, BinColor = "Blue" },
			{ Id = "Leaf", DisplayName = "ใบไม้แห้ง", Color = Color3.fromRGB(150, 190, 90), EcoPoints = 1, Coins = 1, BinColor = "Green" },
			{ Id = "SnackWrapper", DisplayName = "ห่อขนม", Color = Color3.fromRGB(235, 150, 60), EcoPoints = 1, Coins = 1, BinColor = "Green" },
			{ Id = "EWaste", DisplayName = "ขยะอิเล็กทรอนิกส์", Color = Color3.fromRGB(176, 105, 238), EcoPoints = 8, Coins = 6, Hazardous = true, BinColor = "Red", Zones = { "Factory" } },
			{ Id = "OilDrum", DisplayName = "ถังน้ำมันรั่ว", Color = Color3.fromRGB(230, 123, 48), EcoPoints = 10, Coins = 8, Hazardous = true, BinColor = "Red", Zones = { "Factory", "River" } },
			{ Id = "Lightbulb", DisplayName = "หลอดไฟเก่า", Color = Color3.fromRGB(232, 225, 180), EcoPoints = 6, Coins = 5, Hazardous = true, BinColor = "Red", Zones = { "Factory", "City" } },
		},
	},

	Loading = {
		MinimumSeconds = 5.5,
		CameraTweenSeconds = 1.8,
	},

	Story = {
		NpcName = "มะลิ",
		InteractDistance = 12,
		Npcs = {
			MaliGuide = { DisplayName = "มะลิ • ผู้ดูแลเมือง" },
			FactoryEngineer = { DisplayName = "ช่างเมฆ • วิศวกรสิ่งแวดล้อม" },
			RiverScientist = { DisplayName = "ดร.ธารา • นักวิจัยแม่น้ำ" },
			BeachFisherman = { DisplayName = "กัปตันเกลือ • ชาวประมงผู้เฝ้าทะเล" },
			ForestKeeper = { DisplayName = "ยายไพร • ผู้พิทักษ์ต้นน้ำ" },
		},
		Chapter2 = {
			FactoryTrashGoal = 5,
			RiverTrashGoal = 5,
			RewardCoins = 300,
			RewardEco = 180,
		},
		Chapter3 = {
			BeachTrashGoal = 8,
			ForestTrashGoal = 8,
			RewardCoins = 500,
			RewardEco = 300,
		},
	},

	Events = {
		FirstDelaySeconds = 20,
		IntervalSeconds = 150,
		DurationSeconds = 45,
		RewardMultiplier = 2,
		-- เป้าหมายร่วมของทั้งเซิร์ฟเวอร์ ปรับตามจำนวนผู้เล่นเพื่อไม่ให้เล่นคนเดียวแล้วเป็นไปไม่ได้
		SharedGoalBase = 20,
		SharedGoalPerPlayer = 12,
		BonusCoins = 150,
		BonusEco = 90,
	},

	-- อีเวนต์แยกจาก Cleanup Rush: ดรอปขยะพิเศษ (ทุกชนิด ไม่จำกัดโซน) ตามจุดเกิดที่ว่างอยู่ทั่วแมพ
	TrashRain = {
		FirstDelaySeconds = 300,
		IntervalSeconds = 600,
		DurationSeconds = 40,
		DropCount = 18,
		RewardMultiplier = 3,
	},

	Pets = {
		-- สัตว์เลี้ยงเก็บขยะรอบตัวให้เอง ต้องไม่เกิน Trash.CollectDistance ไม่งั้น server จะปฏิเสธ
		CollectRadius = 10,
		CollectSeconds = 3,
		FollowOffset = Vector3.new(-3.6, 3.2, -3.6),
		FollowAlpha = 0.14,
		BobHeight = 0.45,
		BobSpeed = 2.4,
	},

	Progression = {
		DailyChallenges = {
			{ Id = "daily_collect", Kind = "Collect", Text = "เก็บขยะ 15 ชิ้น", Goal = 15, RewardCoins = 55, RewardEco = 30 },
			{ Id = "daily_recycle", Kind = "Recycle", Text = "รีไซเคิลขยะ 10 ชิ้น", Goal = 10, RewardCoins = 70, RewardEco = 40 },
			{ Id = "daily_hazard", Kind = "Hazard", Text = "กำจัดขยะอันตราย 5 ชิ้น", Goal = 5, RewardCoins = 90, RewardEco = 55 },
		},
		WeeklyChallenges = {
			{ Id = "weekly_collect", Kind = "Collect", Text = "เก็บขยะ 120 ชิ้น", Goal = 120, RewardCoins = 400, RewardEco = 240 },
			{ Id = "weekly_recycle", Kind = "Recycle", Text = "รีไซเคิล 80 ชิ้น", Goal = 80, RewardCoins = 480, RewardEco = 280 },
			{ Id = "weekly_hazard", Kind = "Hazard", Text = "กำจัดขยะอันตราย 30 ชิ้น", Goal = 30, RewardCoins = 560, RewardEco = 320 },
		},
		-- รางวัลเข้าเกมรายวัน ยิ่งต่อเนื่องยิ่งได้เยอะ สูงสุดที่ MaxStreakBonus วัน
		Login = {
			BaseCoins = 40,
			BaseEco = 25,
			PerStreakCoins = 15,
			PerStreakEco = 10,
			MaxStreakBonus = 7,
		},
		Achievements = {
			{ Id = "first_cleanup", Metric = "TrashCollected", Text = "ก้าวแรกสีเขียว", Description = "เก็บขยะชิ้นแรก", Goal = 1, RewardCoins = 20, RewardEco = 10 },
			{ Id = "cleanup_hero", Metric = "TrashCollected", Text = "ฮีโร่รักษ์โลก", Description = "เก็บขยะสะสม 100 ชิ้น", Goal = 100, RewardCoins = 180, RewardEco = 100 },
			{ Id = "recycle_master", Metric = "Recycled", Text = "ปรมาจารย์รีไซเคิล", Description = "รีไซเคิลสะสม 50 ชิ้น", Goal = 50, RewardCoins = 220, RewardEco = 120 },
			{ Id = "world_guardian", Metric = "UnlockedZones", Text = "ผู้พิทักษ์ทั้งโลก", Description = "ปลดล็อกครบ 5 โซน", Goal = 5, RewardCoins = 350, RewardEco = 200 },
		},
	},

	-- Badge ต้องสร้างเองใน Creator Dashboard แล้วเอา ID มาใส่ตรงนี้
	-- ปล่อยเป็น 0 = ปิดใช้งาน (ระบบข้ามไปเงียบ ๆ ไม่ error)
	-- วิธีสร้าง: creator.roblox.com → เลือกเกม → Engagement → Badges → Create Badge
	Badges = {
		FirstCleanup = 0,
		StoryComplete = 0,
		AllZones = 0,
	},

	-- Weather เป็นแค่บรรยากาศประกอบฉาก (อนุภาค/หมอก) ไม่กระทบสูตรคะแนนหรือความเร็วใดๆ
	-- ไล่ความเข้มข้นตามลำดับโซนที่ปลดล็อกยาก (Calm < Breezy < Misty < Hazy < Stormy)
	Zones = {
		{ Id = "City", DisplayName = "เมืองสีเขียว", Active = true, EcoRequired = 0, RewardMultiplier = 1, Weather = "Calm" },
		{ Id = "Beach", DisplayName = "ชายหาด", Active = true, EcoRequired = 75, RewardMultiplier = 1.25, Weather = "Breezy" },
		{ Id = "Forest", DisplayName = "ป่า", Active = true, EcoRequired = 150, RewardMultiplier = 1.5, Weather = "Misty" },
		{ Id = "Factory", DisplayName = "โรงงาน", Active = true, EcoRequired = 250, RewardMultiplier = 1.75, Weather = "Hazy" },
		{ Id = "River", DisplayName = "แม่น้ำ", Active = true, EcoRequired = 400, RewardMultiplier = 2, Weather = "Stormy" },
	},

	Remotes = {
		StateChanged = "StateChanged",
		Notice = "Notice",
		RequestSnapshot = "RequestSnapshot",
		Dialogue = "Dialogue",
		DialogueAction = "DialogueAction",
		WorldEvent = "WorldEvent",
		ShopOpen = "ShopOpen",
		ShopPurchase = "ShopPurchase",
		CosmeticOpen = "CosmeticOpen",
		CosmeticAction = "CosmeticAction",
		Feedback = "Feedback",
		TutorialSeen = "TutorialSeen",
		SwitchBin = "SwitchBin",
		-- อันดับแสดงบนบอร์ด 3D ที่จุดเกิดและใน leaderstats เท่านั้น จึงไม่ต้องมี remote ฝั่ง client
	},
}

return Config
