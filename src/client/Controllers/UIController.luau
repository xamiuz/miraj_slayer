local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatsConfig = require(Shared.Config.StatsConfig)
local Remotes = require(Shared.Network.Remotes)

local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")

local UIController = {}
local currentStats = nil
local TargetController: any
local CombatController: any

local screenGui: ScreenGui
local hpBarFill: Frame
local hpText: TextLabel
local mpBarFill: Frame
local mpText: TextLabel
local expBarFill: Frame
local levelLabel: TextLabel

local targetFrame: Frame
local targetNameLabel: TextLabel
local targetHpFill: Frame
local targetHpText: TextLabel

local statWindow: Frame
local statRows = {}
local statPointsLabel: TextLabel

function UIController.Init(targetCtrl, combatCtrl)
	TargetController = targetCtrl
	CombatController = combatCtrl

	UIController.CreateUI()
	UIController.ConnectEvents()
end

function UIController.CreateUI()
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ToramHUD"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = pGui

	-- ========================================================
	-- 1. PLAYER STATUS HUD (TOP-LEFT)
	-- ========================================================
	local playerCard = Instance.new("Frame")
	playerCard.Name = "PlayerCard"
	playerCard.Size = UDim2.new(0, 260, 0, 72)
	playerCard.Position = UDim2.new(0, 16, 0, 80)
	playerCard.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	playerCard.BorderSizePixel = 0
	playerCard.Parent = screenGui

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 6)
	cardCorner.Parent = playerCard

	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.fromRGB(50, 56, 70)
	cardStroke.Thickness = 1.2
	cardStroke.Parent = playerCard

	-- Level Badge
	levelLabel = Instance.new("TextLabel")
	levelLabel.Name = "LevelLabel"
	levelLabel.Size = UDim2.new(0, 48, 0, 24)
	levelLabel.Position = UDim2.new(0, 8, 0, 8)
	levelLabel.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
	levelLabel.TextColor3 = Color3.fromRGB(255, 215, 80)
	levelLabel.Font = Enum.Font.GothamBold
	levelLabel.TextSize = 12
	levelLabel.Text = "Lv. 1"
	levelLabel.Parent = playerCard

	local lvlCorner = Instance.new("UICorner")
	lvlCorner.CornerRadius = UDim.new(0, 4)
	lvlCorner.Parent = levelLabel

	-- Player Name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(0, 180, 0, 20)
	nameLabel.Position = UDim2.new(0, 62, 0, 10)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextColor3 = Color3.fromRGB(240, 240, 240)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 13
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Text = player.DisplayName
	nameLabel.Parent = playerCard

	-- HP Bar Background
	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(0, 188, 0, 12)
	hpBg.Position = UDim2.new(0, 62, 0, 32)
	hpBg.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
	hpBg.BorderSizePixel = 0
	hpBg.Parent = playerCard

	local hpCorner = Instance.new("UICorner")
	hpCorner.CornerRadius = UDim.new(0, 3)
	hpCorner.Parent = hpBg

	hpBarFill = Instance.new("Frame")
	hpBarFill.Size = UDim2.new(1, 0, 1, 0)
	hpBarFill.BackgroundColor3 = Color3.fromRGB(46, 204, 113) -- Toram Vibrant HP Green
	hpBarFill.BorderSizePixel = 0
	hpBarFill.Parent = hpBg

	local hpFillCorner = Instance.new("UICorner")
	hpFillCorner.CornerRadius = UDim.new(0, 3)
	hpFillCorner.Parent = hpBarFill

	hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 10
	hpText.Text = "500 / 500 HP"
	hpText.Parent = hpBg

	-- MP Bar Background (Toram Blue segmented)
	local mpBg = Instance.new("Frame")
	mpBg.Size = UDim2.new(0, 188, 0, 12)
	mpBg.Position = UDim2.new(0, 62, 0, 48)
	mpBg.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
	mpBg.BorderSizePixel = 0
	mpBg.Parent = playerCard

	local mpCorner = Instance.new("UICorner")
	mpCorner.CornerRadius = UDim.new(0, 3)
	mpCorner.Parent = mpBg

	mpBarFill = Instance.new("Frame")
	mpBarFill.Size = UDim2.new(1, 0, 1, 0)
	mpBarFill.BackgroundColor3 = Color3.fromRGB(52, 152, 219) -- Toram MP Cyan/Blue
	mpBarFill.BorderSizePixel = 0
	mpBarFill.Parent = mpBg

	local mpFillCorner = Instance.new("UICorner")
	mpFillCorner.CornerRadius = UDim.new(0, 3)
	mpFillCorner.Parent = mpBarFill

	mpText = Instance.new("TextLabel")
	mpText.Size = UDim2.new(1, 0, 1, 0)
	mpText.BackgroundTransparency = 1
	mpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	mpText.Font = Enum.Font.GothamBold
	mpText.TextSize = 10
	mpText.Text = "1000 / 1000 MP"
	mpText.Parent = mpBg

	-- EXP thin bar
	local expBg = Instance.new("Frame")
	expBg.Size = UDim2.new(1, 0, 0, 3)
	expBg.Position = UDim2.new(0, 0, 1, -3)
	expBg.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
	expBg.BorderSizePixel = 0
	expBg.Parent = playerCard

	expBarFill = Instance.new("Frame")
	expBarFill.Size = UDim2.new(0, 0, 1, 0)
	expBarFill.BackgroundColor3 = Color3.fromRGB(241, 196, 15) -- Gold
	expBarFill.BorderSizePixel = 0
	expBarFill.Parent = expBg

	-- ========================================================
	-- 2. TARGET HUD (TOP-CENTER)
	-- ========================================================
	targetFrame = Instance.new("Frame")
	targetFrame.Name = "TargetFrame"
	targetFrame.Size = UDim2.new(0, 280, 0, 48)
	targetFrame.Position = UDim2.new(0.5, -140, 0, 16)
	targetFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	targetFrame.BorderSizePixel = 0
	targetFrame.Visible = false
	targetFrame.Parent = screenGui

	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 6)
	tCorner.Parent = targetFrame

	local tStroke = Instance.new("UIStroke")
	tStroke.Color = Color3.fromRGB(200, 60, 60)
	tStroke.Thickness = 1.2
	tStroke.Parent = targetFrame

	targetNameLabel = Instance.new("TextLabel")
	targetNameLabel.Size = UDim2.new(1, -20, 0, 20)
	targetNameLabel.Position = UDim2.new(0, 10, 0, 4)
	targetNameLabel.BackgroundTransparency = 1
	targetNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	targetNameLabel.Font = Enum.Font.GothamBold
	targetNameLabel.TextSize = 12
	targetNameLabel.Text = "Target"
	targetNameLabel.Parent = targetFrame

	local targetHpBg = Instance.new("Frame")
	targetHpBg.Size = UDim2.new(1, -20, 0, 12)
	targetHpBg.Position = UDim2.new(0, 10, 0, 26)
	targetHpBg.BackgroundColor3 = Color3.fromRGB(40, 42, 50)
	targetHpBg.BorderSizePixel = 0
	targetHpBg.Parent = targetFrame

	local targetHpBgCorner = Instance.new("UICorner")
	targetHpBgCorner.CornerRadius = UDim.new(0, 3)
	targetHpBgCorner.Parent = targetHpBg

	targetHpFill = Instance.new("Frame")
	targetHpFill.Size = UDim2.new(1, 0, 1, 0)
	targetHpFill.BackgroundColor3 = Color3.fromRGB(231, 76, 60)
	targetHpFill.BorderSizePixel = 0
	targetHpFill.Parent = targetHpBg

	local targetFillCorner = Instance.new("UICorner")
	targetFillCorner.CornerRadius = UDim.new(0, 3)
	targetFillCorner.Parent = targetHpFill

	targetHpText = Instance.new("TextLabel")
	targetHpText.Size = UDim2.new(1, 0, 1, 0)
	targetHpText.BackgroundTransparency = 1
	targetHpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	targetHpText.Font = Enum.Font.GothamBold
	targetHpText.TextSize = 9
	targetHpText.Text = "100%"
	targetHpText.Parent = targetHpBg

	-- ========================================================
	-- 3. ACTION & SKILL BAR (BOTTOM-RIGHT)
	-- ========================================================
	local actionBar = Instance.new("Frame")
	actionBar.Name = "ActionBar"
	actionBar.Size = UDim2.new(0, 360, 0, 68)
	actionBar.Position = UDim2.new(1, -380, 1, -84)
	actionBar.BackgroundTransparency = 1
	actionBar.Parent = screenGui

	local function createActionButton(name: string, keyText: string, color: Color3, onClick: () -> ())
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.new(0, 64, 0, 60)
		btn.BackgroundColor3 = Color3.fromRGB(22, 25, 32)
		btn.Text = ""
		btn.Parent = actionBar

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn

		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = 1.4
		stroke.Parent = btn

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, 0, 0, 24)
		title.Position = UDim2.new(0, 0, 0, 6)
		title.BackgroundTransparency = 1
		title.TextColor3 = Color3.fromRGB(240, 240, 240)
		title.Font = Enum.Font.GothamBold
		title.TextSize = 10
		title.Text = name
		title.Parent = btn

		local keyLbl = Instance.new("TextLabel")
		keyLbl.Size = UDim2.new(1, 0, 0, 18)
		keyLbl.Position = UDim2.new(0, 0, 0, 32)
		keyLbl.BackgroundTransparency = 1
		keyLbl.TextColor3 = color
		keyLbl.Font = Enum.Font.GothamBlack
		keyLbl.TextSize = 13
		keyLbl.Text = "[" .. keyText .. "]"
		keyLbl.Parent = btn

		btn.MouseButton1Click:Connect(onClick)
		return btn
	end

	local btnAttack = createActionButton("Attack", "F", Color3.fromRGB(240, 90, 80), function()
		CombatController.ExecuteNormalAttack()
	end)
	btnAttack.Position = UDim2.new(0, 0, 0, 0)

	local btnSkill1 = createActionButton("Hard Hit", "1", Color3.fromRGB(255, 180, 50), function()
		CombatController.ExecuteSkill("HardHit")
	end)
	btnSkill1.Position = UDim2.new(0, 72, 0, 0)

	local btnSkill2 = createActionButton("Astute", "2", Color3.fromRGB(240, 100, 160), function()
		CombatController.ExecuteSkill("Astute")
	end)
	btnSkill2.Position = UDim2.new(0, 144, 0, 0)

	local btnSkill3 = createActionButton("Sonic Wave", "3", Color3.fromRGB(90, 210, 240), function()
		CombatController.ExecuteSkill("SonicWave")
	end)
	btnSkill3.Position = UDim2.new(0, 216, 0, 0)

	local btnStats = createActionButton("Status", "C", Color3.fromRGB(120, 220, 120), function()
		UIController.ToggleStatWindow()
	end)
	btnStats.Position = UDim2.new(0, 288, 0, 0)

	-- ========================================================
	-- 4. CHARACTER STATUS WINDOW (TORAM STAT DISTRIBUTION)
	-- ========================================================
	statWindow = Instance.new("Frame")
	statWindow.Name = "StatWindow"
	statWindow.Size = UDim2.new(0, 280, 0, 310)
	statWindow.Position = UDim2.new(0.5, -140, 0.5, -155)
	statWindow.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	statWindow.BorderSizePixel = 0
	statWindow.Visible = false
	statWindow.Parent = screenGui

	local swCorner = Instance.new("UICorner")
	swCorner.CornerRadius = UDim.new(0, 8)
	swCorner.Parent = statWindow

	local swStroke = Instance.new("UIStroke")
	swStroke.Color = Color3.fromRGB(70, 78, 98)
	swStroke.Thickness = 1.5
	swStroke.Parent = statWindow

	local swTitle = Instance.new("TextLabel")
	swTitle.Size = UDim2.new(1, 0, 0, 36)
	swTitle.BackgroundTransparency = 1
	swTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	swTitle.Font = Enum.Font.GothamBold
	swTitle.TextSize = 14
	swTitle.Text = "Character Status"
	swTitle.Parent = statWindow

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 26, 0, 26)
	closeBtn.Position = UDim2.new(1, -32, 0, 6)
	closeBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 55)
	closeBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Text = "X"
	closeBtn.TextSize = 12
	closeBtn.Parent = statWindow

	local cbCorner = Instance.new("UICorner")
	cbCorner.CornerRadius = UDim.new(0, 4)
	cbCorner.Parent = closeBtn

	closeBtn.MouseButton1Click:Connect(function()
		statWindow.Visible = false
	end)

	statPointsLabel = Instance.new("TextLabel")
	statPointsLabel.Size = UDim2.new(1, -24, 0, 22)
	statPointsLabel.Position = UDim2.new(0, 12, 0, 40)
	statPointsLabel.BackgroundTransparency = 1
	statPointsLabel.TextColor3 = Color3.fromRGB(255, 215, 80)
	statPointsLabel.Font = Enum.Font.GothamBold
	statPointsLabel.TextSize = 12
	statPointsLabel.TextXAlignment = Enum.TextXAlignment.Left
	statPointsLabel.Text = "Stat Points: 0"
	statPointsLabel.Parent = statWindow

	local statsList = { "STR", "DEX", "INT", "AGI", "VIT" }
	local statDescriptions = {
		STR = "Menaikkan ATK & ASPD",
		DEX = "Menaikkan ATK & HIT",
		INT = "Menaikkan MATK & MaxMP",
		AGI = "Menaikkan ASPD & FLEE",
		VIT = "Menaikkan MaxHP & DEF"
	}

	local yOffset = 70
	for _, stat in ipairs(statsList) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -24, 0, 38)
		row.Position = UDim2.new(0, 12, 0, yOffset)
		row.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
		row.BorderSizePixel = 0
		row.Parent = statWindow

		local rCorner = Instance.new("UICorner")
		rCorner.CornerRadius = UDim.new(0, 4)
		rCorner.Parent = row

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0, 40, 0, 20)
		nameLbl.Position = UDim2.new(0, 8, 0, 4)
		nameLbl.BackgroundTransparency = 1
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 12
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Text = stat
		nameLbl.Parent = row

		local descLbl = Instance.new("TextLabel")
		descLbl.Size = UDim2.new(0, 130, 0, 14)
		descLbl.Position = UDim2.new(0, 8, 0, 20)
		descLbl.BackgroundTransparency = 1
		descLbl.TextColor3 = Color3.fromRGB(150, 155, 170)
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 9
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.Text = statDescriptions[stat]
		descLbl.Parent = row

		local valLbl = Instance.new("TextLabel")
		valLbl.Size = UDim2.new(0, 40, 1, 0)
		valLbl.Position = UDim2.new(1, -80, 0, 0)
		valLbl.BackgroundTransparency = 1
		valLbl.TextColor3 = Color3.fromRGB(240, 240, 240)
		valLbl.Font = Enum.Font.GothamBold
		valLbl.TextSize = 13
		valLbl.Text = "5"
		valLbl.Parent = row

		local addBtn = Instance.new("TextButton")
		addBtn.Size = UDim2.new(0, 26, 0, 26)
		addBtn.Position = UDim2.new(1, -32, 0, 6)
		addBtn.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
		addBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		addBtn.Font = Enum.Font.GothamBold
		addBtn.Text = "+"
		addBtn.TextSize = 14
		addBtn.Parent = row

		local abCorner = Instance.new("UICorner")
		abCorner.CornerRadius = UDim.new(0, 4)
		abCorner.Parent = addBtn

		addBtn.MouseButton1Click:Connect(function()
			local distributeRemote = Remotes.GetRemoteEvent("DistributeStat")
			distributeRemote:FireServer(stat)
		end)

		statRows[stat] = {
			ValLabel = valLbl,
			AddButton = addBtn
		}

		yOffset += 44
	end
end

function UIController.ToggleStatWindow()
	statWindow.Visible = not statWindow.Visible
end

function UIController.ConnectEvents()
	local statsUpdatedRemote = Remotes.GetRemoteEvent("StatsUpdated")
	local damageDealtRemote = Remotes.GetRemoteEvent("DamageDealt")

	statsUpdatedRemote.OnClientEvent:Connect(function(data)
		currentStats = data
		UIController.UpdatePlayerStats(data)
	end)

	damageDealtRemote.OnClientEvent:Connect(function(payload)
		UIController.SpawnDamageIndicator(payload)
	end)

	TargetController.OnTargetChanged(function(target: Model?)
		UIController.UpdateTargetHUD(target)
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.C then
			UIController.ToggleStatWindow()
		end
	end)
end

function UIController.UpdatePlayerStats(data)
	levelLabel.Text = "Lv. " .. data.Level

	local hpRatio = math.clamp(data.CurrentHP / data.MaxHP, 0, 1)
	hpBarFill.Size = UDim2.new(hpRatio, 0, 1, 0)
	hpText.Text = data.CurrentHP .. " / " .. data.MaxHP .. " HP"

	local mpRatio = math.clamp(data.CurrentMP / data.MaxMP, 0, 1)
	mpBarFill.Size = UDim2.new(mpRatio, 0, 1, 0)
	mpText.Text = data.CurrentMP .. " / " .. data.MaxMP .. " MP"

	local expRatio = math.clamp(data.Exp / data.ExpMax, 0, 1)
	expBarFill.Size = UDim2.new(expRatio, 0, 1, 0)

	statPointsLabel.Text = "Stat Points: " .. data.StatPoints
	for stat, row in pairs(statRows) do
		row.ValLabel.Text = tostring(data[stat] or 0)
		row.AddButton.Visible = (data.StatPoints > 0)
	end
end

function UIController.UpdateTargetHUD(target: Model?)
	if not target or not target.PrimaryPart then
		targetFrame.Visible = false
		return
	end

	targetFrame.Visible = true
	local hum = target:FindFirstChild("Humanoid") :: Humanoid
	local name = target.Name

	targetNameLabel.Text = name
	if hum then
		local ratio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
		targetHpFill.Size = UDim2.new(ratio, 0, 1, 0)
		targetHpText.Text = math.floor(ratio * 100) .. "%"
	end
end

function UIController.SpawnDamageIndicator(payload)
	local targetPart = payload.TargetPart
	if not targetPart or not targetPart.Parent then return end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "DamageIndicator"
	billboard.Size = UDim2.new(0, 100, 0, 30)
	billboard.StudsOffset = Vector3.new(math.random(-1, 1), 2 + (math.random(0, 10) / 10), math.random(-1, 1))
	billboard.AlwaysOnTop = true
	billboard.Parent = targetPart

	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, 0, 1, 0)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBlack
	text.TextSize = payload.IsCrit and 22 or 16
	text.Text = (payload.IsCrit and "CRIT! " or "") .. tostring(payload.Damage)
	text.TextColor3 = payload.IsCrit and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(255, 255, 255)
	text.TextStrokeTransparency = 0.2
	text.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	text.Parent = billboard

	local tween = TweenService:Create(billboard, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = billboard.StudsOffset + Vector3.new(0, 3, 0)
	})
	local fade = TweenService:Create(text, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 1,
		TextStrokeTransparency = 1
	})

	tween:Play()
	fade:Play()

	fade.Completed:Connect(function()
		billboard:Destroy()
	end)
end

return UIController
