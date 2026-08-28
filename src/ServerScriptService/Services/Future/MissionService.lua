local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local MissionService = {}
local PlayerDataService

local function findMissionIndex(id)
	for index, mission in ipairs(Config.Missions) do
		if mission.Id == id then return index end
	end
	return nil
end

function MissionService:AddProgress(player, kind, amount, zoneId)
	local profile = PlayerDataService:GetProfile(player)
	if not profile or not profile.Mission or profile.Mission.Completed then return end
	local index = findMissionIndex(profile.Mission.Id)
	local definition = index and Config.Missions[index]
	if not definition or definition.Kind ~= kind then return end
	if definition.Zone and definition.Zone ~= zoneId then return end

	local completedName
	local rewardCoins = 0
	local rewardEco = 0
	PlayerDataService:Update(player, function(current)
		local mission = current.Mission
		mission.Progress = math.min((mission.Progress or 0) + amount, definition.Goal)
		if mission.Progress < definition.Goal or mission.Completed then return end

		mission.Completed = true
		current.CompletedMissions[definition.Id] = true
		current.Coins += definition.RewardCoins
		current.EcoPoints += definition.RewardEco
		completedName = definition.Text
		rewardCoins = definition.RewardCoins
		rewardEco = definition.RewardEco

		local nextMission = Config.Missions[index + 1]
		if nextMission then
			current.Mission = {
				Id = nextMission.Id,
				Text = nextMission.Text,
				Progress = 0,
				Goal = nextMission.Goal,
				Completed = false,
			}
		end
	end)

	if completedName then
		PlayerDataService:Notify(player, string.format("ภารกิจสำเร็จ! +%d Coins +%d Eco", rewardCoins, rewardEco), "Success")
		PlayerDataService:Feedback(player, { Kind = "Mission", Eco = rewardEco, Coins = rewardCoins, Text = completedName })
		print(string.format("[Mission] %s completed %s", player.Name, definition.Id))
	end
end

function MissionService:RecordTrash(player, zoneId)
	self:AddProgress(player, "Collect", 1, zoneId)
end

function MissionService:RecordRecycle(player, amount)
	self:AddProgress(player, "Recycle", amount)
end

function MissionService:Init(dependencies)
	PlayerDataService = dependencies.PlayerDataService
	print("[Mission] Phase 2 mission progression ready")
end

return MissionService
