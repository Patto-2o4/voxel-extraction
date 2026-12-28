-- ReplicatedStorage/Modules/MapConfig
local MapConfig = {
	Seed = 20261224,
	BlockSize = 4,

	-- Kích thước chuẩn bản test GDD (100x100)
	Width = 100,
	Length = 100,
	Height = 12, -- Độ sâu test nhẹ cho Studio/Mobile (sau này tăng lên 40-64)

	Origin = Vector3.new(-200, -48, -200), -- Đưa mặt đất về gần độ cao Y = 0
	BlocksPerBatch = 120, -- Load theo đợt chống đứng máy

	-- Tọa độ Spawn (Trái) & Rút lui / Spawn phụ (Phải)
	SpawnWestX = 12,
	SpawnEastX = 88,

	-- Bán kính bảo vệ không cho đập/đặt block quanh Spawn & Beacon
	ProtectedRadius = 16,

	-- Phân vùng tài nguyên (Kiểu Zero Dam / GDD)
	Zones = {
		OuterGreen = { OreChance = 0.08, RareOre = 4 }, -- Ngoại vi: Than / Quặng thường
		MidYellow  = { OreChance = 0.16, RareOre = 5 }, -- Cánh công nghiệp: Sắt / Vàng
		CoreRed    = { OreChance = 0.25, RareOre = 6 }, -- Lõi giữa (High-Value Zone): Quặng hiếm
	},
}

return MapConfig