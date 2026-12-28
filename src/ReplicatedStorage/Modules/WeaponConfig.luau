-- ReplicatedStorage/Modules/WeaponConfig
-- Bộ vũ khí cơ bản đúng GDD: 3 cận chiến chính (Kiếm, Thương, Trọng kiếm) + 1 Cung phụ
local WeaponConfig = {
	Sword = {
		Id = "Sword",
		Name = "Kiếm",
		Short = "KIEM",
		SlotType = "Melee",
		Damage = 24,
		Range = 9,
		Cooldown = 0.45,
		SkillCooldown = 5.0,
		SkillDamage = 45,
		BladeSize = Vector3.new(0.25, 0.45, 4.2),
		BladeColor = Color3.fromRGB(210, 225, 240),
		GripOffset = CFrame.new(0, -1, -1.8) * CFrame.Angles(math.rad(-90), 0, 0),
		AnimStyle = "Slash",
	},
	Spear = {
		Id = "Spear",
		Name = "Thương",
		Short = "THUONG",
		SlotType = "Melee",
		Damage = 20,
		Range = 12,
		Cooldown = 0.55,
		SkillCooldown = 5.5,
		SkillDamage = 42,
		BladeSize = Vector3.new(0.22, 0.22, 6.2),
		BladeColor = Color3.fromRGB(235, 210, 150),
		GripOffset = CFrame.new(0, -1, -2.2) * CFrame.Angles(math.rad(-90), 0, 0),
		AnimStyle = "Thrust",
	},
	Greatsword = {
		Id = "Greatsword",
		Name = "Trọng Kiếm",
		Short = "TRONG",
		SlotType = "Melee",
		Damage = 38,
		Range = 10,
		Cooldown = 0.85,
		SkillCooldown = 6.5,
		SkillDamage = 65,
		BladeSize = Vector3.new(0.35, 0.85, 5.2),
		BladeColor = Color3.fromRGB(165, 170, 185),
		GripOffset = CFrame.new(0, -1, -2.2) * CFrame.Angles(math.rad(-90), 0, 0),
		AnimStyle = "Heavy",
	},
	Bow = {
		Id = "Bow",
		Name = "Cung",
		Short = "CUNG",
		SlotType = "Ranged",
		Damage = 22,
		Range = 95,
		Cooldown = 0.75,
		SkillCooldown = 6.0,
		SkillDamage = 48,
		BladeSize = Vector3.new(0.2, 3.6, 0.4),
		BladeColor = Color3.fromRGB(160, 110, 65),
		GripOffset = CFrame.new(0, -0.5, -1.0),
		AnimStyle = "Shoot",
	},
}

-- Cặp vũ khí mặc định khi vào game (giống WWM: 1 Chính + 1 Phụ đổi nhanh bằng Q)
WeaponConfig.DefaultPrimary = "Sword"
WeaponConfig.DefaultSecondary = "Spear"
WeaponConfig.DefaultBow = "Bow"

return WeaponConfig