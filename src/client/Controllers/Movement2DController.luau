local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Movement2DController = {}

local facingDirection = 1 -- 1 for Right, -1 for Left
local isDashing = false
local lastDashTime = 0
local DASH_COOLDOWN = 0.85
local DASH_SPEED = 72

local onFacingChangedCallbacks = {}
local onDashCallbacks = {}

function Movement2DController.GetFacingDirection(): number
	return facingDirection
end

function Movement2DController.IsDashing(): boolean
	return isDashing
end

function Movement2DController.OnFacingChanged(cb: (dir: number) -> ())
	table.insert(onFacingChangedCallbacks, cb)
end

function Movement2DController.OnDash(cb: (cooldown: number) -> ())
	table.insert(onDashCallbacks, cb)
end

function Movement2DController.Init()
	print("[Movement2DController] Initializing 2D Side-Scroller Movement...")

	-- Lock movement to pure 2D track (Z = 0) and track facing
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		if not char then return end

		local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then return end

		-- 1. Strictly clamp Z to 0 so player stays on 2D platformer lane
		if math.abs(hrp.Position.Z) > 0.05 then
			hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y, 0)
			local vel = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(vel.X, vel.Y, 0)
		end

		-- 2. Detect Horizontal Direction (A vs D)
		local moveDir = hum.MoveDirection
		if moveDir.X > 0.15 and facingDirection ~= 1 then
			facingDirection = 1
			for _, cb in ipairs(onFacingChangedCallbacks) do cb(facingDirection) end
		elseif moveDir.X < -0.15 and facingDirection ~= -1 then
			facingDirection = -1
			for _, cb in ipairs(onFacingChangedCallbacks) do cb(facingDirection) end
		end
	end)

	-- Dash Input (LeftShift or Q)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.Q then
			Movement2DController.PerformDash()
		end
	end)
end

function Movement2DController.PerformDash()
	local now = tick()
	if now - lastDashTime < DASH_COOLDOWN or isDashing then return end

	local char = player.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	lastDashTime = now
	isDashing = true

	for _, cb in ipairs(onDashCallbacks) do cb(DASH_COOLDOWN) end

	-- Dash burst velocity in facing direction
	hrp.AssemblyLinearVelocity = Vector3.new(facingDirection * DASH_SPEED, math.max(0, hrp.AssemblyLinearVelocity.Y * 0.2), 0)

	-- Ghost Afterimage Effect
	task.spawn(function()
		for i = 1, 4 do
			if not char.Parent then break end
			local ghost = Instance.new("Part")
			ghost.Size = Vector3.new(2.8, 4.8, 0.4)
			ghost.CFrame = hrp.CFrame
			ghost.Color = Color3.fromRGB(120, 200, 255)
			ghost.Material = Enum.Material.Neon
			ghost.Transparency = 0.45
			ghost.CanCollide = false
			ghost.Anchored = true
			ghost.Parent = Workspace

			local tween = TweenService:Create(ghost, TweenInfo.new(0.25), {
				Transparency = 1,
				Size = Vector3.new(3.4, 5.2, 0.2)
			})
			tween:Play()
			Debris:AddItem(ghost, 0.26)

			task.wait(0.04)
		end
	end)

	task.wait(0.2)
	isDashing = false
end

return Movement2DController
