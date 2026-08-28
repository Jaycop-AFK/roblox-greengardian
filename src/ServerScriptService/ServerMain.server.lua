local Services = script.Parent.Services

local BootstrapService = require(Services.BootstrapService)
local RemoteService = require(Services.RemoteService)
local SaveDataService = require(Services.SaveDataService)
local PlayerDataService = require(Services.PlayerDataService)
local InventoryService = require(Services.InventoryService)
local SortingService = require(Services.SortingService)
local TrashService = require(Services.TrashService)
local MissionService = require(Services.Future.MissionService)
local ZoneService = require(Services.Future.ZoneService)
local RecyclingService = require(Services.Future.RecyclingService)
local StoryService = require(Services.Future.StoryService)
local EventService = require(Services.Future.EventService)
local ShopService = require(Services.Future.ShopService)
local AdminCommandService = require(Services.Future.AdminCommandService)
local ProgressionService = require(Services.Future.ProgressionService)
local LeaderboardService = require(Services.Future.LeaderboardService)
local CosmeticService = require(Services.Future.CosmeticService)
local PetService = require(Services.Future.PetService)

print("[Green Guardian] Server booting...")

RemoteService:Init()
BootstrapService:Init()
SaveDataService:Init()

PlayerDataService:Init({
	RemoteService = RemoteService,
	SaveDataService = SaveDataService,
})

ProgressionService:Init({
	PlayerDataService = PlayerDataService,
})

InventoryService:Init({
	PlayerDataService = PlayerDataService,
})

MissionService:Init({
	PlayerDataService = PlayerDataService,
})

EventService:Init({
	RemoteService = RemoteService,
	PlayerDataService = PlayerDataService,
	TrashService = TrashService,
})

SortingService:Init({
	RemoteService = RemoteService,
})

TrashService:Init({
	InventoryService = InventoryService,
	PlayerDataService = PlayerDataService,
	MissionService = MissionService,
	EventService = EventService,
	ProgressionService = ProgressionService,
	SortingService = SortingService,
})

ZoneService:Init({
	PlayerDataService = PlayerDataService,
	ProgressionService = ProgressionService,
})

RecyclingService:Init({
	InventoryService = InventoryService,
	PlayerDataService = PlayerDataService,
	MissionService = MissionService,
	ProgressionService = ProgressionService,
})

StoryService:Init({
	RemoteService = RemoteService,
	PlayerDataService = PlayerDataService,
})

ShopService:Init({
	RemoteService = RemoteService,
	PlayerDataService = PlayerDataService,
})

CosmeticService:Init({
	RemoteService = RemoteService,
	PlayerDataService = PlayerDataService,
})

PetService:Init({
	PlayerDataService = PlayerDataService,
	TrashService = TrashService,
})

LeaderboardService:Init({
	PlayerDataService = PlayerDataService,
})

AdminCommandService:Init({
	PlayerDataService = PlayerDataService,
	EventService = EventService,
})

print("[Green Guardian] Phase 12 ready")
