-- StarterPlayerScripts/MiningController
-- Giữ chuột trái (LMB) để đập block từ từ + Thanh loading tiến độ + Viền chọn block kiểu Minecraft
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ToolConfig = require(ReplicatedStorage.Modules.ToolConfig)

local MiningController = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

local mineEvent = ReplicatedStorage:WaitForChild("MineBlockEvent")

local MAX_RANGE = 24
local isHoldingLMB = false
local selectedSlot = 1
local currentTarget = nil
local breakProgress = 0
local breakDuration = 1

local selectionBox
local progressBg
local progressFill

local function createHUDElements()
	-- Viền đen vuông bao quanh block đang ngắm (giống Minecraft)
	selectionBox = Instance.new("SelectionBox")
	selectionBox.Color3 = Color3.fromRGB(0, 0, 0)
	selectionBox.LineThickness = 0.04
	selectionBox.Parent = workspace

	-- Thanh loading tiến độ đập block (nằm ngay dưới tâm ngắm +)
	local gui = playerGui:WaitForChild("MinecraftHUD", 5)
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = "MiningProgressGui"
		gui.ResetOnSpawn = false
		gui.Parent = playerGui
	end

	progressBg = Instance.new("Frame")
	progressBg.Name = "MiningProgressBar"
	progressBg.Size = UDim2.new(0, 120, 0, 10)
	progressBg.AnchorPoint = Vector2.new(0.5, 0)
	progressBg.Position = UDim2.new(0.5, 0, 0.5, 22)
	progressBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	progressBg.BorderSizePixel = 2
	progressBg.BorderColor3 = Color3.fromRGB(255, 255, 255)
	progressBg.Visible = false
	progressBg.Parent = gui

	progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.new(0, 0, 1, 0)
	progressFill.BackgroundColor3 = Color3.fromRGB(85, 255, 85)
	progressFill.BorderSizePixel = 0
	progressFill.Parent = progressBg
end

-- Gắn tên công cụ (CUP / XENG / RIU / KIEM) lên 4 ô đầu của Hotbar
local function paintToolHotbar()
	local gui = playerGui:WaitForChild("MinecraftHUD", 5)
	if not gui then return end
	-- Tìm frame hotbar (chứa 9 ô ở đáy màn hình)
	for _, child in ipairs(gui:GetChildren()) do
		if child:IsA("Frame") and #child:GetChildren() == 9 then
			for i = 1, 4 do
				local tool = ToolConfig[i]
				local slotFrame = child:GetChildren()[i]
				if tool and slotFrame then
					local nameLbl = slotFrame:FindFirstChild("ItemName")
					if nameLbl then
						nameLbl.Text = tool.Short
						nameLbl.TextColor3 = tool.Color
					end
				end
			end
			break
		end
	end
end

local function raycastTargetBlock()
	local char = player.Character
	if not char then return nil end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }

	local unitRay = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local result = workspace:Raycast(unitRay.Origin, unitRay.Direction * MAX_RANGE, params)
	if result and result.Instance and result.Instance:GetAttribute("IsVoxelBlock") == true then
		return result.Instance
	end
	return nil
end

function MiningController.Init()
	createHUDElements()
	task.defer(paintToolHotbar)

	-- Theo dõi ô công cụ đang chọn (1-9)
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			isHoldingLMB = true
		elseif input.KeyCode.Value >= Enum.KeyCode.One.Value and input.KeyCode.Value <= Enum.KeyCode.Nine.Value then
			selectedSlot = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			isHoldingLMB = false
			breakProgress = 0
			if progressBg then progressBg.Visible = false end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		-- Đang bật BattleMode [R] hoặc đang mở chuột tự do (Balo [B] / Alt) thì dừng đập
		local inBattle = player:GetAttribute("BattleMode") == true
		local mouseFree = (UserInputService.MouseBehavior == Enum.MouseBehavior.Default)

		if inBattle or mouseFree then
			selectionBox.Adornee = nil
			progressBg.Visible = false
			breakProgress = 0
			currentTarget = nil
			return
		end

		local target = raycastTargetBlock()
		selectionBox.Adornee = target

		if not isHoldingLMB or not target or target:GetAttribute("Unbreakable") == true then
			currentTarget = nil
			breakProgress = 0
			progressBg.Visible = false
			return
		end

		-- Đổi sang block khác thì reset thanh tiến độ
		if target ~= currentTarget then
			currentTarget = target
			breakProgress = 0
			local bType = target:GetAttribute("BlockType")
			local hardness = target:GetAttribute("Hardness") or 2
			breakDuration = ToolConfig.GetBreakTime(selectedSlot, bType, hardness)
		end

		breakProgress += dt
		local ratio = math.clamp(breakProgress / breakDuration, 0, 1)

		progressBg.Visible = true
		progressFill.Size = UDim2.new(ratio, 0, 1, 0)
		-- Đổi màu thanh tiến độ: Xanh -> Vàng -> Đỏ khi sắp vỡ
		if ratio < 0.5 then
			progressFill.BackgroundColor3 = Color3.fromRGB(85, 255, 85)
		elseif ratio < 0.85 then
			progressFill.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
		else
			progressFill.BackgroundColor3 = Color3.fromRGB(255, 85, 85)
		end

		-- Đầy 100% -> Gửi lệnh đập vỡ lên Server (block tự chui vào Balo [B])
		if breakProgress >= breakDuration then
			mineEvent:FireServer(target)
			currentTarget = nil
			breakProgress = 0
			progressBg.Visible = false
		end
	end)
end

return MiningController