-- ServerScriptService/ServerMain
local Systems = script.Parent:WaitForChild("Systems")

local InventorySystem = require(Systems:WaitForChild("InventorySystem"))
local VoxelMapSystem  = require(Systems:WaitForChild("VoxelMapSystem"))
local CombatSystem    = require(Systems:WaitForChild("CombatSystem"))
local ZombieSystem    = require(Systems:WaitForChild("ZombieSystem"))

-- Khoi tao ban do Voxel
VoxelMapSystem.Init()

-- Khoi tao ZombieSystem an toan (khong lam sap Server neu co loi)
task.spawn(function()
    local ok, err = pcall(function()
        ZombieSystem.Init(VoxelMapSystem)
    end)
    if not ok then
        warn("[ServerMain] Loi ZombieSystem:", err)
    end
end)

print("[ServerMain] Khoi dong hoan tat V0.1")