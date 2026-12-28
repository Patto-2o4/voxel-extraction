-- ReplicatedStorage/Modules/BlockConfig
-- Chỉnh sửa độ cứng, màu sắc, giá trị và tỉ lệ rơi đồ TẠI ĐÂY để cân bằng sau
local BlockConfig = {
	[0] = { Name = "Không khí", Hardness = 0, Solid = false },
	[1] = { Name = "Cỏ", Hardness = 1, Color = Color3.fromRGB(95, 155, 70), Material = Enum.Material.Grass, Drop = "Cỏ", Value = 1 },
	[2] = { Name = "Đất", Hardness = 1, Color = Color3.fromRGB(120, 85, 55), Material = Enum.Material.Ground, Drop = "Đất", Value = 1 },
	[3] = { Name = "Đá", Hardness = 2, Color = Color3.fromRGB(125, 125, 125), Material = Enum.Material.Slate, Drop = "Đá", Value = 3 },
	[4] = { Name = "Gỗ", Hardness = 1.5, Color = Color3.fromRGB(135, 90, 45), Material = Enum.Material.Wood, Drop = "Gỗ", Value = 2 },
	[5] = { Name = "Quặng Sắt", Hardness = 3, Color = Color3.fromRGB(190, 150, 120), Material = Enum.Material.CorrodedMetal, Drop = "Sắt", Value = 12 },
	[6] = { Name = "Quặng Vàng", Hardness = 4, Color = Color3.fromRGB(255, 200, 45), Material = Enum.Material.Metal, Drop = "Vàng", Value = 35 },
	[7] = { Name = "Tinh Thể Lõi", Hardness = 5, Color = Color3.fromRGB(255, 65, 95), Material = Enum.Material.Neon, Drop = "Lõi Đỏ", Value = 120 },
	[8] = { Name = "Bê Tông", Hardness = 6, Color = Color3.fromRGB(70, 72, 78), Material = Enum.Material.Concrete, Drop = "Bê Tông", Value = 5 },
	[9] = { Name = "Đá Đáy", Hardness = 9999, Color = Color3.fromRGB(30, 30, 35), Material = Enum.Material.Basalt, Unbreakable = true },
}

return BlockConfig