local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local AudioController = {}
local sfxGroup
local ambientGroup
local sfxPool = {}
local ambientSound
local currentZone

local function ensureGroups()
	sfxGroup = SoundService:FindFirstChild("GreenGuardianSfx")
	if not sfxGroup then
		sfxGroup = Instance.new("SoundGroup")
		sfxGroup.Name = "GreenGuardianSfx"
		sfxGroup.Volume = Config.Audio.MasterVolume
		sfxGroup.Parent = SoundService
	end

	ambientGroup = SoundService:FindFirstChild("GreenGuardianAmbient")
	if not ambientGroup then
		ambientGroup = Instance.new("SoundGroup")
		ambientGroup.Name = "GreenGuardianAmbient"
		ambientGroup.Volume = Config.Audio.MasterVolume
		ambientGroup.Parent = SoundService
	end
end

-- สร้าง Sound ล่วงหน้าหนึ่งตัวต่อชนิด แล้วใช้ซ้ำ เพื่อไม่ให้สร้าง instance รัวตอนเก็บขยะถี่ ๆ
local function ensureSfx(kind)
	if sfxPool[kind] then
		return sfxPool[kind]
	end
	local definition = Config.Audio.Sfx[kind]
	if not definition or definition.Id == "" then
		return nil
	end

	local sound = Instance.new("Sound")
	sound.Name = "GG_" .. kind
	sound.SoundId = definition.Id
	sound.Volume = definition.Volume or 0.5
	sound.PlaybackSpeed = definition.Pitch or 1
	sound.SoundGroup = sfxGroup
	sound.Parent = sfxGroup
	sfxPool[kind] = sound
	return sound
end

function AudioController:PlaySfx(kind)
	local sound = ensureSfx(kind)
	if not sound then
		return
	end
	-- ถ้ายังเล่นค้างอยู่ ให้รีสตาร์ตเพื่อให้เสียงตอบสนองทุกครั้งที่เก็บ
	sound.TimePosition = 0
	sound:Play()
end

function AudioController:SetZone(zoneId)
	if zoneId == currentZone then
		return
	end
	currentZone = zoneId

	local definition = Config.Audio.Ambient[zoneId]
	if ambientSound then
		local fading = ambientSound
		ambientSound = nil
		local tween = TweenService:Create(fading, TweenInfo.new(0.8), { Volume = 0 })
		tween:Play()
		tween.Completed:Connect(function()
			fading:Destroy()
		end)
	end

	if not definition or definition.Id == "" then
		return
	end

	local sound = Instance.new("Sound")
	sound.Name = "GG_Ambient_" .. zoneId
	sound.SoundId = definition.Id
	sound.Looped = true
	sound.Volume = 0
	sound.PlaybackSpeed = definition.Pitch or 1
	sound.SoundGroup = ambientGroup
	sound.Parent = ambientGroup
	sound:Play()
	ambientSound = sound
	TweenService:Create(sound, TweenInfo.new(1.2), { Volume = definition.Volume or 0.15 }):Play()
end

local function onFeedback(payload)
	if type(payload) ~= "table" or type(payload.Kind) ~= "string" then
		return
	end
	AudioController:PlaySfx(payload.Kind)
end

local function onState(state)
	if state and state.Zone then
		AudioController:SetZone(state.Zone)
	end
end

function AudioController:Init()
	ensureGroups()

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild(Config.Remotes.Feedback).OnClientEvent:Connect(onFeedback)
	remotes:WaitForChild(Config.Remotes.StateChanged).OnClientEvent:Connect(onState)

	local success, state = pcall(function()
		return remotes:WaitForChild(Config.Remotes.RequestSnapshot):InvokeServer()
	end)
	if success then
		onState(state)
	end

	print("[Audio] SFX and zone ambience ready")
end

function AudioController:SetMuted(muted)
	if sfxGroup then sfxGroup.Volume = muted and 0 or Config.Audio.MasterVolume end
	if ambientGroup then ambientGroup.Volume = muted and 0 or Config.Audio.MasterVolume end
end

return AudioController
