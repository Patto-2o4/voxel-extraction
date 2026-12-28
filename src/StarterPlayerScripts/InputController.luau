-- StarterPlayerScripts/InputController
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local InputController = {}

-- Trạng thái hiện tại (dễ kết nối sang UIController và CombatSystem sau)
InputController.BattleMode = false
InputController.OnStateChanged = Instance.new("BindableEvent")

function InputController.Init()
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		if input.KeyCode == Enum.KeyCode.R then
			-- Đổi chế độ Chiến đấu (Epic Fight) <-> Đào block
			InputController.BattleMode = not InputController.BattleMode
			InputController.OnStateChanged:Fire("Mode", InputController.BattleMode and "CHIẾN ĐẤU" or "KHAI THÁC")

		elseif input.KeyCode == Enum.KeyCode.LeftShift then
			-- Tạm thời làm Dash/Roll nhẹ để cảm nhận nhịp né đòn
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChild("Humanoid")
			if hrp and hum and hum.MoveDirection.Magnitude > 0 then
				hrp.AssemblyLinearVelocity = hum.MoveDirection * 42 + Vector3.new(0, 8, 0)
			end
			InputController.OnStateChanged:Fire("Action", "NÉ / LƯỚT")

		elseif input.UserInputType == Enum.UserInputType.MouseButton2 and InputController.BattleMode then
			InputController.OnStateChanged:Fire("Action", "ĐỠ / PARRY")

		elseif input.KeyCode == Enum.KeyCode.F and InputController.BattleMode then
			InputController.OnStateChanged:Fire("Action", "KỸ NĂNG VÕ HỌC")

		elseif input.KeyCode == Enum.KeyCode.Q then
			InputController.OnStateChanged:Fire("Action", "ĐỔI VŨ KHÍ")
		end
	end)
end

return InputController