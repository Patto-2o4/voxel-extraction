-- StarterPlayerScripts/CameraController
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CameraController = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local isFirstPerson = false
local autoFirstPerson = false
local mouseUnlocked = false
local WALL_THRESHOLD = 3.5 -- Nếu tường cách đầu < 3.5 stud thì tự chuyển góc nhìn 1

local function applyCameraMode()
	if mouseUnlocked then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end

	if isFirstPerson or autoFirstPerson then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 8
		player.CameraMaxZoomDistance = 16
	end
end

function CameraController.ToggleMode()
	isFirstPerson = not isFirstPerson
	applyCameraMode()
end

function CameraController.Init()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	-- Phím V: Đổi góc nhìn 1 ↔ 3 | Alt trái: Tạm thả/khóa chuột
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.V then
			CameraController.ToggleMode()
		elseif input.KeyCode == Enum.KeyCode.LeftAlt then
			mouseUnlocked = true
			applyCameraMode()
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftAlt then
			mouseUnlocked = false
			applyCameraMode()
		end
	end)

	-- Dynamic Camera: Tự đổi góc nhìn thứ 1 khi lùi sát tường
	RunService.RenderStepped:Connect(function()
		local char = player.Character
		if not char then return end
		local head = char:FindFirstChild("Head")
		if not head then return end

		if not isFirstPerson then
			params.FilterDescendantsInstances = { char }
			local backDir = -camera.CFrame.LookVector
			local hit = workspace:Raycast(head.Position, backDir * WALL_THRESHOLD, params)
			local shouldAuto = (hit ~= nil)
			if shouldAuto ~= autoFirstPerson then
				autoFirstPerson = shouldAuto
				applyCameraMode()
			end
		end
	end)

	applyCameraMode()
end

return CameraController