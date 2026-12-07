local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")

local UI2DController = {}

local screenGui: ScreenGui
local heartFrames = {}
local coinLabel: TextLabel
local killCountLabel: TextLabel
local dashCooldownOverlay: Frame? = nil

function UI2DController.Init(movementCtrl, combatCtrl)
	print("[UI2DController] Initializing 1:1 Dungeon Slasher Pixel HUD...")

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PixelSlasherHUD"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = pGui

	-- ========================================================
	-- 1. TOP-LEFT: MENU, HEARTS, COIN COUNTER, BUFF [+]
	-- ========================================================
	local topLeftContainer = Instance.new("Frame")
	topLeftContainer.Name = "TopLeftHUD"
	topLeftContainer.Size = UDim2.new(0, 320, 0, 100)
	topLeftContainer.Position = UDim2.new(0, 16, 0, 14)
	topLeftContainer.BackgroundTransparency = 1
	topLeftContainer.Parent = screenGui

	-- [A] Menu Document Button (Square dark button with 3 lines)
	local menuBtn = Instance.new("TextButton")
	menuBtn.Name = "MenuButton"
	menuBtn.Size = UDim2.new(0, 42, 0, 42)
	menuBtn.Position = UDim2.new(0, 0, 0, 0)
	menuBtn.BackgroundColor3 = Color3.fromRGB(45, 43, 52)
	menuBtn.BorderSizePixel = 2
	menuBtn.BorderColor3 = Color3.fromRGB(90, 85, 105)
	menuBtn.Text = ""
	menuBtn.AutoButtonColor = true
	menuBtn.Parent = topLeftContainer

	local menuDoc = Instance.new("Frame")
	menuDoc.Size = UDim2.new(0, 22, 0, 26)
	menuDoc.Position = UDim2.new(0.5, -11, 0.5, -13)
	menuDoc.BackgroundColor3 = Color3.fromRGB(195, 195, 205)
	menuDoc.BorderSizePixel = 1
	menuDoc.BorderColor3 = Color3.fromRGB(20, 20, 25)
	menuDoc.Parent = menuBtn

	for i = 1, 3 do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(0, 14, 0, 2)
		line.Position = UDim2.new(0, 4, 0, 4 + (i - 1) * 6)
		line.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
		line.BorderSizePixel = 0
		line.Parent = menuDoc
	end

	-- [B] Buff [+] Square Button (Below Menu Button)
	local buffPlusBtn = Instance.new("TextButton")
	buffPlusBtn.Name = "BuffPlusButton"
	buffPlusBtn.Size = UDim2.new(0, 42, 0, 42)
	buffPlusBtn.Position = UDim2.new(0, 0, 0, 48)
	buffPlusBtn.BackgroundColor3 = Color3.fromRGB(45, 43, 52)
	buffPlusBtn.BorderSizePixel = 2
	buffPlusBtn.BorderColor3 = Color3.fromRGB(90, 85, 105)
	buffPlusBtn.Font = Enum.Font.Arcade
	buffPlusBtn.TextSize = 26
	buffPlusBtn.TextColor3 = Color3.fromRGB(215, 215, 225)
	buffPlusBtn.Text = "+"
	buffPlusBtn.Parent = topLeftContainer

	-- [C] Yellow/Golden Pixel Heart Containers (Beside Menu Button)
	local heartsContainer = Instance.new("Frame")
	heartsContainer.Name = "HeartsContainer"
	heartsContainer.Size = UDim2.new(0, 160, 0, 32)
	heartsContainer.Position = UDim2.new(0, 52, 0, 4)
	heartsContainer.BackgroundTransparency = 1
	heartsContainer.Parent = topLeftContainer

	local function createPixelHeart(xOffset: number, isHalf: boolean)
		local heartBox = Instance.new("Frame")
		heartBox.Size = UDim2.new(0, 28, 0, 28)
		heartBox.Position = UDim2.new(0, xOffset, 0, 0)
		heartBox.BackgroundTransparency = 1
		heartBox.Parent = heartsContainer

		local heartLabel = Instance.new("TextLabel")
		heartLabel.Size = UDim2.new(1, 0, 1, 0)
		heartLabel.BackgroundTransparency = 1
		heartLabel.Font = Enum.Font.Arcade
		heartLabel.TextSize = 28
		heartLabel.TextColor3 = isHalf and Color3.fromRGB(240, 150, 30) or Color3.fromRGB(255, 205, 35)
		heartLabel.TextStrokeColor3 = Color3.fromRGB(40, 20, 10)
		heartLabel.TextStrokeTransparency = 0
		heartLabel.Text = isHalf and "◐" or "♥"
		heartLabel.Parent = heartBox

		table.insert(heartFrames, heartLabel)
		return heartBox
	end

	createPixelHeart(0, false)   -- Heart 1 (Full Golden Heart)
	createPixelHeart(34, true)   -- Heart 2 (Half Golden Heart, like screenshot!)
	createPixelHeart(68, false)  -- Heart 3 (Reserve)

	-- [D] Gold Coin Counter (Beside Buff Button)
	local coinBox = Instance.new("Frame")
	coinBox.Name = "CoinBox"
	coinBox.Size = UDim2.new(0, 140, 0, 32)
	coinBox.Position = UDim2.new(0, 52, 0, 42)
	coinBox.BackgroundTransparency = 1
	coinBox.Parent = topLeftContainer

	local coinIcon = Instance.new("TextLabel")
	coinIcon.Size = UDim2.new(0, 24, 0, 24)
	coinIcon.Position = UDim2.new(0, 0, 0, 4)
	coinIcon.BackgroundColor3 = Color3.fromRGB(245, 185, 35)
	coinIcon.BorderSizePixel = 2
	coinIcon.BorderColor3 = Color3.fromRGB(90, 60, 10)
	coinIcon.Font = Enum.Font.Arcade
	coinIcon.TextSize = 14
	coinIcon.TextColor3 = Color3.fromRGB(70, 45, 10)
	coinIcon.Text = "$"
	coinIcon.Parent = coinBox

	coinLabel = Instance.new("TextLabel")
	coinLabel.Name = "CoinCount"
	coinLabel.Size = UDim2.new(0, 80, 0, 28)
	coinLabel.Position = UDim2.new(0, 30, 0, 2)
	coinLabel.BackgroundTransparency = 1
	coinLabel.Font = Enum.Font.Arcade
	coinLabel.TextSize = 22
	coinLabel.TextColor3 = Color3.fromRGB(255, 225, 120)
	coinLabel.TextStrokeColor3 = Color3.fromRGB(40, 25, 5)
	coinLabel.TextStrokeTransparency = 0
	coinLabel.TextXAlignment = Enum.TextXAlignment.Left
	coinLabel.Text = "10" -- Exactly matching screenshot!
	coinLabel.Parent = coinBox

	-- [E] Floating Purple Flask / Potion Buff Icon (Near Player Ledge, from screenshot)
	local potionIcon = Instance.new("Frame")
	potionIcon.Name = "PotionBuff"
	potionIcon.Size = UDim2.new(0, 26, 0, 32)
	potionIcon.Position = UDim2.new(0, 180, 0, 50)
	potionIcon.BackgroundColor3 = Color3.fromRGB(190, 75, 220)
	potionIcon.BorderSizePixel = 2
	potionIcon.BorderColor3 = Color3.fromRGB(50, 15, 60)
	potionIcon.Parent = topLeftContainer

	local cork = Instance.new("Frame")
	cork.Size = UDim2.new(0, 10, 0, 6)
	cork.Position = UDim2.new(0.5, -5, 0, -6)
	cork.BackgroundColor3 = Color3.fromRGB(165, 110, 65)
	cork.BorderSizePixel = 1
	cork.BorderColor3 = Color3.fromRGB(40, 20, 10)
	cork.Parent = potionIcon

	local potionGlow = Instance.new("Frame")
	potionGlow.Size = UDim2.new(0, 6, 0, 10)
	potionGlow.Position = UDim2.new(0, 4, 0, 6)
	potionGlow.BackgroundColor3 = Color3.fromRGB(245, 175, 255)
	potionGlow.BorderSizePixel = 0
	potionGlow.Parent = potionIcon

	-- ========================================================
	-- 2. TOP-RIGHT: MINIMAP, SKULL KILL COUNTER, PAUSE BUTTON
	-- ========================================================
	local topRightContainer = Instance.new("Frame")
	topRightContainer.Name = "TopRightHUD"
	topRightContainer.Size = UDim2.new(0, 240, 0, 120)
	topRightContainer.Position = UDim2.new(1, -250, 0, 14)
	topRightContainer.BackgroundTransparency = 1
	topRightContainer.Parent = screenGui

	-- [A] Version Watermark
	local verLabel = Instance.new("TextLabel")
	verLabel.Size = UDim2.new(0, 100, 0, 16)
	verLabel.Position = UDim2.new(1, -100, 0, 0)
	verLabel.BackgroundTransparency = 1
	verLabel.Font = Enum.Font.Arcade
	verLabel.TextSize = 12
	verLabel.TextColor3 = Color3.fromRGB(120, 120, 135)
	verLabel.TextXAlignment = Enum.TextXAlignment.Right
	verLabel.Text = "Ver. 0.70"
	verLabel.Parent = topRightContainer

	-- [B] Pause Button (Square with ||)
	local pauseBtn = Instance.new("TextButton")
	pauseBtn.Name = "PauseButton"
	pauseBtn.Size = UDim2.new(0, 34, 0, 34)
	pauseBtn.Position = UDim2.new(1, -34, 0, 20)
	pauseBtn.BackgroundColor3 = Color3.fromRGB(45, 43, 52)
	pauseBtn.BorderSizePixel = 2
	pauseBtn.BorderColor3 = Color3.fromRGB(90, 85, 105)
	pauseBtn.Font = Enum.Font.Arcade
	pauseBtn.TextSize = 18
	pauseBtn.TextColor3 = Color3.fromRGB(210, 210, 220)
	pauseBtn.Text = "||"
	pauseBtn.Parent = topRightContainer

	-- [C] Minimap Display Box (Dungeon Slasher room map)
	local mapBox = Instance.new("Frame")
	mapBox.Name = "MinimapFrame"
	mapBox.Size = UDim2.new(0, 140, 0, 68)
	mapBox.Position = UDim2.new(0, 20, 0, 20)
	mapBox.BackgroundColor3 = Color3.fromRGB(15, 16, 22)
	mapBox.BorderSizePixel = 2
	mapBox.BorderColor3 = Color3.fromRGB(60, 58, 72)
	mapBox.Parent = topRightContainer

	-- Room 1 (Explored, grey)
	local room1 = Instance.new("Frame")
	room1.Size = UDim2.new(0, 44, 0, 26)
	room1.Position = UDim2.new(0, 12, 0, 8)
	room1.BackgroundColor3 = Color3.fromRGB(45, 46, 56)
	room1.BorderSizePixel = 1
	room1.BorderColor3 = Color3.fromRGB(25, 26, 32)
	room1.Parent = mapBox

	-- Room 2 (Current Room, where hero is located)
	local room2 = Instance.new("Frame")
	room2.Size = UDim2.new(0, 54, 0, 34)
	room2.Position = UDim2.new(0, 60, 0, 18)
	room2.BackgroundColor3 = Color3.fromRGB(65, 68, 84)
	room2.BorderSizePixel = 1
	room2.BorderColor3 = Color3.fromRGB(30, 32, 40)
	room2.Parent = mapBox

	-- Player Icon on Minimap (Purple wolf indicator, matching screenshot!)
	local mapHeroIcon = Instance.new("Frame")
	mapHeroIcon.Size = UDim2.new(0, 14, 0, 14)
	mapHeroIcon.Position = UDim2.new(0.5, -7, 0.5, -7)
	mapHeroIcon.BackgroundColor3 = Color3.fromRGB(160, 70, 225)
	mapHeroIcon.BorderSizePixel = 1
	mapHeroIcon.BorderColor3 = Color3.fromRGB(255, 230, 80)
	mapHeroIcon.Parent = room2

	-- [D] Red Demon Skull + Kill Counter (Under Minimap)
	local killBox = Instance.new("Frame")
	killBox.Name = "KillCounterBox"
	killBox.Size = UDim2.new(0, 120, 0, 24)
	killBox.Position = UDim2.new(0, 36, 0, 94)
	killBox.BackgroundTransparency = 1
	killBox.Parent = topRightContainer

	local skullIcon = Instance.new("TextLabel")
	skullIcon.Size = UDim2.new(0, 22, 0, 22)
	skullIcon.Position = UDim2.new(0, 0, 0, 0)
	skullIcon.BackgroundTransparency = 1
	skullIcon.Font = Enum.Font.Arcade
	skullIcon.TextSize = 20
	skullIcon.TextColor3 = Color3.fromRGB(225, 45, 45) -- Crimson Demon Skull
	skullIcon.Text = "☠"
	skullIcon.Parent = killBox

	killCountLabel = Instance.new("TextLabel")
	killCountLabel.Size = UDim2.new(0, 80, 0, 22)
	killCountLabel.Position = UDim2.new(0, 26, 0, 0)
	killCountLabel.BackgroundTransparency = 1
	killCountLabel.Font = Enum.Font.Arcade
	killCountLabel.TextSize = 18
	killCountLabel.TextColor3 = Color3.fromRGB(240, 240, 245)
	killCountLabel.TextXAlignment = Enum.TextXAlignment.Left
	killCountLabel.Text = "173" -- Matching screenshot!
	killCountLabel.Parent = killBox

	-- ========================================================
	-- 3. BOTTOM-RIGHT: MOBILE TOUCH CIRCULAR ACTION BUTTONS
	-- ========================================================
	local actionButtonsContainer = Instance.new("Frame")
	actionButtonsContainer.Name = "ActionButtons"
	actionButtonsContainer.Size = UDim2.new(0, 220, 0, 150)
	actionButtonsContainer.Position = UDim2.new(1, -230, 1, -160)
	actionButtonsContainer.BackgroundTransparency = 1
	actionButtonsContainer.Parent = screenGui

	-- Helper to make circular arcade action button
	local function makeActionButton(name: string, size: number, x: number, y: number, iconText: string, subText: string)
		local btn = Instance.new("ImageButton")
		btn.Name = name
		btn.Size = UDim2.new(0, size, 0, size)
		btn.Position = UDim2.new(0, x, 0, y)
		btn.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
		btn.BackgroundTransparency = 0.35
		btn.BorderSizePixel = 2
		btn.BorderColor3 = Color3.fromRGB(110, 115, 135)
		btn.AutoButtonColor = true
		btn.Parent = actionButtonsContainer

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0) -- Circular touch button
		corner.Parent = btn

		local icon = Instance.new("TextLabel")
		icon.Size = UDim2.new(1, 0, 0.65, 0)
		icon.Position = UDim2.new(0, 0, 0.1, 0)
		icon.BackgroundTransparency = 1
		icon.Font = Enum.Font.Arcade
		icon.TextSize = math.floor(size * 0.42)
		icon.TextColor3 = Color3.fromRGB(245, 245, 250)
		icon.Text = iconText
		icon.Parent = btn

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0.3, 0)
		sub.Position = UDim2.new(0, 0, 0.65, 0)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Arcade
		sub.TextSize = 11
		sub.TextColor3 = Color3.fromRGB(180, 185, 200)
		sub.Text = subText
		sub.Parent = btn

		return btn
	end

	-- 1. Dash Button (Left of attack)
	local dashBtn = makeActionButton("DashBtn", 56, 10, 75, "»»", "[Q/Shift]")
	dashCooldownOverlay = Instance.new("Frame")
	dashCooldownOverlay.Size = UDim2.new(1, 0, 1, 0)
	dashCooldownOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	dashCooldownOverlay.BackgroundTransparency = 1
	dashCooldownOverlay.Parent = dashBtn
	local dashOverlayCorner = Instance.new("UICorner")
	dashOverlayCorner.CornerRadius = UDim.new(1, 0)
	dashOverlayCorner.Parent = dashCooldownOverlay

	-- 2. Attack / Slash Button (Center large button)
	local attackBtn = makeActionButton("AttackBtn", 72, 80, 60, "⚔", "[F/LClick]")

	-- 3. Jump Button (Above/Right)
	local jumpBtn = makeActionButton("JumpBtn", 58, 150, 10, "▲", "[Space]")

	-- Bind Button Clicks
	dashBtn.MouseButton1Click:Connect(function()
		if movementCtrl and movementCtrl.Dash then
			movementCtrl.Dash()
		end
	end)

	attackBtn.MouseButton1Click:Connect(function()
		if combatCtrl and combatCtrl.ExecutePixelSlash then
			combatCtrl.ExecutePixelSlash()
		end
	end)

	jumpBtn.MouseButton1Click:Connect(function()
		local char = player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Jump = true end
		end
	end)

	-- Tactile feedback when player presses keyboard keys
	UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if input.KeyCode == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
			attackBtn.BackgroundColor3 = Color3.fromRGB(90, 45, 120)
			task.delay(0.12, function()
				attackBtn.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
			end)
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftShift then
			dashBtn.BackgroundColor3 = Color3.fromRGB(50, 120, 180)
			task.delay(0.12, function()
				dashBtn.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
			end)
		elseif input.KeyCode == Enum.KeyCode.Space then
			jumpBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 80)
			task.delay(0.12, function()
				jumpBtn.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
			end)
		end
	end)

	-- Connect Dash Cooldown Feedback
	if movementCtrl and movementCtrl.OnDash then
		movementCtrl.OnDash(function(cd)
			if dashCooldownOverlay then
				dashCooldownOverlay.BackgroundTransparency = 0.5
				local tw = TweenService:Create(dashCooldownOverlay, TweenInfo.new(cd, Enum.EasingStyle.Linear), {
					BackgroundTransparency = 1
				})
				tw:Play()
			end
		end)
	end

	-- Connect Health Tracking
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 5) :: Humanoid
		if hum then
			local function updateHearts()
				local hpRatio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
				if #heartFrames >= 2 then
					if hpRatio > 0.66 then
						heartFrames[1].Text = "♥"
						heartFrames[2].Text = "♥"
					elseif hpRatio > 0.33 then
						heartFrames[1].Text = "♥"
						heartFrames[2].Text = "◐" -- Half heart like screenshot!
					else
						heartFrames[1].Text = "◐"
						heartFrames[2].Text = "♡"
					end
				end
			end
			updateHearts()
			hum.HealthChanged:Connect(updateHearts)
		end
	end)
end

function UI2DController.AddCoin(amount: number)
	if coinLabel then
		local current = tonumber(coinLabel.Text) or 10
		coinLabel.Text = tostring(current + amount)
	end
end

function UI2DController.IncrementKill()
	if killCountLabel then
		local current = tonumber(killCountLabel.Text) or 173
		killCountLabel.Text = tostring(current + 1)
	end
end

return UI2DController
