local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local LoadingController = {}
local player = Players.LocalPlayer

local function create(className, properties, parent)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function addCorner(object, radius)
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function buildGui()
	local gui = create("ScreenGui", {
		Name = "GreenGuardianLoading",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 100,
	}, player:WaitForChild("PlayerGui"))

	local shade = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 19, 15),
		BackgroundTransparency = 0.28,
	}, gui)
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(5, 18, 14)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 67, 45)),
		}),
		Rotation = 25,
	}, shade)

	local brand = create("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 56, 1, -54),
		Size = UDim2.fromOffset(570, 185),
		BackgroundTransparency = 1,
	}, shade)
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1, Text = "GREEN GUARDIAN",
		TextColor3 = Color3.fromRGB(228, 255, 238), TextSize = 47, TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
	}, brand)
	create("TextLabel", {
		Position = UDim2.fromOffset(2, 65), Size = UDim2.new(1, 0, 0, 31), BackgroundTransparency = 1,
		Text = "ฟื้นฟูเมือง  •  ปกป้องธรรมชาติ  •  เปลี่ยนโลกไปด้วยกัน",
		TextColor3 = Color3.fromRGB(150, 220, 179), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamMedium,
	}, brand)

	local bar = create("Frame", {
		Position = UDim2.fromOffset(2, 119), Size = UDim2.fromOffset(500, 9),
		BackgroundColor3 = Color3.fromRGB(49, 83, 68),
	}, brand)
	addCorner(bar, 5)
	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(75, 225, 143),
	}, bar)
	addCorner(fill, 5)
	local status = create("TextLabel", {
		Position = UDim2.fromOffset(2, 138), Size = UDim2.new(1, 0, 0, 25), BackgroundTransparency = 1,
		Text = "กำลังเตรียมเมือง...  0%", TextColor3 = Color3.fromRGB(191, 224, 204), TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham,
	}, brand)

	local skip = create("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -38, 1, -38), Size = UDim2.fromOffset(125, 42),
		BackgroundColor3 = Color3.fromRGB(16, 48, 37), BackgroundTransparency = 0.12,
		Text = "ข้าม  ›", TextColor3 = Color3.fromRGB(219, 242, 227), TextSize = 14, Font = Enum.Font.GothamBold,
	}, shade)
	addCorner(skip, 12)

	return gui, shade, fill, status, skip
end

local function restoreCamera(camera)
	camera = camera or Workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

-- ใช้เมื่อ Run() error กลางทาง: คืนกล้องและลบ UI loading ที่ค้างอยู่
function LoadingController:ForceRestore()
	pcall(restoreCamera, nil)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	local gui = playerGui and playerGui:FindFirstChild("GreenGuardianLoading")
	if gui then
		gui:Destroy()
	end
end

function LoadingController:Run()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end

	local gui, shade, fill, status, skipButton = buildGui()
	local world = Workspace:WaitForChild("GreenGuardianWorld", 15)
	local camera = Workspace.CurrentCamera
	local skipped = false
	local preloadDone = false
	local startedAt = os.clock()

	skipButton.Activated:Connect(function()
		skipped = true
	end)

	task.spawn(function()
		if world then
			pcall(function()
				ContentProvider:PreloadAsync(world:GetDescendants())
			end)
		end
		preloadDone = true
	end)

	if world and camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local anchorsFolder = world:FindFirstChild("CinematicAnchors")
		local anchors = anchorsFolder and anchorsFolder:GetChildren() or {}
		table.sort(anchors, function(a, b)
			return a.Name < b.Name
		end)

		if #anchors > 0 then
			camera.CFrame = anchors[1].CFrame
			for index = 2, #anchors do
				if skipped then
					break
				end
				status.Text = string.format("กำลังสำรวจเมือง...  %d%%", math.floor((index - 1) / #anchors * 80))
				TweenService:Create(camera, TweenInfo.new(Config.Loading.CameraTweenSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					CFrame = anchors[index].CFrame,
				}):Play()
				local segmentStarted = os.clock()
				while os.clock() - segmentStarted < Config.Loading.CameraTweenSeconds and not skipped do
					local progress = math.clamp((os.clock() - startedAt) / Config.Loading.MinimumSeconds, 0, 0.92)
					fill.Size = UDim2.fromScale(progress, 1)
					task.wait()
				end
			end
		end
	end

	while not skipped and (os.clock() - startedAt < Config.Loading.MinimumSeconds or not preloadDone) do
		local progress = math.clamp((os.clock() - startedAt) / Config.Loading.MinimumSeconds, 0, preloadDone and 1 or 0.94)
		fill.Size = UDim2.fromScale(progress, 1)
		status.Text = string.format("กำลังเตรียมภารกิจ...  %d%%", math.floor(progress * 100))
		if os.clock() - startedAt > 12 then
			break
		end
		task.wait()
	end

	fill.Size = UDim2.fromScale(1, 1)
	status.Text = "พร้อมปกป้องโลก!  100%"
	task.wait(skipped and 0.05 or 0.35)
	restoreCamera(camera)

	local fade = TweenService:Create(shade, TweenInfo.new(0.65), { BackgroundTransparency = 1 })
	for _, descendant in ipairs(shade:GetDescendants()) do
		if descendant:IsA("TextLabel") or descendant:IsA("TextButton") then
			TweenService:Create(descendant, TweenInfo.new(0.45), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		elseif descendant:IsA("Frame") then
			TweenService:Create(descendant, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
		end
	end
	fade:Play()
	fade.Completed:Wait()
	gui:Destroy()
end

return LoadingController
