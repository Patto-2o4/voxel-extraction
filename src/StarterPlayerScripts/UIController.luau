-- StarterPlayerScripts/UIController
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIController = {}
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Cấu hình màu sắc chuẩn Minecraft
local COLOR_BG       = Color3.fromRGB(198, 198, 198) -- Xám nền Inventory
local COLOR_SLOT     = Color3.fromRGB(139, 139, 139) -- Xám ô chứa đồ
local COLOR_BORDER_D = Color3.fromRGB(55, 55, 55)    -- Viền tối (trên/trái)
local COLOR_BORDER_L = Color3.fromRGB(255, 255, 255) -- Viền sáng (dưới/phải)
local COLOR_TEXT     = Color3.fromRGB(64, 64, 64)
local COLOR_HOTBAR   = Color3.fromRGB(40, 40, 40)

local screenGui
local backpackFrame
local slotFrames = {}
local hotbarSlots = {}
local selectedSlot = 1
local isBackpackOpen = false
local healthFill
local modeLabel
local valueLabel

-- Hàm tạo 1 ô vuông kiểu Minecraft (tắt bo góc, viền cứng)
local function createMCSlot(parent, size, pos, isHotbar)
	local slot = Instance.new("Frame")
	slot.Size = size
	slot.Position = pos
	slot.BackgroundColor3 = isHotbar and COLOR_HOTBAR or COLOR_SLOT
	slot.BackgroundTransparency = isHotbar and 0.35 or 0
	slot.BorderSizePixel = 0
	slot.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Color = isHotbar and COLOR_BORDER_D or COLOR_BORDER_D
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = slot

	local label = Instance.new("TextLabel")
	label.Name = "ItemName"
	label.Size = UDim2.new(1, -4, 0.7, 0)
	label.Position = UDim2.new(0, 2, 0, 2)
	label.BackgroundTransparency = 1
	label.Text = ""
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.Code
	label.TextScaled = true
	label.Parent = slot

	local count = Instance.new("TextLabel")
	count.Name = "ItemCount"
	count.Size = UDim2.new(1, -4, 0.3, 0)
	count.Position = UDim2.new(0, 0, 0.68, 0)
	count.BackgroundTransparency = 1
	count.Text = ""
	count.TextColor3 = Color3.fromRGB(255, 255, 85)
	count.TextStrokeTransparency = 0.1
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.Font = Enum.Font.Code
	count.TextSize = 14
	count.Parent = slot

	return slot
end

-- Cập nhật hiển thị ô chọn trên Hotbar (1-9)
local function updateHotbarSelection()
	for i, slot in ipairs(hotbarSlots) do
		local stroke = slot:FindFirstChildOfClass("UIStroke")
		if stroke then
			if i == selectedSlot then
				stroke.Color = COLOR_BORDER_L
				stroke.Thickness = 3
			else
				stroke.Color = COLOR_BORDER_D
				stroke.Thickness = 2
			end
		end
	end
end

-- Mở / Đóng Balo bằng phím B
local function toggleBackpack()
	isBackpackOpen = not isBackpackOpen
	backpackFrame.Visible = isBackpackOpen

	if isBackpackOpen then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
end

-- Cập nhật số lượng vật phẩm từ Server (InventorySystem)
local function updateInventoryUI(itemsTable, totalValue)
	if valueLabel then
		valueLabel.Text = "LOOT: $" .. tostring(totalValue or 0)
	end

	-- Xóa cũ
	for _, s in ipairs(slotFrames) do
		s.ItemName.Text = ""
		s.ItemCount.Text = ""
	end

	-- Đổ dữ liệu mới vào lưới 27 ô
	local idx = 1
	if type(itemsTable) == "table" then
		for name, amount in pairs(itemsTable) do
			if idx <= #slotFrames then
				slotFrames[idx].ItemName.Text = name
				slotFrames[idx].ItemCount.Text = "x" .. tostring(amount)
				idx += 1
			end
		end
	end
end

function UIController.Init()
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MinecraftHUD"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	-- 1. Thanh Máu & Trạng thái [R] nằm ngay trên Hotbar
	local statusBar = Instance.new("Frame")
	statusBar.Size = UDim2.new(0, 456, 0, 26)
	statusBar.AnchorPoint = Vector2.new(0.5, 1)
	statusBar.Position = UDim2.new(0.5, 0, 1, -68)
	statusBar.BackgroundTransparency = 1
	statusBar.Parent = screenGui

	-- Nền thanh máu (góc trái trên hotbar)
	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(0, 180, 0, 18)
	hpBg.Position = UDim2.new(0, 0, 0, 4)
	hpBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	hpBg.BorderSizePixel = 2
	hpBg.BorderColor3 = Color3.new(0, 0, 0)
	hpBg.Parent = statusBar

	healthFill = Instance.new("Frame")
	healthFill.Size = UDim2.new(1, 0, 1, 0)
	healthFill.BackgroundColor3 = Color3.fromRGB(220, 45, 45)
	healthFill.BorderSizePixel = 0
	healthFill.Parent = hpBg

	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.Text = "HP"
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.Font = Enum.Font.Code
	hpText.TextSize = 12
	hpText.TextStrokeTransparency = 0.2
	hpText.Parent = hpBg

	-- Trạng thái Chế độ [R] (giữa trên hotbar)
	modeLabel = Instance.new("TextLabel")
	modeLabel.Size = UDim2.new(0, 150, 0, 22)
	modeLabel.Position = UDim2.new(0.5, -75, 0, 2)
	modeLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	modeLabel.BackgroundTransparency = 0.35
	modeLabel.BorderSizePixel = 1
	modeLabel.BorderColor3 = COLOR_BORDER_L
	modeLabel.Text = "[R] KHAI THAC"
	modeLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
	modeLabel.Font = Enum.Font.Code
	modeLabel.TextSize = 13
	modeLabel.Parent = statusBar

	-- Tổng giá trị Loot (góc phải trên hotbar)
	valueLabel = Instance.new("TextLabel")
	valueLabel.Size = UDim2.new(0, 110, 0, 22)
	valueLabel.Position = UDim2.new(1, -110, 0, 2)
	valueLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	valueLabel.BackgroundTransparency = 0.35
	valueLabel.BorderSizePixel = 0
	valueLabel.Text = "LOOT: $0"
	valueLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
	valueLabel.Font = Enum.Font.Code
	valueLabel.TextSize = 13
	valueLabel.Parent = statusBar

	-- 2. Thanh Hotbar 9 ô (giữa dưới màn hình kiểu Minecraft)
	local hotbar = Instance.new("Frame")
	hotbar.Size = UDim2.new(0, 456, 0, 52)
	hotbar.AnchorPoint = Vector2.new(0.5, 1)
	hotbar.Position = UDim2.new(0.5, 0, 1, -10)
	hotbar.BackgroundTransparency = 1
	hotbar.Parent = screenGui

	for i = 1, 9 do
		local slot = createMCSlot(hotbar, UDim2.new(0, 48, 0, 48), UDim2.new(0, (i - 1) * 51, 0, 2), true)
		hotbarSlots[i] = slot
	end
	updateHotbarSelection()

	-- 3. Bảng Balo / Inventory (mở bằng phím B)
	backpackFrame = Instance.new("Frame")
	backpackFrame.Name = "BackpackWindow"
	backpackFrame.Size = UDim2.new(0, 490, 0, 260)
	backpackFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	backpackFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	backpackFrame.BackgroundColor3 = COLOR_BG
	backpackFrame.BorderSizePixel = 0
	backpackFrame.Visible = false
	backpackFrame.Parent = screenGui

	local bpStroke = Instance.new("UIStroke")
	bpStroke.Color = COLOR_BORDER_D
	bpStroke.Thickness = 3
	bpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bpStroke.Parent = backpackFrame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 30)
	title.Position = UDim2.new(0, 14, 0, 6)
	title.BackgroundTransparency = 1
	title.Text = "BALO [B] - DONG / MO"
	title.TextColor3 = COLOR_TEXT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.Code
	title.TextSize = 16
	title.Parent = backpackFrame

	-- Lưới 27 ô Balo (9 cột x 3 hàng chuẩn Minecraft)
	local gridFrame = Instance.new("Frame")
	gridFrame.Size = UDim2.new(0, 464, 0, 160)
	gridFrame.Position = UDim2.new(0, 13, 0, 42)
	gridFrame.BackgroundTransparency = 1
	gridFrame.Parent = backpackFrame

	local idx = 1
	for row = 0, 2 do
		for col = 0, 8 do
			local slot = createMCSlot(gridFrame, UDim2.new(0, 48, 0, 48), UDim2.new(0, col * 52, 0, row * 52), false)
			slotFrames[idx] = slot
			idx += 1
		end
	end

	-- Gợi ý nhỏ phía dưới bảng
	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, -20, 0, 24)
	hint.Position = UDim2.new(0, 14, 1, -30)
	hint.BackgroundTransparency = 1
	hint.Text = "Bam [B] de dong balo | [1-9] doi o Hotbar | [R] doi che do"
	hint.TextColor3 = COLOR_TEXT
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Font = Enum.Font.Code
	hint.TextSize = 13
	hint.Parent = backpackFrame

	-- 4. Tâm ngắm (+) giữa màn hình kiểu Minecraft
	local cross = Instance.new("TextLabel")
	cross.Size = UDim2.new(0, 24, 0, 24)
	cross.AnchorPoint = Vector2.new(0.5, 0.5)
	cross.Position = UDim2.new(0.5, 0, 0.5, 0)
	cross.BackgroundTransparency = 1
	cross.Text = "+"
	cross.TextColor3 = Color3.new(1, 1, 1)
	cross.TextStrokeTransparency = 0.2
	cross.Font = Enum.Font.Code
	cross.TextSize = 22
	cross.Parent = screenGui

	-- 5. Bắt phím B (Mở Balo) & phím 1-9 (Chọn Hotbar)
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.B then
			toggleBackpack()
		elseif input.KeyCode.Value >= Enum.KeyCode.One.Value and input.KeyCode.Value <= Enum.KeyCode.Nine.Value then
			selectedSlot = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
			updateHotbarSelection()
		end
	end)

	-- 6. Cập nhật thanh máu theo nhân vật
	local function hookChar(char)
		local hum = char:WaitForChild("Humanoid")
		hum.HealthChanged:Connect(function(hp)
			local ratio = math.clamp(hp / hum.MaxHealth, 0, 1)
			healthFill.Size = UDim2.new(ratio, 0, 1, 0)
		end)
	end
	if player.Character then hookChar(player.Character) end
	player.CharacterAdded:Connect(hookChar)

	-- 7. Cập nhật trạng thái [R] (BattleMode)
	player:GetAttributeChangedSignal("BattleMode"):Connect(function()
		local isBattle = player:GetAttribute("BattleMode") == true
		if isBattle then
			modeLabel.Text = "[R] CHIEN DAU"
			modeLabel.TextColor3 = Color3.fromRGB(255, 85, 85)
		else
			modeLabel.Text = "[R] KHAI THAC"
			modeLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
		end
	end)

	-- 8. Lắng nghe sự kiện cập nhật Balo từ Server (nếu RemoteEvent tồn tại)
	local invEvent = ReplicatedStorage:FindFirstChild("InventoryUpdated")
	if invEvent and invEvent:IsA("RemoteEvent") then
		invEvent.OnClientEvent:Connect(updateInventoryUI)
	end
end

return UIController