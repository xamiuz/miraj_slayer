local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local SpriteAnimationController = {}

function SpriteAnimationController.Init()
	RunService.RenderStepped:Connect(function()
		local char = player.Character
		if not char then return end

		local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart
		local hum = char:FindFirstChild("Humanoid") :: Humanoid
		if not hrp or not hum then return end

		local bb = hrp:FindFirstChild("AnimeSpriteGui") :: BillboardGui
		if not bb then return end

		local img = bb:FindFirstChild("SpriteImage") :: ImageLabel
		if not img then return end

		local moveSpeed = hum.MoveDirection.Magnitude

		-- 1. Walking Step Bob Animation (Like Growtopia / 2.5D RPGs)
		if moveSpeed > 0.1 then
			local bob = math.sin(tick() * 14) * 0.22
			bb.StudsOffset = Vector3.new(0, 0.4 + math.abs(bob), 0)
		else
			-- Gentle breathing idle
			local idle = math.sin(tick() * 3) * 0.05
			bb.StudsOffset = Vector3.new(0, 0.4 + idle, 0)
		end

		-- 2. Directional Horizontal Flip (Facing Left vs Right)
		if moveSpeed > 0.1 then
			local camCFrame = camera.CFrame
			local rightVector = camCFrame.RightVector
			local dot = hum.MoveDirection:Dot(rightVector)

			if dot > 0.2 then
				-- Moving Right: Normal orientation
				img.Size = UDim2.new(1, 0, 1, 0)
				img.Position = UDim2.new(0, 0, 0, 0)
			elseif dot < -0.2 then
				-- Moving Left: Flip horizontally
				img.Size = UDim2.new(-1, 0, 1, 0)
				img.Position = UDim2.new(1, 0, 0, 0)
			end
		end
	end)
end

return SpriteAnimationController
