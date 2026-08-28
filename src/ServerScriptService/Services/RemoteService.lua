local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local RemoteService = {}
local remotesFolder

local function ensure(name, className)
	local existing = remotesFolder:FindFirstChild(name)
	if existing and existing.ClassName ~= className then
		existing:Destroy()
		existing = nil
	end

	if not existing then
		existing = Instance.new(className)
		existing.Name = name
		existing.Parent = remotesFolder
	end

	return existing
end

function RemoteService:Init()
	remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = ReplicatedStorage
	end

	ensure(Config.Remotes.StateChanged, "RemoteEvent")
	ensure(Config.Remotes.Notice, "RemoteEvent")
	ensure(Config.Remotes.RequestSnapshot, "RemoteFunction")
	ensure(Config.Remotes.Dialogue, "RemoteEvent")
	ensure(Config.Remotes.DialogueAction, "RemoteEvent")
	ensure(Config.Remotes.WorldEvent, "RemoteEvent")
	ensure(Config.Remotes.ShopOpen, "RemoteEvent")
	ensure(Config.Remotes.ShopPurchase, "RemoteFunction")
	ensure(Config.Remotes.CosmeticOpen, "RemoteEvent")
	ensure(Config.Remotes.CosmeticAction, "RemoteFunction")
	ensure(Config.Remotes.Feedback, "RemoteEvent")
	ensure(Config.Remotes.TutorialSeen, "RemoteEvent")
	ensure(Config.Remotes.SwitchBin, "RemoteEvent")
end

function RemoteService:Get(name)
	assert(remotesFolder, "RemoteService must be initialized first")
	return remotesFolder:WaitForChild(name)
end

return RemoteService
