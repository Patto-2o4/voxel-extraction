-- ServerScriptService/Systems/VoxelMapSystem
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BlockConfig = require(ReplicatedStorage.Modules.BlockConfig)
local MapConfig = require(ReplicatedStorage.Modules.MapConfig)
local InventorySystem = require(script.Parent.InventorySystem)

local VoxelMapSystem = {}
local grid = {}
local parts = {}
local protectedPoints = {}
local mapFolder
local currentSeed = 0

local mineEvent = ReplicatedStorage:FindFirstChild("MineBlockEvent")
if not mineEvent then
	mineEvent = Instance.new("RemoteEvent")
	mineEvent.Name = "MineBlockEvent"
	mineEvent.Parent = ReplicatedStorage
end

local function key(x, y, z)
	return x .. "_" .. y .. "_" .. z
end

local function getZoneAt(x, z)
	local cx, cz = MapConfig.Width / 2, MapConfig.Length / 2
	local dx, dz = math.abs(x - cx), math.abs(z - cz)
	if dx <= 14 and dz <= 14 then
		return "CoreRed"
	elseif dx <= 30 and dz <= 24 then
		return "MidYellow"
	end
	return "OuterGreen"
end

local function isProtected(worldPos)
	for _, pt in ipairs(protectedPoints) do
		local distXZ = (Vector2.new(worldPos.X, worldPos.Z) - Vector2.new(pt.X, pt.Z)).Magnitude
		if distXZ <= MapConfig.ProtectedRadius then
			return true
		end
	end
	return false
end

-- Sinh địa hình Random Seed kiểu Minecraft: Núi, Sông, Hang động 3D
local function generateGrid()
	currentSeed = math.random(10000, 999999)
	local rng = Random.new(currentSeed)
	local ox, oz = rng:NextNumber(0, 1000), rng:NextNumber(0, 1000)

	local maxH = MapConfig.Height
	local waterLevel = 6 -- Mực nước sông

	for x = 1, MapConfig.Width do
		grid[x] = {}
		for y = 1, maxH do
			grid[x][y] = {}
			for z = 1, MapConfig.Length do
				grid[x][y][z] = 0
			end
		end
	end

	for x = 1, MapConfig.Width do
		for z = 1, MapConfig.Length do
			local zone = getZoneAt(x, z)

			-- Độ cao bề mặt bằng Perlin noise
			local n1 = math.noise((x + ox) / 28, (z + oz) / 28, 0)
			local n2 = math.noise((x + ox) / 12, (z + oz) / 12, 1.5) * 0.35
			local riverNoise = math.abs(math.noise((x + ox) / 38, (z + oz) / 38, 4.2))

			local surfaceY = math.floor(7 + (n1 + n2) * 5)
			surfaceY = math.clamp(surfaceY, 3, maxH - 1)

			-- Tạo lòng sông uốn lượn
			if riverNoise < 0.08 and zone ~= "CoreRed" then
				surfaceY = math.min(surfaceY, waterLevel - 2)
			end

			-- Lõi giữa (High-Value Zone) giữ mặt sàn đá phẳng để đánh Boss mượt đúng GDD
			if zone == "CoreRed" then
				surfaceY = 8
			end

			for y = 1, surfaceY do
				if y == 1 then
					grid[x][y][z] = 9 -- Đá đáy bất tử
				else
					-- Khoét hang động ngầm 3D (trừ lõi đỏ và mặt đất)
					local caveNoise = math.noise((x + ox) / 9, y / 6, (z + oz) / 9)
					if y < surfaceY - 1 and y > 2 and zone ~= "CoreRed" and caveNoise > 0.36 then
						grid[x][y][z] = 0
					elseif y == surfaceY then
						if zone == "CoreRed" then
							grid[x][y][z] = 8 -- Bê tông lõi đỏ
						elseif surfaceY <= waterLevel then
							grid[x][y][z] = 2 -- Đất/bùn ven sông
						else
							grid[x][y][z] = 1 -- Cỏ
						end
					elseif y >= surfaceY - 2 then
						grid[x][y][z] = 2 -- Đất
					else
						local zInfo = MapConfig.Zones[zone]
						if rng:NextNumber() < zInfo.OreChance then
							grid[x][y][z] = zInfo.RareOre
						else
							grid[x][y][z] = 3 -- Đá
						end
					end
				end
			end
		end
	end
end

local function isExposed(x, y, z)
	local dirs = {{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}}
	for _, d in ipairs(dirs) do
		local nx, ny, nz = x + d[1], y + d[2], z + d[3]
		if nx < 1 or nx > MapConfig.Width or ny < 1 or ny > MapConfig.Height or nz < 1 or nz > MapConfig.Length then
			return true
		end
		if grid[nx][ny][nz] == 0 then
			return true
		end
	end
	return false
end

local spawnBlock

local function breakBlockServer(player, blockPart)
	if player:GetAttribute("BattleMode") == true then return end
	if not blockPart or not blockPart.Parent or blockPart.Parent ~= mapFolder then return end

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - blockPart.Position).Magnitude > 26 then return end

	local x, y, z = blockPart:GetAttribute("GX"), blockPart:GetAttribute("GY"), blockPart:GetAttribute("GZ")
	if not (x and y and z) then return end

	local bType = grid[x] and grid[x][y] and grid[x][y][z]
	if not bType or bType == 0 then return end

	local info = BlockConfig[bType]
	if not info or info.Unbreakable then return end
	if isProtected(blockPart.Position) then return end

	local k = key(x, y, z)
	grid[x][y][z] = 0
	if parts[k] then
		parts[k]:Destroy()
		parts[k] = nil
	end

	InventorySystem.AddItem(player, info.Drop or info.Name or ("Block_" .. bType), info.Value or 1)

	local dirs = {{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}}
	for _, d in ipairs(dirs) do
		local nx, ny, nz = x + d[1], y + d[2], z + d[3]
		if nx >= 1 and nx <= MapConfig.Width and ny >= 1 and ny <= MapConfig.Height and nz >= 1 and nz <= MapConfig.Length then
			if grid[nx][ny][nz] ~= 0 and not parts[key(nx, ny, nz)] then
				spawnBlock(nx, ny, nz)
			end
		end
	end
end

spawnBlock = function(x, y, z)
	local bType = grid[x][y][z]
	local info = BlockConfig[bType]
	if not info then return end

	local p = Instance.new("Part")
	p.Size = Vector3.new(MapConfig.BlockSize, MapConfig.BlockSize, MapConfig.BlockSize)
	p.Position = MapConfig.Origin + Vector3.new(x * MapConfig.BlockSize, y * MapConfig.BlockSize, z * MapConfig.BlockSize)
	p.Anchored = true
	p.Color = info.Color
	p.Material = Enum.Material.SmoothPlastic
	p:SetAttribute("IsVoxelBlock", true)
	p:SetAttribute("BlockType", bType)
	p:SetAttribute("Hardness", info.Hardness or 2)
	p:SetAttribute("Unbreakable", info.Unbreakable == true)
	p:SetAttribute("GX", x)
	p:SetAttribute("GY", y)
	p:SetAttribute("GZ", z)
	p.Parent = mapFolder
	parts[key(x, y, z)] = p
end

local function createWaterPlane()
	local waterLevelY = MapConfig.Origin.Y + 6 * MapConfig.BlockSize - (MapConfig.BlockSize * 0.25)
	local water = Instance.new("Part")
	water.Name = "RiverWater"
	water.Size = Vector3.new(MapConfig.Width * MapConfig.BlockSize, MapConfig.BlockSize * 0.6, MapConfig.Length * MapConfig.BlockSize)
	water.Position = Vector3.new(
		MapConfig.Origin.X + (MapConfig.Width * MapConfig.BlockSize) / 2,
		waterLevelY,
		MapConfig.Origin.Z + (MapConfig.Length * MapConfig.BlockSize) / 2
	)
	water.Anchored = true
	water.CanCollide = false
	water.Transparency = 0.45
	water.Color = Color3.fromRGB(45, 135, 220)
	water.Material = Enum.Material.SmoothPlastic
	water.Parent = workspace
end

local function createSpawnPoints()
	local topY = MapConfig.Origin.Y + (MapConfig.Height + 1) * MapConfig.BlockSize + 4
	local spList = {
		{ Name = "Spawn_Trai", X = MapConfig.SpawnWestX, Z = MapConfig.Length / 2 },
		{ Name = "Spawn_Phai", X = MapConfig.SpawnEastX, Z = MapConfig.Length / 2 },
	}
	for _, s in ipairs(spList) do
		local pos = Vector3.new(
			MapConfig.Origin.X + s.X * MapConfig.BlockSize,
			topY,
			MapConfig.Origin.Z + s.Z * MapConfig.BlockSize
		)
		table.insert(protectedPoints, pos)

		local sp = Instance.new("SpawnLocation")
		sp.Name = s.Name
		sp.Size = Vector3.new(16, 1, 16)
		sp.Position = pos
		sp.Anchored = true
		sp.Transparency = 1
		sp.CanCollide = true
		sp.Neutral = true
		sp.Parent = workspace
	end
end

function VoxelMapSystem.Init()
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "VoxelMap"
	mapFolder.Parent = workspace

	generateGrid()
	createWaterPlane()
	createSpawnPoints()

	mineEvent.OnServerEvent:Connect(function(player, targetPart)
		breakBlockServer(player, targetPart)
	end)

	task.spawn(function()
		local count = 0
		for x = 1, MapConfig.Width do
			for y = 1, MapConfig.Height do
				for z = 1, MapConfig.Length do
					if grid[x][y][z] ~= 0 and isExposed(x, y, z) then
						spawnBlock(x, y, z)
						count += 1
						if count % MapConfig.BlocksPerBatch == 0 then
							task.wait()
						end
					end
				end
			end
		end
	end)
end

return VoxelMapSystem