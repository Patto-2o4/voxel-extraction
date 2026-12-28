-- ZombieSystem.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local MapConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MapConfig"))

local ZombieSystem = {}
local MAX_ZOMBIES = 14
local SPAWN_INTERVAL = 4
local TICK_RATE = 0.25
local ZOMBIE_SPEED = 11
local ZOMBIE_HP = 80
local ATTACK_DAMAGE = 12
local ATTACK_RANGE = 4.5
local ATTACK_COOLDOWN = 1.2
local BREAK_COOLDOWN = 1.0
local ANTI_PILLAR_HEIGHT = (MapConfig.BlockSize or 4) * 3
local ANTI_PILLAR_DELAY = 2.5

local activeZombies = {}
local zombieFolder: Folder
local VoxelMapSystemRef = nil

local function createZombieModel(spawnPos: Vector3): Model
    local model = Instance.new("Model")
    model.Name = "Zombie"
    local hrp = Instance.new("Part")
    hrp.Name = "HumanoidRootPart"
    hrp.Size = Vector3.new(2, 2, 1)
    hrp.Transparency = 1
    hrp.CanCollide = false
    hrp.CFrame = CFrame.new(spawnPos)
    hrp.Parent = model

    local torso = Instance.new("Part")
    torso.Name = "Torso"
    torso.Size = Vector3.new(2, 2, 1)
    torso.Color = Color3.fromRGB(68, 92, 68)
    torso.Material = Enum.Material.SmoothPlastic
    torso.Parent = model

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(1.8, 1.8, 1.8)
    head.Color = Color3.fromRGB(92, 130, 82)
    head.Material = Enum.Material.SmoothPlastic
    head.Parent = model

    local function weld(p0: BasePart, p1: BasePart, offset: CFrame)
        p1.CFrame = p0.CFrame * offset
        local w = Instance.new("WeldConstraint")
        w.Part0, w.Part1, w.Parent = p0, p1, p0
    end
    weld(hrp, torso, CFrame.new(0, 0, 0))
    weld(hrp, head, CFrame.new(0, 1.9, 0))

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth = ZOMBIE_HP
    humanoid.Health = ZOMBIE_HP
    humanoid.WalkSpeed = ZOMBIE_SPEED
    humanoid.HipHeight = 2
    humanoid.Parent = model

    model.PrimaryPart = hrp
    model.Parent = zombieFolder
    return model
end

local function getNearestPlayer(pos: Vector3): (Player?, BasePart?, number)
    local nearestPlayer, nearestRoot, minDist = nil, nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if hum and hum.Health > 0 and root then
            local dist = (root.Position - pos).Magnitude
            if dist < minDist then
                nearestPlayer, nearestRoot, minDist = player, root, dist
            end
        end
    end
    return nearestPlayer, nearestRoot, minDist
end

local function throwRock(fromPos: Vector3, targetRoot: BasePart)
    local rock = Instance.new("Part")
    rock.Size = Vector3.new(1.5, 1.5, 1.5)
    rock.Color = Color3.fromRGB(95, 95, 95)
    rock.Material = Enum.Material.SmoothPlastic
    rock.Position = fromPos + Vector3.new(0, 2.5, 0)
    rock.Parent = workspace

    local dir = (targetRoot.Position - rock.Position).Unit
    local bv = Instance.new("BodyVelocity")
    bv.Velocity = dir * 55 + Vector3.new(0, 12, 0)
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.Parent = rock

    local hitOnce = false
    rock.Touched:Connect(function(hit)
        if hitOnce then return end
        local model = hit:FindFirstAncestorOfClass("Model")
        if model and Players:GetPlayerFromCharacter(model) then
            hitOnce = true
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hrp = model:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hum then hum:TakeDamage(ATTACK_DAMAGE) end
            if hrp then hrp.AssemblyLinearVelocity = dir * 35 + Vector3.new(0, 22, 0) end
            rock:Destroy()
        end
    end)
    Debris:AddItem(rock, 3)
end

local function tryBreakBlockInFront(zRoot: BasePart, dir: Vector3)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { zombieFolder }
    local result = workspace:Raycast(zRoot.Position, dir * 4.5, rayParams)
    if not result or not result.Instance then return end

    local hitPart = result.Instance
    if Players:GetPlayerFromCharacter(hitPart.Parent :: Model) then return end
    if hitPart.Name == "RiverWater" or hitPart.Name == "Spawn_Trai" or hitPart.Name == "Spawn_Phai" then return end

    if VoxelMapSystemRef and type(VoxelMapSystemRef.BreakBlockAtPart) == "function" then
        VoxelMapSystemRef.BreakBlockAtPart(hitPart)
    elseif VoxelMapSystemRef and type(VoxelMapSystemRef.DamageBlock) == "function" then
        VoxelMapSystemRef.DamageBlock(hitPart, 100)
    elseif hitPart.Anchored and hitPart:IsA("BasePart") then
        if hitPart.Name ~= "Bedrock" and hitPart:GetAttribute("Unbreakable") ~= true then
            hitPart:Destroy()
        end
    end
end

local function spawnOneZombie()
    local players = Players:GetPlayers()
    if #players == 0 then return end
    local char = players[math.random(1, #players)].Character
    local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not root then return end

    local angle = math.random() * math.pi * 2
    local radius = math.random(24, 44)
    local model = createZombieModel(root.Position + Vector3.new(math.cos(angle) * radius, 8, math.sin(angle) * radius))
    local state = {
        model = model,
        root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
        humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid,
        lastAttack = 0, lastBreak = 0, highTargetTimer = 0,
    }
    state.humanoid.Died:Connect(function()
        Debris:AddItem(model, 2)
        for i, z in ipairs(activeZombies) do
            if z == state then table.remove(activeZombies, i) break end
        end
    end)
    table.insert(activeZombies, state)
end

function ZombieSystem.Init(voxelMapSystem)
    VoxelMapSystemRef = voxelMapSystem
    zombieFolder = workspace:FindFirstChild("Zombies") :: Folder
    if not zombieFolder then
        zombieFolder = Instance.new("Folder")
        zombieFolder.Name = "Zombies"
        zombieFolder.Parent = workspace
    end

    task.spawn(function()
        while true do
            task.wait(SPAWN_INTERVAL)
            if #activeZombies < MAX_ZOMBIES then spawnOneZombie() end
        end
    end)

    task.spawn(function()
        while true do
            task.wait(TICK_RATE)
            local now = os.clock()
            for i = #activeZombies, 1, -1 do
                local z = activeZombies[i]
                if not z.model or not z.model.Parent or z.humanoid.Health <= 0 then
                    table.remove(activeZombies, i)
                    continue
                end
                local _, targetRoot, dist = getNearestPlayer(z.root.Position)
                if not targetRoot then continue end
                z.humanoid:MoveTo(targetRoot.Position)

                local flatDir = Vector3.new(targetRoot.Position.X - z.root.Position.X, 0, targetRoot.Position.Z - z.root.Position.Z)
                if flatDir.Magnitude > 0.1 then flatDir = flatDir.Unit end

                if (targetRoot.Position.Y - z.root.Position.Y) >= ANTI_PILLAR_HEIGHT and dist < 48 then
                    z.highTargetTimer += TICK_RATE
                    if z.highTargetTimer >= ANTI_PILLAR_DELAY then
                        z.highTargetTimer = 0
                        throwRock(z.root.Position, targetRoot)
                    end
                else
                    z.highTargetTimer = 0
                end

                if dist <= ATTACK_RANGE and (now - z.lastAttack) >= ATTACK_COOLDOWN then
                    z.lastAttack = now
                    local tHum = targetRoot.Parent and targetRoot.Parent:FindFirstChildOfClass("Humanoid")
                    if tHum then tHum:TakeDamage(ATTACK_DAMAGE) end
                elseif (now - z.lastBreak) >= BREAK_COOLDOWN then
                    z.lastBreak = now
                    tryBreakBlockInFront(z.root, flatDir)
                end
            end
        end
    end)
    print("[ZombieSystem] Da khoi tao (Max: " .. MAX_ZOMBIES .. " con)")
end

return ZombieSystem