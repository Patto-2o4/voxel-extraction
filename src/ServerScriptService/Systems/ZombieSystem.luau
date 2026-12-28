--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local AnimationConfig = require(Modules:WaitForChild("AnimationConfig"))

local ZombieSystem = {}

local MAX_ZOMBIES = 14
local SPAWN_INTERVAL = 5
local ATTACK_RANGE = 4.5
local ATTACK_COOLDOWN = 1.4
local ATTACK_DAMAGE = 12
local CHASE_RANGE = 65
local MOVE_SPEED = 11

local activeZombies: { Model } = {}
local zombieFolder: Folder
local template: Model? = nil

local function getZombieFolder(): Folder
	local existing = Workspace:FindFirstChild("Zombies")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "Zombies"
	folder.Parent = Workspace
	return folder
end

local function loadAnimTrack(animator: Animator, animId: string, looped: boolean): AnimationTrack?
	if not animId or animId == "" or animId == "rbxassetid://0" then
		return nil
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = animId
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	anim:Destroy()
	if ok and track then
		track.Looped = looped
		return track
	end
	return nil
end

local function getNearestPlayer(pos: Vector3): (Player?, BasePart?, number)
	local nearestPlayer: Player? = nil
	local nearestRoot: BasePart? = nil
	local nearestDist = CHASE_RANGE

	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and root and root:IsA("BasePart") then
			local dist = (root.Position - pos).Magnitude
			if dist < nearestDist then
				nearestDist = dist
				nearestPlayer = player
				nearestRoot = root
			end
		end
	end

	return nearestPlayer, nearestRoot, nearestDist
end

local function setupZombieAI(zombie: Model)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local hrp = zombie:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or not hrp:IsA("BasePart") then
		zombie:Destroy()
		return
	end

	hum.WalkSpeed = MOVE_SPEED
	hum.MaxHealth = 100
	hum.Health = 100

	for _, part in ipairs(zombie:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end

	local idleTrack = loadAnimTrack(animator, AnimationConfig.Zombie.Idle, true)
	local walkTrack = loadAnimTrack(animator, AnimationConfig.Zombie.Walk, true)
	local attackTrack = loadAnimTrack(animator, AnimationConfig.Zombie.AttackClaw, false)

	if idleTrack then
		idleTrack:Play()
	end

	local lastAttack = 0
	local isMoving = false

	local heartbeatConn: RBXScriptConnection?
	heartbeatConn = RunService.Heartbeat:Connect(function()
		if not zombie.Parent or hum.Health <= 0 then
			if heartbeatConn then
				heartbeatConn:Disconnect()
			end
			return
		end

		local targetPlayer, targetRoot, dist = getNearestPlayer(hrp.Position)
		if targetPlayer and targetRoot then
			hum:MoveTo(targetRoot.Position)

			if not isMoving then
				isMoving = true
				if idleTrack and idleTrack.IsPlaying then
					idleTrack:Stop(0.15)
				end
				if walkTrack and not walkTrack.IsPlaying then
					walkTrack:Play(0.15)
				end
			end

			if dist <= ATTACK_RANGE and (os.clock() - lastAttack) >= ATTACK_COOLDOWN then
				lastAttack = os.clock()
				if attackTrack then
					attackTrack:Play(0.1)
				end
				local targetHum = targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid")
				if targetHum and targetHum.Health > 0 then
					targetHum:TakeDamage(ATTACK_DAMAGE)
				end
			end
		else
			if isMoving then
				isMoving = false
				if walkTrack and walkTrack.IsPlaying then
					walkTrack:Stop(0.15)
				end
				if idleTrack and not idleTrack.IsPlaying then
					idleTrack:Play(0.15)
				end
			end
		end
	end)

	hum.Died:Connect(function()
		if heartbeatConn then
			heartbeatConn:Disconnect()
		end
		for i, z in ipairs(activeZombies) do
			if z == zombie then
				table.remove(activeZombies, i)
				break
			end
		end
		task.delay(3, function()
			if zombie.Parent then
				zombie:Destroy()
			end
		end)
	end)
end

local function spawnZombie()
	if not template then
		local found = ReplicatedStorage:FindFirstChild("ZombieTemplate")
		if found and found:IsA("Model") then
			template = found
		else
			warn("[ZombieSystem] Khong tim thay ReplicatedStorage.ZombieTemplate!")
			return
		end
	end

	for i = #activeZombies, 1, -1 do
		if not activeZombies[i].Parent then
			table.remove(activeZombies, i)
		end
	end

	if #activeZombies >= MAX_ZOMBIES then
		return
	end

	local zombie = (template :: Model):Clone()
	zombie.Name = "Zombie"

	local spawnPos = Vector3.new(math.random(-25, 25), 8, math.random(-25, 25))
	local players = Players:GetPlayers()
	if #players > 0 then
		local p = players[math.random(1, #players)]
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local angle = math.random() * math.pi * 2
			local radius = math.random(22, 38)
			spawnPos = root.Position + Vector3.new(math.cos(angle) * radius, 6, math.sin(angle) * radius)
		end
	end

	zombie:PivotTo(CFrame.new(spawnPos))
	zombie.Parent = zombieFolder
	table.insert(activeZombies, zombie)

	setupZombieAI(zombie)
end

function ZombieSystem.Init()
	zombieFolder = getZombieFolder()
	template = ReplicatedStorage:FindFirstChild("ZombieTemplate") :: Model?

	if template then
		print("[ZombieSystem] Da ket noi ZombieTemplate (R15) + AnimationConfig")
	else
		warn("[ZombieSystem] Chua thay ReplicatedStorage.ZombieTemplate (se thu lai khi spawn)")
	end

	print(string.format("[ZombieSystem] Da khoi tao (Max: %d con)", MAX_ZOMBIES))

	task.spawn(function()
		while true do
			spawnZombie()
			task.wait(SPAWN_INTERVAL)
		end
	end)
end

return ZombieSystem