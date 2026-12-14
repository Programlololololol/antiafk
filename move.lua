local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer

local WALK_DISTANCE = 6    -- studs per leg
local PAUSE_TIME = 1       -- seconds between legs
local INPUT_INTERVAL = 60  -- seconds between tap/click events

local function getCharacter()
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return character, humanoid, root
	end
	return nil
end

local function flatUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude < 0.01 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

-- Checks for walls ahead and ground at the destination
local function isSafeToWalk(character, root, direction)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local wall = workspace:Raycast(root.Position, direction * WALK_DISTANCE, params)
	if wall then
		return false
	end

	local destination = root.Position + direction * WALK_DISTANCE
	local ground = workspace:Raycast(destination + Vector3.new(0, 5, 0), Vector3.new(0, -12, 0), params)
	return ground ~= nil
end

-- Walks to a position and waits until it arrives, times out, or the character dies
local function walkTo(humanoid, position)
	local finished = false
	local connection = humanoid.MoveToFinished:Connect(function()
		finished = true
	end)

	humanoid:MoveTo(position)

	local startTime = os.clock()
	while not finished and humanoid.Health > 0 and os.clock() - startTime < 10 do
		task.wait(0.1)
	end

	connection:Disconnect()
end

-- Walk out and back, over and over
task.spawn(function()
	local home = nil
	local awayDirection = nil

	while true do
		local character, humanoid, root = getCharacter()

		-- Only walk when the player isn't steering with the thumbstick
		if humanoid and humanoid.MoveDirection.Magnitude < 0.1 then
			-- Start over after a respawn or a big move
			if not home or (root.Position - home).Magnitude > WALK_DISTANCE * 3 then
				home = root.Position
				awayDirection = nil
			end

			if (root.Position - home).Magnitude < 2 then
				-- At home: walk out one leg
				awayDirection = awayDirection or flatUnit(root.CFrame.LookVector)
				if not isSafeToWalk(character, root, awayDirection) then
					awayDirection = -awayDirection
				end
				if isSafeToWalk(character, root, awayDirection) then
					walkTo(humanoid, home + awayDirection * WALK_DISTANCE)
				end
			else
				-- Away from home: walk back
				walkTo(humanoid, home)
			end
		end

		task.wait(PAUSE_TIME)
	end
end)

-- Send a tap (touch devices) or click (everything else) to reset the idle timer
task.spawn(function()
	while true do
		task.wait(INPUT_INTERVAL)
		local camera = workspace.CurrentCamera
		if camera then
			VirtualUser:CaptureController()
			if UserInputService.TouchEnabled then
				local size = camera.ViewportSize
				VirtualUser:ClickButton1(Vector2.new(size.X / 2, size.Y * 0.2))
			else
				VirtualUser:ClickButton2(Vector2.new())
			end
		end
	end
end)
