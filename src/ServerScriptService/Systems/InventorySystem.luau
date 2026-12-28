-- ServerScriptService/Systems/InventorySystem
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InventorySystem = {}
local playerInventories = {} -- [player] = { Items = { [name] = count }, Value = number }

-- Tự tạo RemoteEvent đồng bộ Balo về Client nếu chưa có
local invEvent = ReplicatedStorage:FindFirstChild("InventoryUpdated")
if not invEvent then
	invEvent = Instance.new("RemoteEvent")
	invEvent.Name = "InventoryUpdated"
	invEvent.Parent = ReplicatedStorage
end

local function ensureData(player)
	if not playerInventories[player] then
		playerInventories[player] = {
			Items = {},
			Value = 0,
		}
	end
	return playerInventories[player]
end

local function syncToClient(player)
	local data = ensureData(player)
	invEvent:FireClient(player, data.Items, data.Value)
end

function InventorySystem.AddItem(player, itemName, itemValue)
	if not player or not itemName then return end
	local data = ensureData(player)
	data.Items[itemName] = (data.Items[itemName] or 0) + 1
	data.Value += (itemValue or 0)
	syncToClient(player)
end

function InventorySystem.GetInventory(player)
	return ensureData(player)
end

Players.PlayerAdded:Connect(function(player)
	ensureData(player)
	task.delay(1, function()
		if player.Parent then
			syncToClient(player)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerInventories[player] = nil
end)

return InventorySystem