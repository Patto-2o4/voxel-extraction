-- StarterPlayerScripts/WWMCombatUI
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponConfig = require(ReplicatedStorage.Modules.WeaponConfig)
local combatEvent = ReplicatedStorage:WaitForChild("CombatActionEvent")

local WWMCombatUI = {}
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local primaryCard, secondaryCard
local skillCdLabel

local function createSkillBox(parent, size, pos, keyText, nameText)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	f.BackgroundTransparency = 0.25
	f.BorderSizePixel = 0
	f.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(215, 190, 125) -- Viền vàng cổ phong kiểu WWM
	stroke.Thickness = 2
	stroke.Parent = f

	local keyLbl = Instance.new("TextLabel")
	keyLbl.Size = UDim2.new(1, -6, 0, 16)
	keyLbl.Position = UDim2.new(0, 4, 0, 2)
	keyLbl.BackgroundTransparency = 1
	keyLbl.Text = keyText
	keyLbl.TextColor3 = Color3.fromRGB(255, 220, 130)
	keyLbl.TextXAlignment = Enum.TextXAlignment.Left
	keyLbl.Font = Enum.Font.Code
	keyLbl.TextSize = 12
	keyLbl.Parent = f

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "WeaponName"
	nameLbl.Size = UDim2.new(1, -6, 1, -20)
	nameLbl.Position = UDim2.new(0, 3, 0, 18)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = nameText
	nameLbl.TextColor3 = Color3.new(1, 1, 1)
	nameLbl.Font = Enum.Font.Code
	nameLbl.TextScaled = true
	nameLbl.Parent = f

	return f, stroke
end

function WWMCombatUI.Init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "WWMCombatHUD"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	-- Cụm điều khiển góc phải dưới giống WWM
	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 260, 0, 130)
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, -20, 1, -20)
	panel.BackgroundTransparency = 1
	panel.Parent = gui

	local pStroke, sStroke
	primaryCard, pStroke = createSkillBox(panel, UDim2.new(0, 74, 0, 74), UDim2.new(1, -74, 1, -74), "[CHINH]", "KIEM")
	secondaryCard, sStroke = createSkillBox(panel, UDim2.new(0, 56, 0, 56), UDim2.new(1, -138, 1, -56), "[Q] PHU", "THUONG")

	local skillCard = createSkillBox(panel, UDim2.new(0, 56, 0, 56), UDim2.new(1, -202, 1, -56), "[F]", "SKILL")
	skillCdLabel = skillCard:FindFirstChild("WeaponName")

	local blockCard = createSkillBox(panel, UDim2.new(0, 56, 0, 42), UDim2.new(1, -74, 0, 0), "[RMB]", "DO/PARRY")

	-- Đồng bộ tên vũ khí Chính / Phụ & làm sáng ô đang cầm
	local function refreshWeapons()
		local pId = player:GetAttribute("PrimaryWeaponId") or WeaponConfig.DefaultPrimary
		local sId = player:GetAttribute("SecondaryWeaponId") or WeaponConfig.DefaultSecondary
		local slot = player:GetAttribute("ActiveWeaponSlot") or "Primary"

		if WeaponConfig[pId] then
			primaryCard.WeaponName.Text = WeaponConfig[pId].Short
		end
		if WeaponConfig[sId] then
			secondaryCard.WeaponName.Text = WeaponConfig[sId].Short
		end

		pStroke.Thickness = (slot == "Primary") and 3 or 1
		sStroke.Thickness = (slot == "Secondary") and 3 or 1
		pStroke.Color = (slot == "Primary") and Color3.fromRGB(255, 215, 95) or Color3.fromRGB(120, 120, 120)
		sStroke.Color = (slot == "Secondary") and Color3.fromRGB(255, 215, 95) or Color3.fromRGB(120, 120, 120)
	end

	player:GetAttributeChangedSignal("ActiveWeaponSlot"):Connect(refreshWeapons)
	player:GetAttributeChangedSignal("PrimaryWeaponId"):Connect(refreshWeapons)
	player:GetAttributeChangedSignal("SecondaryWeaponId"):Connect(refreshWeapons)
	refreshWeapons()

	-- Chỉ hiển thị nổi bật khi bật BattleMode [R]
	local function updateVisibility()
		local inBattle = player:GetAttribute("BattleMode") == true
		panel.Visible = inBattle
	end
	player:GetAttributeChangedSignal("BattleMode"):Connect(updateVisibility)
	updateVisibility()

	-- Kết nối phím chiến đấu lên CombatSystem (Server)
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.Q then
			combatEvent:FireServer("Swap")
		elseif input.KeyCode == Enum.KeyCode.F then
			combatEvent:FireServer("Skill")
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			combatEvent:FireServer("Attack")
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			combatEvent:FireServer("BlockStart")
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			combatEvent:FireServer("BlockEnd")
		end
	end)

	-- Hiển thị đếm ngược hồi chiêu Skill [F]
	combatEvent.OnClientEvent:Connect(function(msgType, name, duration)
		if msgType == "Cooldown" and name == "Skill" and skillCdLabel then
			task.spawn(function()
				local left = math.ceil(duration)
				while left > 0 do
					skillCdLabel.Text = tostring(left) .. "s"
					task.wait(1)
					left -= 1
				end
				skillCdLabel.Text = "SKILL"
			end)
		end
	end)
end

return WWMCombatUI