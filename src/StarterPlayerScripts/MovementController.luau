-- StarterPlayerScripts/MovementController
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MovementController = {}
local player = Players.LocalPlayer

local STEP_HEIGHT = 4.2   -- Độ cao tối đa 1 block (BlockSize = 4) + chút dư
local CHECK_DIST  = 2.6   -- Khoảng cách dò gờ phía trước chân
local COOLDOWN    = 0.12  -- Tránh nhấc liên tục trong cùng 1 frame
local lastStep    = 0

function MovementController.Init()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	RunService.Heartbeat:Connect(function()
		local char = player.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return end

		-- Chỉ kích hoạt khi người chơi đang chủ động di chuyển trên mặt đất
		if hum.MoveDirection.Magnitude < 0.1 then return end
		if hum.FloorMaterial == Enum.Material.Air then return end
		if os.clock() - lastStep < COOLDOWN then return end

		params.FilterDescendantsInstances = { char }

		local dir = hum.MoveDirection.Unit
		local footOrigin = hrp.Position - Vector3.new(0, 2.2, 0) -- Sát mũi chân
		local headOrigin = footOrigin + Vector3.new(0, STEP_HEIGHT, 0) -- Trên đỉnh gờ 1 block

		-- 1. Có vật cản ngang trước mũi chân?
		local lowHit = workspace:Raycast(footOrigin, dir * CHECK_DIST, params)
		if not lowHit then return end

		-- 2. Phía trên gờ 1 block có thông thoáng không?
		local highHit = workspace:Raycast(headOrigin, dir * CHECK_DIST, params)
		if highHit then return end

		-- 3. Nhấc mượt lên gờ
		lastStep = os.clock()
		hrp.CFrame = hrp.CFrame + Vector3.new(0, STEP_HEIGHT + 0.3, 0) + (dir * 0.6)
	end)
end

return MovementController