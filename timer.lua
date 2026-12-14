
--[[
	Idle Timer (LocalScript)
	Place in: StarterPlayer > StarterPlayerScripts
 
	Shows how long the player has gone without any input
	(keyboard, mouse, touch, or gamepad) in the top-right corner.
	Turns red once the idle time reaches 20 minutes.
]]
 
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
 
local LIMIT_SECONDS = 20 * 60 -- 20 minutes. Change this to adjust the threshold.
 
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
 
-- UI setup
local gui = Instance.new("ScreenGui")
gui.Name = "IdleTimerGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui
 
local label = Instance.new("TextLabel")
label.Name = "IdleTimer"
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -12, 0, 12)
label.Size = UDim2.fromOffset(140, 26)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
label.BackgroundTransparency = 0.3
label.BorderSizePixel = 0
label.Font = Enum.Font.GothamMedium
label.TextSize = 14
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.Text = "No input 00:00"
label.Parent = gui
 
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = label
 
-- Input tracking
local lastInputTime = os.clock()
 
local function onInput()
	lastInputTime = os.clock()
end
 
UserInputService.InputBegan:Connect(onInput)
UserInputService.InputChanged:Connect(onInput) -- mouse movement, touch drags, thumbsticks
 
local function formatTime(totalSeconds)
	local minutes = math.floor(totalSeconds / 60)
	local seconds = math.floor(totalSeconds % 60)
	return string.format("%02d:%02d", minutes, seconds)
end
 
-- Update the display
while true do
	local idle = os.clock() - lastInputTime
 
	if idle >= LIMIT_SECONDS then
		label.Text = "AFK " .. formatTime(idle)
		label.TextColor3 = Color3.fromRGB(255, 80, 80)
	else
		label.Text = "No input " .. formatTime(idle)
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
 
	task.wait(0.25)
end
 
