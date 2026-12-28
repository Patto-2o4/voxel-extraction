-- ReplicatedStorage/Modules/ToolConfig
-- Khai báo công cụ cơ bản kiểu Minecraft (ô 1-4 trên Hotbar)
local ToolConfig = {
	[1] = {
		Id = "Pickaxe",
		Name = "Cúp Sắt",
		Short = "CUP",
		Color = Color3.fromRGB(160, 210, 255),
		Speed = 3.0, -- Tốc độ cơ bản khi đào đúng loại
		Effective = { [3] = true, [4] = true, [5] = true, [6] = true, [8] = true }, -- Đá, Than, Sắt, Vàng, Bê tông
	},
	[2] = {
		Id = "Shovel",
		Name = "Xẻng Sắt",
		Short = "XENG",
		Color = Color3.fromRGB(220, 190, 120),
		Speed = 3.2,
		Effective = { [1] = true, [2] = true }, -- Cỏ, Đất
	},
	[3] = {
		Id = "Axe",
		Name = "Rìu Sắt",
		Short = "RIU",
		Color = Color3.fromRGB(200, 130, 80),
		Speed = 2.6,
		Effective = { [7] = true }, -- Gỗ (nếu có)
	},
	[4] = {
		Id = "Sword",
		Name = "Kiếm Sắt",
		Short = "KIEM",
		Color = Color3.fromRGB(255, 110, 110),
		Speed = 1.0, -- Không chuyên đào
		Effective = {},
	},
}

-- Hàm tính thời gian cần giữ chuột để vỡ 1 block (giây)
function ToolConfig.GetBreakTime(toolSlot, blockTypeId, blockHardness)
	local baseTime = (blockHardness or 2) * 0.45 -- Tay không
	local tool = ToolConfig[toolSlot]
	if not tool then
		return baseTime
	end

	if tool.Effective[blockTypeId] then
		return math.max(0.25, baseTime / tool.Speed)
	end
	return math.max(0.5, baseTime / 1.1)
end

return ToolConfig