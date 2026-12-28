-- ServerScriptService/Systems/CombatSystem
-- Xử lý Vũ khí Chính/Phụ kiểu WWM, gắn Model gốc Roblox (hoặc mesh sẵn trong ReplicatedStorage/WeaponModels),
-- Animation R15 bằng Motor6D & sát thương phía Server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local WeaponConfig = require(ReplicatedStorage.Modules.WeaponConfig)

local CombatSystem = {}
local playerState = {} -- [player] = { Primary, Secondary, ActiveSlot, LastAttack, LastSkill, Blocking }

-- Tự tạo RemoteEvent cho chiến đấu
local combatEvent = ReplicatedStorage:FindFirstChild("CombatActionEvent")
if not combatEvent then
	combatEvent = Instance.new("RemoteEvent")
	combatEvent.Name = "CombatActionEvent"
	combatEvent.Parent = ReplicatedStorage
end

local function ensureState(player)
	if not playerState[player] then
		playerState[player] = {
			Primary = WeaponConfig.DefaultPrimary,
			Secondary = WeaponConfig.DefaultSecondary,
			ActiveSlot = "Primary",
			LastAttack = 0,
			LastSkill = 0,
			Blocking = false,
		}
	end
	return playerState[player]
end

local function getActiveWeaponInfo(player)
	local st = ensureState(player)
	local wId = (st.ActiveSlot == "Primary") and st.Primary or st.Secondary
	return WeaponConfig[wId]
end

-- Gắn vũ khí vào tay phải R15 (ưu tiên model sẵn trong ReplicatedStorage/WeaponModels)
local function equipWeaponModel(player)
	local char = player.Character
	if not char then return end
	local rightHand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not rightHand then return end

	local old = char:FindFirstChild("EquippedWeapon")
	if old then old:Destroy() end

	local wInfo = getActiveWeaponInfo(player)
	if not wInfo then return end

	local weaponPart
	local modelsFolder = ReplicatedStorage:FindFirstChild("WeaponModels")
	local savedModel = modelsFolder and modelsFolder:FindFirstChild(wInfo.Id)

	if savedModel then
		weaponPart = savedModel:Clone()
	else
		-- Tạo model mặc định tối ưu gốc Roblox
		weaponPart = Instance.new("Part")
		weaponPart.Size = wInfo.BladeSize
		weaponPart.Color = wInfo.BladeColor
		weaponPart.Material = Enum.Material.SmoothPlastic
		weaponPart.CanCollide = false
		weaponPart.Massless = true
	end

	weaponPart.Name = "EquippedWeapon"
	weaponPart.Parent = char

	local weld = Instance.new("Weld")
	weld.Part0 = rightHand
	weld.Part1 = weaponPart
	weld.C0 = wInfo.GripOffset
	weld.Parent = weaponPart

	player:SetAttribute("ActiveWeaponId", wInfo.Id)
	player:SetAttribute("PrimaryWeaponId", ensureState(player).Primary)
	player:SetAttribute("SecondaryWeaponId", ensureState(player).Secondary)
	player:SetAttribute("ActiveWeaponSlot", ensureState(player).ActiveSlot)
end

-- Animation thủ công cho từng loại vũ khí trên vai phải R15 (không cần Asset ID ngoài)
local function playWeaponAnim(char, animStyle, isSkill)
	local upperTorso = char:FindFirstChild("UpperTorso")
	local rightUpperArm = char:FindFirstChild("RightUpperArm")
	local rShoulder = (rightUpperArm and rightUpperArm:FindFirstChild("RightShoulder"))
		or (upperTorso and upperTorso:FindFirstChild("RightShoulder"))
	if not rShoulder then return end

	local origC0 = rShoulder.C0
	local targetC0 = origC0

	if animStyle == "Slash" then
		targetC0 = origC0 * CFrame.Angles(math.rad(isSkill and 140 or 95), math.rad(isSkill and -40 or -25), math.rad(20))
	elseif animStyle == "Thrust" then
		targetC0 = origC0 * CFrame.new(0, 0, -0.6) * CFrame.Angles(math.rad(90), 0, 0)
	elseif animStyle == "Heavy" then
		targetC0 = origC0 * CFrame.Angles(math.rad(155), 0, math.rad(15))
	elseif animStyle == "Shoot" then
		targetC0 = origC0 * CFrame.Angles(math.rad(90), math.rad(-10), 0)
	end

	local tweenIn = TweenService:Create(rShoulder, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = targetC0 })
	local tweenOut = TweenService:Create(rShoulder, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { C0 = origC0 })
	tweenIn:Play()
	tweenIn.Completed:Connect(function()
		tweenOut:Play()
	end)
end

local function applyMeleeDamage(player, wInfo, damage)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local hitPos = hrp.Position + hrp.CFrame.LookVector * (wInfo.Range * 0.5)
	for _, model in ipairs(workspace:GetChildren()) do
		if model ~= char and model:IsA("Model") then
			local hum = model:FindFirstChildOfClass("Humanoid")
			local eHrp = model:FindFirstChild("HumanoidRootPart")
			if hum and eHrp and hum.Health > 0 then
				if (eHrp.Position - hitPos).Magnitude <= wInfo.Range then
					hum:TakeDamage(damage)
				end
			end
		end
	end
end

local function handleCombatAction(player, action)
	local st = ensureState(player)
	local char = player.Character
	if not char then return end

	if action == "Swap" then
		st.ActiveSlot = (st.ActiveSlot == "Primary") and "Secondary" or "Primary"
		equipWeaponModel(player)
		return
	end

	-- Chỉ cho đánh khi đang bật BattleMode [R]
	if player:GetAttribute("BattleMode") ~= true then return end

	local wInfo = getActiveWeaponInfo(player)
	local now = os.clock()

	if action == "Attack" then
		if now - st.LastAttack < wInfo.Cooldown then return end
		st.LastAttack = now
		playWeaponAnim(char, wInfo.AnimStyle, false)
		applyMeleeDamage(player, wInfo, wInfo.Damage)
	elseif action == "Skill" then
		if now - st.LastSkill < wInfo.SkillCooldown then return end
		st.LastSkill = now
		playWeaponAnim(char, wInfo.AnimStyle, true)
		applyMeleeDamage(player, wInfo, wInfo.SkillDamage)
		combatEvent:FireClient(player, "Cooldown", "Skill", wInfo.SkillCooldown)
	elseif action == "BlockStart" then
		st.Blocking = true
	elseif action == "BlockEnd" then
		st.Blocking = false
	end
end

function CombatSystem.Init()
	combatEvent.OnServerEvent:Connect(handleCombatAction)

	Players.PlayerAdded:Connect(function(player)
		ensureState(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.2)
			equipWeaponModel(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		playerState[player] = nil
	end)
end

return CombatSystem