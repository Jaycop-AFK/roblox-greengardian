local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controllers = ReplicatedStorage:WaitForChild("ClientControllers")

local HUDController = require(Controllers.HUDController)
local LoadingController = require(Controllers.LoadingController)
local StoryController = require(Controllers.StoryController)
local ShopController = require(Controllers.ShopController)
local ProgressionController = require(Controllers.ProgressionController)
local CosmeticController = require(Controllers.CosmeticController)
local AudioController = require(Controllers.AudioController)
local FeedbackController = require(Controllers.FeedbackController)
local HelpController = require(Controllers.HelpController)
local SortingController = require(Controllers.SortingController)

print("[Green Guardian] Client booting...")

HUDController:Init()
StoryController:Init()
ShopController:Init()
CosmeticController:Init()
AudioController:Init()
FeedbackController:Init()
SortingController:Init()
HUDController:SetVisible(false)
StoryController:SetVisible(false)
FeedbackController:SetVisible(false)

-- ถ้า cinematic พังกลางทาง ต้องคืน HUD และกล้องให้ผู้เล่นเสมอ ไม่ปล่อยให้จอค้าง
local loadingOk, loadingError = pcall(function()
	LoadingController:Run()
end)
if not loadingOk then
	warn("[Green Guardian] Loading sequence failed:", loadingError)
	LoadingController:ForceRestore()
end

HUDController:SetVisible(true)
StoryController:SetVisible(true)
FeedbackController:SetVisible(true)
ProgressionController:Init()
-- คู่มือต้องมาหลัง loading เพราะมันเด้งเองสำหรับผู้เล่นใหม่ ไม่ควรโผล่ทับ cinematic
HelpController:Init()

print("[Green Guardian] Client ready")
