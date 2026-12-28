-- ServerScriptService/ServerMain
-- Diem khoi chay toan bo cac he thong phia Server
local Systems = script.Parent:WaitForChild("Systems")

local InventorySystem = require(Systems:WaitForChild("InventorySystem"))
local VoxelMapSystem  = require(Systems:WaitForChild("VoxelMapSystem"))
local CombatSystem    = require(Systems:WaitForChild("CombatSystem"))

-- Khá»Ÿi táº¡o báº£n Ä‘á»“ Voxel (Random Seed: sÃ´ng, nÃºi, hang Ä‘á»™ng, Spawn_Trai / Spawn_Phai)
VoxelMapSystem.Init()

-- Khá»Ÿi táº¡o há»‡ thá»‘ng Chiáº¿n Ä‘áº¥u & VÅ© khÃ­ ChÃ­nh/Phá»¥ kiá»ƒu WWM
--CombatSystem.Init()
-- Auto-wired ZombieSystem
local SystemsFolder = game:GetService("ServerScriptService"):WaitForChild("Systems")
local okZombie, ZombieSystem = pcall(function()
return require(SystemsFolder:WaitForChild("ZombieSystem"))
end)
if okZombie and ZombieSystem and type(ZombieSystem.Init) == "function" then
ZombieSystem.Init()
else
warn("[ServerMain] Khong khoi tao duoc ZombieSystem:", ZombieSystem)
end
