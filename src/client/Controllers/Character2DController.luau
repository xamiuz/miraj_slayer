local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Character2DController = {}

local spriteGui: BillboardGui? = nil
local spriteImage: ImageLabel? = nil
local Movement2DController: any = nil

-- Authentic 16-Bit Pixel Art Dark Slasher Sprite
-- Nearest-neighbor pixelated sampling ensures sharp razor edges, no blur!
local PIXEL_SPRITE_IDS = {
	Idle = "rbxassetid://15807477588",   -- Dark Fantasy Pixel Slasher Knight
	Alt = "rbxassetid://13344432474",
}

local function hideDefaultRoblox3D(char: Model)
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			if desc.Name ~= "HumanoidRootPart" then
				desc.Transparency = 1
				desc.LocalTransparencyModifier = 1
				desc.CastShadow = false
				desc.CanCollide = false
			end
		elseif desc:IsA("Decal") or desc:IsA("Texture") then
			desc.Transparency = 1
		elseif desc:IsA("Accessory") or desc:IsA("Shirt") or desc:IsA("Pants") or desc:IsA("ShirtGraphic") then
			desc:Destroy()
		end
	end

	local oldRig = char:FindFirstChild("AnimeVRoidRig")
	if oldRig then oldRig:Destroy() end
	local oldSword = char:FindFirstChild("ToramSword")
	if oldSword then oldSword:Destroy() end
end

local function setupPixelSprite(char: Model)
	local hrp = char:WaitForChild("HumanoidRootPart", 5) :: BasePart
	if not hrp then return end

	hideDefaultRoblox3D(char)

	-- Teleport onto the wooden bridge platform if spawned out of bounds
	if hrp.Position.Y < 3.0 or math.abs(hrp.Position.Z) > 1.0 then
		hrp.CFrame = CFrame.new(10, 6.2, 0)
	end

	local old = hrp:FindFirstChild("DungeonPixelSprite")
	if old then old:Destroy() end

	spriteGui = Instance.new("BillboardGui")
	spriteGui.Name = "DungeonPixelSprite"
	spriteGui.Adornee = hrp
	spriteGui.Size = UDim2.new(5.0, 0, 5.8, 0)
	spriteGui.StudsOffset = Vector3.new(0, 0.4, 0)
	spriteGui.AlwaysOnTop = false
	-- LightInfluence = 0 is CRITICAL for true 2D pixel art: immune to 3D lighting artifacts!
	spriteGui.LightInfluence = 0
	spriteGui.Parent = hrp

	local frame = Instance.new("Frame")
	frame.Name = "PixelContainer"
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundTransparency = 1
	frame.Parent = spriteGui

	-- Name Tag above Character (Font.Arcade, pixel style like the user's reference!)
	local nameTag = Instance.new("TextLabel")
	nameTag.Name = "PixelPlayerName"
	nameTag.Size = UDim2.new(1, 0, 0, 16)
	nameTag.Position = UDim2.new(0, 0, 0, -20)
	nameTag.BackgroundTransparency = 1
	nameTag.Font = Enum.Font.Arcade
	nameTag.TextSize = 14
	nameTag.TextColor3 = Color3.fromRGB(255, 230, 90) -- Pixel gold text
	nameTag.TextStrokeColor3 = Color3.fromRGB(20, 15, 25)
	nameTag.TextStrokeTransparency = 0
	nameTag.Text = player.DisplayName
	nameTag.Parent = frame

	spriteImage = Instance.new("ImageLabel")
	spriteImage.Name = "PixelSpriteGraphic"
	spriteImage.Size = UDim2.new(1, 0, 1, 0)
	spriteImage.Position = UDim2.new(0, 0, 0, 0)
	spriteImage.BackgroundTransparency = 1
	spriteImage.Image = PIXEL_SPRITE_IDS.Idle
	spriteImage.ScaleType = Enum.ScaleType.Fit
	-- CRITICAL FOR PIXEL ART: Pixelated ResampleMode prevents blurry anti-aliasing
	spriteImage.ResampleMode = Enum.ResamplerMode.Pixelated
	spriteImage.Parent = frame

	if Movement2DController then
		Character2DController.SetFacing(Movement2DController.GetFacingDirection())
	end
end

function Character2DController.SetFacing(dir: number)
	if not spriteImage then return end
	if dir == 1 then
		spriteImage.Size = UDim2.new(1, 0, 1, 0)
		spriteImage.Position = UDim2.new(0, 0, 0, 0)
	else
		-- Horizontal 1-bit pixel flip
		spriteImage.Size = UDim2.new(-1, 0, 1, 0)
		spriteImage.Position = UDim2.new(1, 0, 0, 0)
	end
end

function Character2DController.Init(movementCtrl)
	Movement2DController = movementCtrl
	print("[Character2DController] Initializing Authentic 16-Bit Pixel Art Sprite Character...")

	player.CharacterAdded:Connect(function(char)
		task.wait(0.1)
		setupPixelSprite(char)
	end)

	if player.Character then
		setupPixelSprite(player.Character)
	end

	Movement2DController.OnFacingChanged(function(dir)
		Character2DController.SetFacing(dir)
	end)

	-- Stepped 8 FPS Arcade Pixel Bobbing (Walk / Idle animation)
	local lastStepTime = 0
	local animStep = 0

	RunService.RenderStepped:Connect(function()
		local char = player.Character
		if not char or not spriteGui then return end

		hideDefaultRoblox3D(char)

		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart
		if not hum or not hrp then return end

		-- Clamp Z position strictly to 0
		if math.abs(hrp.Position.Z) > 0.05 then
			hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y, 0)
		end

		local now = tick()
		if now - lastStepTime > 0.125 then -- 8 FPS retro step rate
			lastStepTime = now
			animStep = (animStep + 1) % 4

			local isMoving = math.abs(hrp.AssemblyLinearVelocity.X) > 1.0
			local bobAmount = isMoving and ((animStep % 2 == 0) and 0.18 or -0.18) or ((animStep % 2 == 0) and 0.06 or -0.06)
			spriteGui.StudsOffset = Vector3.new(0, 0.4 + bobAmount, 0)
		end
	end)
end

return Character2DController
