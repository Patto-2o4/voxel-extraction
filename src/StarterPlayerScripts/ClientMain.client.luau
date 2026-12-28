-- StarterPlayerScripts/ClientMain
local StarterGui = game:GetService("StarterGui")
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

local InputController    = require(script.Parent:WaitForChild("InputController"))
local CameraController   = require(script.Parent:WaitForChild("CameraController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))
local UIController       = require(script.Parent:WaitForChild("UIController"))
local MiningController   = require(script.Parent:WaitForChild("MiningController"))
local WWMCombatUI        = require(script.Parent:WaitForChild("WWMCombatUI"))

InputController.Init()
CameraController.Init()
MovementController.Init()
UIController.Init()
MiningController.Init()
WWMCombatUI.Init()