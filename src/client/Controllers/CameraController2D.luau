local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local CameraController2D = {}
local shakeOffset = Vector3.zero
local shakeTimeLeft = 0
local shakeIntensity = 0

function CameraController2D.Init()
	print("[CameraController2D] Initializing 2D Side-Scroller Camera...")

	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 48

	RunService.RenderStepped:Connect(function(dt)
		local char = player.Character
		if not char then return end

		local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart
		if not hrp then return end

		-- Calculate screen shake decay
		if shakeTimeLeft > 0 then
			shakeTimeLeft -= dt
			shakeOffset = Vector3.new(
				(math.random() - 0.5) * 2 * shakeIntensity,
				(math.random() - 0.5) * 2 * shakeIntensity,
				0
			)
		else
			shakeOffset = Vector3.zero
		end

		-- Side-scroller camera: Position at (Player.X, Player.Y + offset, Z = 19)
		-- Perfectly framed 1:1 with Dungeon Slasher screenshot
		local targetY = math.clamp(hrp.Position.Y + 2.2, 4.5, 30)
		local targetX = math.clamp(hrp.Position.X, -60, 60)

		local desiredPos = Vector3.new(targetX, targetY, 19) + shakeOffset
		local lookTarget = Vector3.new(targetX, targetY, 0)

		-- Smooth spring lerp
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(desiredPos, lookTarget), math.clamp(dt * 14, 0, 1))
	end)
end

function CameraController2D.Shake(intensity: number, duration: number)
	shakeIntensity = intensity
	shakeTimeLeft = duration
end

return CameraController2D
