-- ServerScriptService/ServerMain
-- Điểm khởi chạy toàn bộ các hệ thống phía Server
local Systems = script.Parent:WaitForChild("Systems")

local InventorySystem = require(Systems:WaitForChild("InventorySystem"))
local VoxelMapSystem  = require(Systems:WaitForChild("VoxelMapSystem"))
local CombatSystem    = require(Systems:WaitForChild("CombatSystem"))

-- Khởi tạo bản đồ Voxel (Random Seed: sông, núi, hang động, Spawn_Trai / Spawn_Phai)
VoxelMapSystem.Init()

-- Khởi tạo hệ thống Chiến đấu & Vũ khí Chính/Phụ kiểu WWM
--CombatSystem.Init()