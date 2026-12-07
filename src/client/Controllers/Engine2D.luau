--!strict
-- ========================================================
-- DUNGEON SLASHER 2D: ANIME PIXEL ART ROGUELIKE ENGINE
-- 100% Procedural Native Luau Geometry - Zero Image Cutouts
-- Fast-Paced Hack & Slash + Double Jump + Swept Collision
-- ========================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local CombatTactics = require(script.Parent:WaitForChild("CombatTactics"))

local Engine2D = {}
Engine2D.__index = Engine2D

-- Configuration Constants (Snappy Hack & Slash Tuning)
local GRAVITY = 1350
local JUMP_FORCE = -500
local WALK_SPEED = 295
local DASH_SPEED = 740
local DASH_DURATION = 0.15
local MAX_JUMPS = 2

-- Game State
local p = {
	x = 240,
	y = 390,
	vx = 0,
	vy = 0,
	lungeVx = 0,
	w = 96,
	h = 92,
	invulnTimer = 0,
	facing = 1,
	grounded = false,
	jumpsLeft = MAX_JUMPS,
	isDashing = false,
	dashTimer = 0,
	stamina = 4,
	maxStamina = 4,
	zone = "village", -- "village" (Safe Hub) or "dungeon" (Procedural Roguelike)
	runRoom = 1,
	runXp = 0,
	runCoins = 0,
	hp = 100,
	maxHp = 100,
	baseMaxHp = 100,
	shields = 1,
	combo = 0,
	lastAttack = 0,
	attackCooldown = 0.28,
	dashCooldown = 0.75,
	physAtk = 100,
	skillDmgMult = 1.0,
	critRate = 0.10,
	parryTimer = 0,
	parryCooldown = 0,
	ultCooldown = 0,
	kills = 0,
	coins = 100,
	level = 1,
	maxLevel = 20,
	exp = 0,
	maxExp = 100,
	sp = 0,
	statPoints = 0,
	stats = { STR = 5, VIT = 5, AGI = 5, ARC = 5 },
	classId = "Knight", -- "Knight", "AstralVanguard", "GrandTemplar", "CrimsonLord"
	className = "White Knight",
	dpadX = 0,
	isPaused = false,
	godMode = false,
	oneHitKill = false,
}

local skills = {
	vanguard = { t1 = 0, t2 = 0, t3 = 0 },
	templar  = { t1 = 0, t2 = 0, t3 = 0 },
	crimson  = { t1 = 0, t2 = 0, t3 = 0 },
}

local xpOrbs = {}
local energyWaves = {}
local visorPixels: { Frame } = {}
local villageLayer: Frame
local villageBgRef: ImageLabel? = nil
local villageSkyLightsRef: Frame? = nil
local dungeonLayer: Frame
local villageInteractables = {}
local interactPrompt: Frame
local interactPromptLbl: TextLabel
local nearestInteractable: any = nil

local skillTreeOverlay: Frame
local statusOverlay: Frame
local gateDialogOverlay: Frame
local deathOverlay: Frame
local cheatOverlay: Frame
local refreshSkillTreeUI: () -> ()
local refreshStatusUI: () -> ()
local refreshCheatUI: () -> ()
local spBadgeLbl: TextLabel
local lvlHudLbl: TextLabel
local hpNumLbl: TextLabel
local zoneBadgeLbl: TextLabel
local parryBtnFrame: Frame
local ultBtnFrame: Frame
local deathSummaryLbl: TextLabel

-- Smooth Animation State Tracker
local anim = {
	tilt = 0,
	targetTilt = 0,
	swordAngle = 26,
	swordTargetAngle = 26,
	walkCycle = 0,
	isAttacking = false,
	attackStartTime = 0,
	attackEndTime = 0,
	isHurting = false,
	hurtStartTime = 0,
	hurtEndTime = 0,
	hitStopTimer = 0,
	dustTimer = 0,
	afterimageTimer = 0,
	wasGrounded = true,
	landDip = 0,
	comboIndex = 0,
	isAirAttack = false,
	shakeMag = 0,
	frameTimer = 0,
	frameIdx = 1,
	state = "idle",
	activeFrame = nil :: Frame?,
}

local screenGui: ScreenGui
local canvas: Frame
local world: Frame
local playerFrame: Frame
local idleRight: { Frame } = {}
local idleLeft: { Frame } = {}
local walkRight: { Frame } = {}
local walkLeft: { Frame } = {}
local atkRight: { Frame } = {}
local atkLeft: { Frame } = {}
local heavyRight: { Frame } = {}
local heavyLeft: { Frame } = {}
local dashAtkRight: { Frame } = {}
local dashAtkLeft: { Frame } = {}
local hurtRight: { Frame } = {}
local hurtLeft: { Frame } = {}
local playerSword: Frame
local playerWeaponImg: ImageLabel? = nil
local playerOffhandImg: ImageLabel? = nil
local playerShieldFrame: ImageLabel? = nil
local evoIdleRight: { ImageLabel } = {}
local evoIdleLeft: { ImageLabel } = {}
local evoAtkRight: { ImageLabel } = {}
local evoAtkLeft: { ImageLabel } = {}
local evoRunRight: { ImageLabel } = {}
local evoRunLeft: { ImageLabel } = {}
local evoJumpRight: { ImageLabel } = {}
local evoJumpLeft: { ImageLabel } = {}
local evoEvadeRight: { ImageLabel } = {}
local evoEvadeLeft: { ImageLabel } = {}
local evoParryRight: { ImageLabel } = {}
local evoParryLeft: { ImageLabel } = {}
local evoComboRight: { { ImageLabel } } = { {}, {}, {}, {} }
local evoComboLeft: { { ImageLabel } } = { {}, {}, {}, {} }
local EQUIPPED_WEAPON_IMAGE = "rbxassetid://95050351362247" -- Modular Two-Handed Bastard Sword
local EVOLUTION_ASSETS = require(script.Parent.EvolutionAssets)
local SkillTreeUI = require(script.Parent.SkillTreeUI)
local WEAPON_ATTACK_POSES = {
	[1] = { {34, 46, -42}, {80, 53, 88}, {76, 61, 114}, {56, 69, 128} },
	[2] = { {52, 69, 136}, {68, 46, 56}, {67, 36, 32}, {63, 56, 54} },
	[3] = { {49, 29, -28}, {78, 52, 92}, {72, 69, 118}, {63, 59, 68} },
	[4] = { {30, 40, -65}, {84, 48, 96}, {78, 58, 126}, {58, 66, 134} },
	[5] = { {56, 66, 142}, {74, 42, 48}, {70, 34, 24}, {64, 52, 62} },
	[6] = { {44, 24, -48}, {84, 50, 102}, {78, 70, 132}, {64, 60, 74} },
}
local staminaBars = {}
local heartFrames = {}
local coinText: TextLabel
local killText: TextLabel
local expFill: Frame
local expText: TextLabel

local platforms = {
	{ x = 0, y = 480, w = 1900, h = 180, typ = "bridge" },
	{ x = 140, y = 370, w = 160, h = 18, typ = "stone" },
	{ x = 400, y = 320, w = 180, h = 18, typ = "stone" },
	{ x = 680, y = 370, w = 170, h = 18, typ = "stone" },
	{ x = 960, y = 300, w = 220, h = 18, typ = "stone" },
	{ x = 1260, y = 350, w = 190, h = 18, typ = "stone" },
}

local mobs = {
	{ id = 1, kind = "kitsune", name = "SHADOW KITSUNE", lvl = 3, x = 520, y = 416, w = 44, h = 64, hp = 65000, maxHp = 65000, dir = 1, speed = 68, minX = 420, maxX = 780, isAlive = true, curSpeed = 68, hitStun = 0 },
	{ id = 2, kind = "samurai", name = "DEMON SAMURAI", lvl = 4, x = 920, y = 416, w = 46, h = 64, hp = 82000, maxHp = 82000, dir = -1, speed = 58, minX = 780, maxX = 1160, isAlive = true, curSpeed = -58, hitStun = 0 },
	{ id = 3, kind = "kitsune", name = "ELITE KITSUNE", lvl = 5, x = 1340, y = 416, w = 44, h = 64, hp = 95000, maxHp = 95000, dir = 1, speed = 75, minX = 1200, maxX = 1560, isAlive = true, curSpeed = 75, hitStun = 0 },
}

local camX = 0
local camY = 0

-- Helper: Create Rounded Frame
local function createFrame(parent, size, pos, bgCol, radius, borderCol, borderSz)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = bgCol
	f.BorderSizePixel = borderSz or 0
	if borderCol and (borderSz or 0) > 0 then
		f.BorderColor3 = borderCol
	end
	if radius and radius > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

-- ========================================================
-- 1. INITIALIZATION & CANVAS MOUNT
-- ========================================================
function Engine2D.Init()
	local existing = playerGui:FindFirstChild("DungeonSlasher2DCanvas")
	if existing then
		existing:Destroy()
	end
	local titleDismissed = false
	local function hookBackdrop(backdrop: Instance)
		if not backdrop or backdrop.Name ~= "MirajSlayerBackdrop" or not backdrop:IsA("ScreenGui") then return end
		if titleDismissed then
			backdrop:Destroy()
			return
		end
		backdrop.DisplayOrder = 50
		p.isPaused = true
		local function dismissTitle()
			if titleDismissed then return end
			titleDismissed = true
			p.isPaused = false
			for _, ch in ipairs(playerGui:GetChildren()) do
				if ch.Name == "MirajSlayerBackdrop" then
					ch:Destroy()
				end
			end
		end
		local clickBtn = backdrop:FindFirstChild("StartClickArea", true)
		if clickBtn and clickBtn:IsA("GuiButton") then
			clickBtn.Activated:Connect(dismissTitle)
			clickBtn.MouseButton1Click:Connect(dismissTitle)
		end
		local conn
		conn = UserInputService.InputBegan:Connect(function(inp, _gp)
			if titleDismissed then
				conn:Disconnect()
				return
			end
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch or inp.KeyCode == Enum.KeyCode.Return or inp.KeyCode == Enum.KeyCode.Space then
				conn:Disconnect()
				dismissTitle()
			end
		end)
	end
	local existingBackdrop = playerGui:FindFirstChild("MirajSlayerBackdrop")
	if existingBackdrop then
		hookBackdrop(existingBackdrop)
	end
	playerGui.ChildAdded:Connect(function(ch)
		if ch.Name == "MirajSlayerBackdrop" then
			hookBackdrop(ch)
		end
	end)

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DungeonSlasher2DCanvas"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	canvas = Instance.new("Frame")
	canvas.Name = "ViewportCanvas"
	canvas.Size = UDim2.new(1, 0, 1, 0)
	canvas.Position = UDim2.new(0, 0, 0, 0)
	canvas.BackgroundColor3 = Color3.fromRGB(14, 26, 22)
	canvas.BorderSizePixel = 0
	canvas.ClipsDescendants = true
	canvas.Parent = screenGui

	world = Instance.new("Frame")
	world.Name = "GameWorld"
	world.Size = UDim2.new(0, 2000, 0, 800)
	world.Position = UDim2.new(0, 0, 0, 0)
	world.BackgroundTransparency = 1
	world.Parent = canvas

	villageLayer = Instance.new("Frame")
	villageLayer.Name = "VillageLayer"
	villageLayer.Size = UDim2.new(1, 0, 1, 0)
	villageLayer.BackgroundTransparency = 1
	villageLayer.ZIndex = 1
	villageLayer.Parent = world

	dungeonLayer = Instance.new("Frame")
	dungeonLayer.Name = "DungeonLayer"
	dungeonLayer.Size = UDim2.new(1, 0, 1, 0)
	dungeonLayer.BackgroundTransparency = 1
	dungeonLayer.Visible = false
	dungeonLayer.ZIndex = 1
	dungeonLayer.Parent = world

	Engine2D.BuildVillageArchitecture()
	Engine2D.BuildDungeonArchitecture()
	Engine2D.BuildPlayerCharacter()
	Engine2D.SpawnMonsters()
	Engine2D.BuildPureHUD()
	Engine2D.BindControls()

	RunService.RenderStepped:Connect(function(dt)
		Engine2D.Update(dt)
	end)

	print("[Engine2D] Anime Pixel Dungeon Slasher Fast Hack&Slash Live!")
end

-- ========================================================
-- 2. FOREST RUINS ENVIRONMENT (100% 16-BIT PIXEL TILEMAP)
-- ========================================================
local ENV_PAL = {
	K = Color3.fromRGB(18, 22, 24),
	g = Color3.fromRGB(134, 239, 128),
	G = Color3.fromRGB(56, 168, 82),
	d = Color3.fromRGB(28, 102, 54),
	f = Color3.fromRGB(18, 60, 36),
	e = Color3.fromRGB(138, 92, 58),
	E = Color3.fromRGB(98, 62, 38),
	s = Color3.fromRGB(66, 40, 26),
	S = Color3.fromRGB(40, 24, 18),
	w = Color3.fromRGB(112, 74, 48),
	W = Color3.fromRGB(76, 48, 32),
	b = Color3.fromRGB(46, 28, 20),
	c = Color3.fromRGB(167, 243, 208),
	C = Color3.fromRGB(34, 197, 148),
	a = Color3.fromRGB(254, 240, 138),
	A = Color3.fromRGB(245, 158, 11),
	m = Color3.fromRGB(130, 142, 152),
	M = Color3.fromRGB(86, 96, 108),
	n = Color3.fromRGB(52, 58, 68),
}

local ENV_TILES = {
	GROUND_0 = "0,0,16,K;0,1,1,G;1,1,3,g;4,1,1,G;5,1,3,g;8,1,1,G;9,1,3,g;12,1,1,G;13,1,3,g;0,2,16,G;0,3,1,d;1,3,2,K;3,3,1,G;4,3,1,d;5,3,1,K;6,3,1,G;7,3,1,K;8,3,1,d;9,3,1,G;10,3,2,K;12,3,1,d;13,3,2,K;15,3,1,G;0,4,1,d;1,4,2,e;3,4,1,s;4,4,1,d;5,4,1,e;6,4,1,d;7,4,1,e;8,4,1,d;9,4,1,s;10,4,2,e;12,4,1,d;13,4,2,e;15,4,1,s;0,5,1,E;1,5,1,s;2,5,1,E;3,5,1,e;4,5,2,E;6,5,1,s;7,5,1,E;8,5,1,e;9,5,2,E;11,5,1,s;12,5,1,E;13,5,1,s;14,5,1,E;15,5,1,e;0,6,1,E;1,6,1,e;2,6,2,E;4,6,1,s;5,6,1,E;6,6,1,e;7,6,2,E;9,6,1,s;10,6,1,E;11,6,1,e;12,6,2,E;14,6,1,s;15,6,1,E;0,7,1,s;1,7,1,E;2,7,1,s;3,7,1,E;4,7,1,e;5,7,2,E;7,7,1,s;8,7,1,E;9,7,1,e;10,7,2,E;12,7,1,s;13,7,1,E;14,7,1,e;15,7,1,E;0,8,1,e;1,8,2,E;3,8,1,s;4,8,1,E;5,8,1,s;6,8,1,E;7,8,1,e;8,8,2,E;10,8,1,s;11,8,1,E;12,8,1,e;13,8,1,S;14,8,1,E;15,8,1,s;0,9,1,E;1,9,1,s;2,9,1,E;3,9,1,e;4,9,2,E;6,9,1,s;7,9,1,E;8,9,1,s;9,9,1,E;10,9,1,e;11,9,2,E;13,9,1,s;14,9,1,E;15,9,1,e;0,10,1,E;1,10,1,e;2,10,1,S;3,10,1,E;4,10,1,s;5,10,1,E;6,10,1,e;7,10,2,E;9,10,1,s;10,10,1,E;11,10,1,s;12,10,1,E;13,10,1,e;14,10,2,E;0,11,2,E;2,11,1,s;3,11,1,E;4,11,1,e;5,11,1,S;6,11,1,E;7,11,1,s;8,11,1,E;9,11,1,e;10,11,2,E;12,11,1,s;13,11,1,E;14,11,1,s;15,11,1,E;0,12,1,s;1,12,1,E;2,12,1,e;3,12,2,E;5,12,1,s;6,12,1,E;7,12,1,e;8,12,1,S;9,12,1,E;10,12,1,s;11,12,1,E;12,12,1,e;13,12,2,E;15,12,1,s;0,13,1,E;1,13,1,s;2,13,1,E;3,13,1,s;4,13,1,E;5,13,1,e;6,13,2,E;8,13,1,s;9,13,1,E;10,13,1,e;11,13,1,S;12,13,1,E;13,13,1,s;14,13,1,E;15,13,1,e;0,14,1,E;1,14,1,e;2,14,2,E;4,14,1,s;5,14,1,E;6,14,1,s;7,14,1,E;8,14,1,e;9,14,2,E;11,14,1,s;12,14,1,E;13,14,1,e;14,14,1,S;15,14,1,E;0,15,1,S;1,15,1,E;2,15,1,s;3,15,1,E;4,15,1,e;5,15,2,E;7,15,1,s;8,15,1,E;9,15,1,s;10,15,1,E;11,15,1,e;12,15,2,E;14,15,1,s;15,15,1,E",
	GROUND_1 = "0,0,16,K;0,1,1,g;1,1,1,G;2,1,3,g;5,1,1,G;6,1,3,g;9,1,1,G;10,1,3,g;13,1,1,G;14,1,2,g;0,2,16,G;0,3,1,K;1,3,1,d;2,3,1,G;3,3,2,K;5,3,1,d;6,3,2,K;8,3,1,G;9,3,1,d;10,3,1,K;11,3,1,G;12,3,1,K;13,3,1,d;14,3,1,G;15,3,1,K;0,4,1,e;1,4,1,s;2,4,1,d;3,4,2,e;5,4,1,s;6,4,2,e;8,4,1,d;9,4,1,s;10,4,1,e;11,4,1,s;12,4,1,e;13,4,1,s;14,4,1,d;15,4,1,e;0,5,2,E;2,5,1,s;3,5,1,E;4,5,1,e;5,5,2,E;7,5,1,s;8,5,1,E;9,5,1,s;10,5,1,E;11,5,1,e;12,5,2,E;14,5,1,s;15,5,1,E;0,6,1,s;1,6,1,E;2,6,1,e;3,6,2,E;5,6,1,s;6,6,1,E;7,6,1,e;8,6,2,E;10,6,1,s;11,6,1,E;12,6,1,s;13,6,1,E;14,6,1,e;15,6,1,E;0,7,1,e;1,7,2,E;3,7,1,s;4,7,1,E;5,7,1,e;6,7,2,E;8,7,1,s;9,7,1,E;10,7,1,e;11,7,2,E;13,7,1,s;14,7,1,E;15,7,1,s;0,8,1,E;1,8,1,s;2,8,1,E;3,8,1,e;4,8,1,E;5,8,2,K;7,8,1,E;8,8,1,e;9,8,1,S;10,8,1,E;11,8,1,s;12,8,1,E;13,8,1,e;14,8,2,E;0,9,2,E;2,9,1,s;3,9,1,E;4,9,1,K;5,9,1,c;6,9,1,C;7,9,1,K;8,9,1,E;9,9,1,s;10,9,1,E;11,9,1,e;12,9,1,S;13,9,1,E;14,9,1,s;15,9,1,E;0,10,1,s;1,10,1,E;2,10,1,e;3,10,1,E;4,10,1,K;5,10,1,C;6,10,1,c;7,10,1,C;8,10,1,K;9,10,1,e;10,10,2,E;12,10,1,s;13,10,1,E;14,10,1,e;15,10,1,S;0,11,1,e;1,11,1,S;2,11,1,E;3,11,1,s;4,11,1,E;5,11,1,K;6,11,1,C;7,11,1,K;8,11,1,s;9,11,1,E;10,11,1,s;11,11,1,E;12,11,1,e;13,11,2,E;15,11,1,s;0,12,1,E;1,12,1,s;2,12,1,E;3,12,1,e;4,12,1,S;5,12,1,E;6,12,1,s;7,12,1,E;8,12,1,e;9,12,2,E;11,12,1,s;12,12,1,E;13,12,1,s;14,12,1,E;15,12,1,e;0,13,1,E;1,13,1,e;2,13,2,E;4,13,1,s;5,13,1,E;6,13,1,e;7,13,1,S;8,13,1,E;9,13,1,s;10,13,1,E;11,13,1,e;12,13,2,E;14,13,1,s;15,13,1,E;0,14,1,s;1,14,1,E;2,14,1,s;3,14,1,E;4,14,1,e;5,14,2,E;7,14,1,s;8,14,1,E;9,14,1,e;10,14,1,S;11,14,1,E;12,14,1,s;13,14,1,E;14,14,1,e;15,14,1,E;0,15,1,e;1,15,2,E;3,15,1,s;4,15,1,E;5,15,1,s;6,15,1,E;7,15,1,e;8,15,2,E;10,15,1,s;11,15,1,E;12,15,1,e;13,15,1,S;14,15,1,E;15,15,1,s",
	GROUND_2 = "0,0,16,K;0,1,2,g;2,1,1,G;3,1,3,g;6,1,1,G;7,1,3,g;10,1,1,G;11,1,3,g;14,1,1,G;15,1,1,g;0,2,16,G;0,3,1,K;1,3,1,G;2,3,1,d;3,3,1,K;4,3,1,G;5,3,1,K;6,3,1,d;7,3,1,G;8,3,2,K;10,3,1,d;11,3,2,K;13,3,1,G;14,3,1,d;15,3,1,K;0,4,1,e;1,4,1,s;2,4,1,d;3,4,1,e;4,4,1,d;5,4,1,e;6,4,1,d;7,4,1,s;8,4,2,e;10,4,1,d;11,4,2,e;13,4,1,s;14,4,1,d;15,4,1,e;0,5,1,e;1,5,2,E;3,5,1,s;4,5,1,E;5,5,1,s;6,5,1,E;7,5,1,e;8,5,2,E;10,5,1,s;11,5,1,E;12,5,1,e;13,5,2,E;15,5,1,s;0,6,1,E;1,6,1,s;2,6,1,E;3,6,1,e;4,6,2,E;6,6,1,s;7,6,1,E;8,6,1,s;9,6,1,E;10,6,1,e;11,6,2,E;13,6,1,s;14,6,1,E;15,6,1,e;0,7,1,E;1,7,1,e;2,7,2,E;4,7,1,s;5,7,1,E;6,7,1,e;7,7,2,E;9,7,2,K;11,7,1,s;12,7,1,E;13,7,1,e;14,7,2,E;0,8,2,E;2,8,1,s;3,8,1,E;4,8,1,e;5,8,1,S;6,8,1,E;7,8,1,s;8,8,1,K;9,8,1,a;10,8,1,A;11,8,1,K;12,8,1,s;13,8,1,E;14,8,1,s;15,8,1,E;0,9,1,s;1,9,1,E;2,9,1,e;3,9,2,E;5,9,1,s;6,9,1,E;7,9,1,e;8,9,1,K;9,9,1,A;10,9,1,a;11,9,1,K;12,9,1,e;13,9,2,E;15,9,1,s;0,10,1,E;1,10,1,s;2,10,1,E;3,10,1,s;4,10,1,E;5,10,1,e;6,10,2,E;8,10,1,s;9,10,2,K;11,10,1,S;12,10,1,E;13,10,1,s;14,10,1,E;15,10,1,e;0,11,1,E;1,11,1,e;2,11,2,E;4,11,1,s;5,11,1,E;6,11,1,s;7,11,1,E;8,11,1,e;9,11,2,E;11,11,1,s;12,11,1,E;13,11,1,e;14,11,1,S;15,11,1,E;0,12,1,S;1,12,1,E;2,12,1,s;3,12,1,E;4,12,1,e;5,12,2,E;7,12,1,s;8,12,1,E;9,12,1,s;10,12,1,E;11,12,1,e;12,12,2,E;14,12,1,s;15,12,1,E;0,13,1,s;1,13,1,E;2,13,1,e;3,13,1,S;4,13,1,E;5,13,1,s;6,13,1,E;7,13,1,e;8,13,2,E;10,13,1,s;11,13,1,E;12,13,1,s;13,13,1,E;14,13,1,e;15,13,1,E;0,14,1,e;1,14,2,E;3,14,1,s;4,14,1,E;5,14,1,e;6,14,1,S;7,14,1,E;8,14,1,s;9,14,1,E;10,14,1,e;11,14,2,E;13,14,1,s;14,14,1,E;15,14,1,s;0,15,1,E;1,15,1,s;2,15,1,E;3,15,1,e;4,15,2,E;6,15,1,s;7,15,1,E;8,15,1,e;9,15,1,S;10,15,1,E;11,15,1,s;12,15,1,E;13,15,1,e;14,15,2,E",
	DEEP_0 = "0,0,1,S;1,0,3,s;4,0,1,E;5,0,2,S;7,0,5,s;12,0,2,S;14,0,2,s;0,1,1,E;1,1,2,S;3,1,5,s;8,1,2,S;10,1,3,s;13,1,1,E;14,1,2,S;0,2,4,s;4,2,2,S;6,2,3,s;9,2,1,E;10,2,2,S;12,2,4,s;0,3,2,S;2,3,1,s;3,3,1,K;4,3,1,s;5,3,1,E;6,3,2,S;8,3,5,s;13,3,2,S;15,3,1,s;0,4,1,s;1,4,1,E;2,4,2,S;4,4,5,s;9,4,2,S;11,4,1,s;12,4,1,K;13,4,1,s;14,4,1,E;15,4,1,S;0,5,5,s;5,5,2,S;7,5,1,s;8,5,1,K;9,5,1,s;10,5,1,E;11,5,2,S;13,5,3,s;0,6,1,s;1,6,2,S;3,6,1,s;4,6,1,K;5,6,1,s;6,6,1,E;7,6,2,S;9,6,5,s;14,6,2,S;0,7,1,K;1,7,1,s;2,7,1,E;3,7,2,S;5,7,5,s;10,7,2,S;12,7,1,s;13,7,1,K;14,7,1,s;15,7,1,E;0,8,1,S;1,8,5,s;6,8,2,S;8,8,1,s;9,8,1,K;10,8,1,s;11,8,1,E;12,8,2,S;14,8,2,s;0,9,2,s;2,9,2,S;4,9,1,s;5,9,1,K;6,9,1,s;7,9,1,E;8,9,2,S;10,9,5,s;15,9,1,S;0,10,1,s;1,10,1,K;2,10,1,s;3,10,1,E;4,10,2,S;6,10,5,s;11,10,2,S;13,10,1,s;14,10,1,K;15,10,1,s;0,11,2,S;2,11,5,s;7,11,2,S;9,11,1,s;10,11,1,K;11,11,1,s;12,11,1,E;13,11,2,S;15,11,1,s",
	DEEP_1 = "0,0,1,s;1,0,1,E;2,0,2,S;4,0,5,s;9,0,2,S;11,0,3,s;14,0,1,E;15,0,1,S;0,1,5,s;5,1,2,S;7,1,3,s;10,1,1,E;11,1,2,S;13,1,3,s;0,2,1,s;1,2,2,S;3,2,3,s;6,2,1,E;7,2,2,S;9,2,5,s;14,2,2,S;0,3,1,K;1,3,1,s;2,3,1,E;3,3,2,S;5,3,5,s;10,3,2,S;12,3,1,s;13,3,1,K;14,3,1,s;15,3,1,E;0,4,1,S;1,4,3,s;4,4,1,K;5,4,1,C;6,4,1,K;7,4,1,S;8,4,1,s;9,4,1,K;10,4,1,s;11,4,1,E;12,4,2,S;14,4,2,s;0,5,2,s;2,5,2,S;4,5,1,C;5,5,1,c;6,5,1,C;7,5,1,E;8,5,2,S;10,5,5,s;15,5,1,S;0,6,1,s;1,6,1,K;2,6,1,s;3,6,1,E;4,6,1,S;5,6,1,K;6,6,5,s;11,6,2,S;13,6,1,s;14,6,1,K;15,6,1,s;0,7,2,S;2,7,5,s;7,7,2,S;9,7,1,s;10,7,1,K;11,7,1,s;12,7,1,E;13,7,2,S;15,7,1,s;0,8,3,s;3,8,2,S;5,8,1,s;6,8,1,K;7,8,1,s;8,8,1,E;9,8,2,S;11,8,5,s;0,9,1,S;1,9,1,s;2,9,1,K;3,9,1,s;4,9,1,E;5,9,2,S;7,9,5,s;12,9,2,S;14,9,1,s;15,9,1,K;0,10,1,E;1,10,2,S;3,10,5,s;8,10,2,S;10,10,1,s;11,10,1,K;12,10,1,s;13,10,1,E;14,10,2,S;0,11,4,s;4,11,2,S;6,11,1,s;7,11,1,K;8,11,1,s;9,11,1,E;10,11,2,S;12,11,4,s",
	PLAT = "0,0,16,g;0,1,16,G;0,2,1,d;1,2,4,m;5,2,1,d;6,2,4,m;10,2,1,d;11,2,4,m;15,2,1,d;0,3,1,K;1,3,3,M;4,3,1,K;5,3,3,M;8,3,1,K;9,3,3,M;12,3,1,K;13,3,3,M;0,4,1,n;1,4,3,M;4,4,1,n;5,4,3,M;8,4,1,n;9,4,3,M;12,4,1,n;13,4,3,M;0,5,16,n",
	BUSH = "5,0,6,K;3,1,2,K;5,1,6,g;11,1,2,K;2,2,1,K;3,2,2,g;5,2,6,G;11,2,2,g;13,2,1,K;1,3,1,K;2,3,1,g;3,3,3,G;6,3,4,d;10,3,3,G;13,3,1,g;14,3,1,K;0,4,1,K;1,4,1,g;2,4,2,G;4,4,8,d;12,4,2,G;14,4,1,g;15,4,1,K;0,5,1,K;1,5,1,G;2,5,3,d;5,5,6,f;11,5,3,d;14,5,1,G;15,5,1,K;0,6,1,K;1,6,2,d;3,6,10,f;13,6,2,d;15,6,1,K;0,7,1,K;1,7,14,f;15,7,1,K;1,8,14,K",
	CANOPY = "6,0,8,K;4,1,2,K;6,1,8,g;14,1,2,K;2,2,2,K;4,2,2,g;6,2,8,G;14,2,2,g;16,2,2,K;1,3,1,K;2,3,2,g;4,3,12,G;16,3,2,g;18,3,1,K;1,4,1,K;2,4,1,g;3,4,3,G;6,4,8,d;14,4,3,G;17,4,1,g;18,4,1,K;0,5,1,K;1,5,1,g;2,5,2,G;4,5,12,d;16,5,2,G;18,5,1,g;19,5,1,K;0,6,1,K;1,6,2,G;3,6,3,d;6,6,8,f;14,6,3,d;17,6,2,G;19,6,1,K;0,7,1,K;1,7,1,G;2,7,3,d;5,7,10,f;15,7,3,d;18,7,1,G;19,7,1,K;0,8,1,K;1,8,2,d;3,8,14,f;17,8,2,d;19,8,1,K;1,9,1,K;2,9,2,d;4,9,12,f;16,9,2,d;18,9,1,K;2,10,2,K;4,10,2,d;6,10,8,f;14,10,2,d;16,10,2,K;4,11,12,K",
	SHRINE = "5,0,10,K;4,1,1,M;5,1,10,g;15,1,1,M;2,2,1,K;3,2,1,m;4,2,2,M;6,2,8,G;14,2,2,M;16,2,1,n;17,2,1,K;2,3,1,K;3,3,1,m;4,3,12,M;16,3,1,n;17,3,1,K;2,4,1,K;3,4,1,m;4,4,1,M;5,4,1,K;6,4,2,C;8,4,1,c;9,4,2,C;11,4,1,c;12,4,2,C;14,4,1,K;15,4,1,M;16,4,1,n;17,4,1,K;2,5,1,K;3,5,1,m;4,5,1,M;5,5,1,K;6,5,1,C;7,5,1,c;8,5,2,C;10,5,1,c;11,5,2,C;13,5,1,c;14,5,1,K;15,5,1,M;16,5,1,n;17,5,1,K;2,6,1,K;3,6,1,m;4,6,1,M;5,6,1,K;6,6,3,C;9,6,1,c;10,6,2,C;12,6,1,c;13,6,1,C;14,6,1,K;15,6,1,M;16,6,1,n;17,6,1,K;2,7,1,K;3,7,1,m;4,7,1,M;5,7,1,K;6,7,2,C;8,7,1,c;9,7,2,C;11,7,1,c;12,7,2,C;14,7,1,K;15,7,1,M;16,7,1,n;17,7,1,K;2,8,1,K;3,8,1,m;4,8,1,M;5,8,1,K;6,8,1,C;7,8,1,c;8,8,2,C;10,8,1,c;11,8,3,C;14,8,1,K;15,8,1,M;16,8,1,n;17,8,1,K;2,9,1,K;3,9,1,m;4,9,1,M;5,9,1,K;6,9,3,C;9,9,1,c;10,9,2,C;12,9,1,c;13,9,1,C;14,9,1,K;15,9,1,M;16,9,1,n;17,9,1,K;2,10,1,K;3,10,1,m;4,10,1,M;5,10,1,K;6,10,2,C;8,10,1,c;9,10,2,C;11,10,1,c;12,10,2,C;14,10,1,K;15,10,1,M;16,10,1,n;17,10,1,K;2,11,1,K;3,11,1,m;4,11,1,M;5,11,1,K;6,11,1,C;7,11,1,c;8,11,2,C;10,11,1,c;11,11,3,C;14,11,1,K;15,11,1,M;16,11,1,n;17,11,1,K;2,12,1,K;3,12,1,m;4,12,1,M;5,12,1,K;6,12,3,C;9,12,1,c;10,12,2,C;12,12,1,c;13,12,1,C;14,12,1,K;15,12,1,M;16,12,1,n;17,12,1,K;2,13,1,K;3,13,1,m;4,13,1,M;5,13,1,K;6,13,2,C;8,13,1,c;9,13,2,C;11,13,1,c;12,13,2,C;14,13,1,K;15,13,1,M;16,13,1,n;17,13,1,K;2,14,1,K;3,14,1,m;4,14,1,M;5,14,1,K;6,14,1,C;7,14,1,c;8,14,2,C;10,14,1,c;11,14,3,C;14,14,1,K;15,14,1,M;16,14,1,n;17,14,1,K;2,15,1,K;3,15,1,m;4,15,1,M;5,15,1,K;6,15,3,C;9,15,1,c;10,15,2,C;12,15,1,c;13,15,1,C;14,15,1,K;15,15,1,M;16,15,1,n;17,15,1,K;2,16,1,K;3,16,1,m;4,16,1,M;5,16,1,K;6,16,2,C;8,16,1,c;9,16,2,C;11,16,1,c;12,16,2,C;14,16,1,K;15,16,1,M;16,16,1,n;17,16,1,K;2,17,1,K;3,17,1,m;4,17,1,M;5,17,1,K;6,17,1,C;7,17,1,c;8,17,2,C;10,17,1,c;11,17,3,C;14,17,1,K;15,17,1,M;16,17,1,n;17,17,1,K;2,18,1,K;3,18,1,m;4,18,1,M;5,18,1,K;6,18,3,C;9,18,1,c;10,18,2,C;12,18,1,c;13,18,1,C;14,18,1,K;15,18,1,M;16,18,1,n;17,18,1,K;2,19,1,K;3,19,1,m;4,19,1,M;5,19,1,K;6,19,2,C;8,19,1,c;9,19,2,C;11,19,1,c;12,19,2,C;14,19,1,K;15,19,1,M;16,19,1,n;17,19,1,K;2,20,1,K;3,20,1,m;4,20,1,M;5,20,1,K;6,20,1,C;7,20,1,c;8,20,2,C;10,20,1,c;11,20,3,C;14,20,1,K;15,20,1,M;16,20,1,n;17,20,1,K;2,21,1,K;3,21,1,m;4,21,1,M;5,21,1,K;6,21,3,C;9,21,1,c;10,21,2,C;12,21,1,c;13,21,1,C;14,21,1,K;15,21,1,M;16,21,1,n;17,21,1,K;2,22,1,K;3,22,1,m;4,22,1,M;5,22,1,K;6,22,2,C;8,22,1,c;9,22,2,C;11,22,1,c;12,22,2,C;14,22,1,K;15,22,1,M;16,22,1,n;17,22,1,K;2,23,1,K;3,23,1,m;4,23,1,M;5,23,1,K;6,23,1,C;7,23,1,c;8,23,2,C;10,23,1,c;11,23,3,C;14,23,1,K;15,23,1,M;16,23,1,n;17,23,1,K;2,24,1,K;3,24,1,m;4,24,1,M;5,24,1,K;6,24,3,C;9,24,1,c;10,24,2,C;12,24,1,c;13,24,1,C;14,24,1,K;15,24,1,M;16,24,1,n;17,24,1,K;2,25,1,K;3,25,1,m;4,25,1,M;5,25,1,K;14,25,1,K;15,25,1,M;16,25,1,n;17,25,1,K",
}

local function stampPixelTile(parent: Instance, data: string, x: number, y: number, px: number, z: number, tintDark: boolean?)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(0, 1, 0, 1)
	holder.Position = UDim2.new(0, x, 0, y)
	holder.BackgroundTransparency = 1
	holder.ZIndex = z
	holder.Parent = parent

	for rect in string.gmatch(data, "([^;]+)") do
		local rx, ry, rw, ch = string.match(rect, "(%d+),(%d+),(%d+),([%a]+)")
		if rx and ch then
			local col = ENV_PAL[ch] or Color3.new(1, 1, 1)
			if tintDark then
				col = Color3.new(col.R * 0.45, col.G * 0.45, col.B * 0.45)
			end
			local b = Instance.new("Frame")
			b.Size = UDim2.new(0, (tonumber(rw) or 1) * px, 0, px)
			b.Position = UDim2.new(0, (tonumber(rx) or 0) * px, 0, (tonumber(ry) or 0) * px)
			b.BackgroundColor3 = col
			b.BorderSizePixel = 0
			b.ZIndex = z
			b.Parent = holder
		end
	end
	return holder
end

function Engine2D.BuildVillageArchitecture()
	local PX = 4

	-- 1. 16-Bit Dark-Fantasy Panoramic Background (Parallax Scroll + Distant Storm Lightning)
	local villageBg = Instance.new("ImageLabel")
	villageBg.Name = "VillagePanoramaBG"
	villageBg.Size = UDim2.new(0, 2200, 0, 480)
	villageBg.Position = UDim2.new(0, -100, 0, 0)
	villageBg.BackgroundColor3 = Color3.fromRGB(8, 10, 22)
	villageBg.BorderSizePixel = 0
	villageBg.Image = "rbxassetid://84086071079174"
	villageBg.ResampleMode = Enum.ResamplerMode.Default
	villageBg.ScaleType = Enum.ScaleType.Stretch
	villageBg.ZIndex = 1
	villageBg.Parent = villageLayer
	villageBgRef = villageBg

	-- Live Shining Moon Bloom, Bright Starlight & Distant Castle Lights ABOVE Darkness Veil (ZIndex = 14)
	local skyLights = Instance.new("Frame")
	skyLights.Name = "VillageSkyLights"
	skyLights.Size = UDim2.new(0, 2200, 0, 480)
	skyLights.Position = UDim2.new(0, -100, 0, 0)
	skyLights.BackgroundTransparency = 1
	skyLights.ZIndex = 14
	skyLights.Parent = villageLayer
	villageSkyLightsRef = skyLights

	local moonBloom = Instance.new("ImageLabel")
	moonBloom.Name = "MoonBloomVFX"
	moonBloom.Size = UDim2.new(0, 340, 0, 340)
	moonBloom.Position = UDim2.new(0, 1386 - 170, 0, 96 - 170)
	moonBloom.BackgroundTransparency = 1
	moonBloom.Image = "rbxassetid://106856253220542"
	moonBloom.ImageColor3 = Color3.fromRGB(186, 224, 255)
	moonBloom.ImageTransparency = 0.28
	moonBloom.ZIndex = 14
	moonBloom.Parent = skyLights

	local moonCore = Instance.new("ImageLabel")
	moonCore.Name = "MoonCoreGlow"
	moonCore.Size = UDim2.new(0, 110, 0, 110)
	moonCore.Position = UDim2.new(0, 1386 - 55, 0, 96 - 55)
	local starTwinkles = {}
	local warmFlickers = {}
	local torchFlames = {}
	local fireflies = {}

	moonCore.BackgroundTransparency = 1
	moonCore.Image = "rbxassetid://106856253220542"
	moonCore.ImageColor3 = Color3.fromRGB(255, 252, 225)
	moonCore.ImageTransparency = 0.42
	moonCore.ZIndex = 14
	moonCore.Parent = skyLights

	-- Distant Gothic Castle Warm Window Glows (above darkness)
	for _, cw in ipairs({ {1531, 272}, {1615, 260}, {1615, 286}, {1672, 288} }) do
		local cGlow = Instance.new("ImageLabel")
		cGlow.Size = UDim2.new(0, 26, 0, 26)
		cGlow.Position = UDim2.new(0, cw[1] - 13, 0, cw[2] - 13)
		cGlow.BackgroundTransparency = 1
		cGlow.Image = "rbxassetid://135995276888623"
		cGlow.ImageColor3 = Color3.fromRGB(251, 191, 36)
		cGlow.ImageTransparency = 0.22
		cGlow.ZIndex = 14
		cGlow.Parent = skyLights
	end

	local starCoords = {
		{145, 72}, {315, 118}, {510, 56}, {680, 134}, {890, 62}, {1040, 108},
		{1210, 48}, {1540, 82}, {1720, 52}, {1880, 112}, {2040, 66}, {410, 148},
		{230, 44}, {790, 88}, {1120, 142}, {1630, 38},
	}
	for idx, sc in ipairs(starCoords) do
		local stGlow = Instance.new("ImageLabel")
		stGlow.Size = UDim2.new(0, 32, 0, 32)
		stGlow.Position = UDim2.new(0, sc[1] - 16, 0, sc[2] - 16)
		stGlow.BackgroundTransparency = 1
		stGlow.Image = "rbxassetid://135995276888623"
		stGlow.ImageColor3 = (idx % 2 == 0) and Color3.fromRGB(255, 250, 210) or Color3.fromRGB(210, 238, 255)
		stGlow.ImageTransparency = 0.12
		stGlow.ZIndex = 14
		stGlow.Parent = skyLights

		local stDot = Instance.new("Frame")
		stDot.Size = UDim2.new(0, 3, 0, 3)
		stDot.Position = UDim2.new(0.5, -1, 0.5, -1)
		stDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		stDot.BorderSizePixel = 0
		stDot.ZIndex = 14
		stDot.Parent = stGlow

		table.insert(starTwinkles, { glow = stGlow, phase = idx * 0.7, speed = 1.6 + (idx % 3) * 0.45 })
	end

	-- Background Storm Lightning Flash & 16-Bit Pixel Lightning Bolts
	local skyFlash = Instance.new("Frame")
	skyFlash.Name = "StormSkyFlash"
	skyFlash.Size = UDim2.new(0, 2200, 0, 480)
	skyFlash.Position = UDim2.new(0, -100, 0, 0)
	skyFlash.BackgroundColor3 = Color3.fromRGB(186, 220, 255)
	skyFlash.BackgroundTransparency = 1
	skyFlash.BorderSizePixel = 0
	skyFlash.ZIndex = 2
	skyFlash.Parent = villageLayer

	task.spawn(function()
		while villageLayer and villageLayer.Parent do
			task.wait(math.random(45, 85) / 10)
			if p.zone ~= "village" then continue end
			local bx = math.random(220, 1520)
			local curX = bx
			local curY = 8
			local bolts = {}
			for seg = 1, 8 do
				local segH = math.random(22, 34)
				local dx = math.random(-14, 14)
				local bSeg = Instance.new("Frame")
				bSeg.Size = UDim2.new(0, (seg <= 4) and 4 or 2, 0, segH)
				bSeg.Position = UDim2.new(0, curX, 0, curY)
				bSeg.BackgroundColor3 = (seg % 2 == 0) and Color3.fromRGB(224, 242, 254) or Color3.fromRGB(255, 255, 255)
				bSeg.BorderSizePixel = 0
				bSeg.ZIndex = 2
				bSeg.Parent = villageLayer
				table.insert(bolts, bSeg)
				curX += dx
				curY += segH - 4
			end
			skyFlash.BackgroundTransparency = 0.52
			task.wait(0.06)
			skyFlash.BackgroundTransparency = 0.88
			for _, b in ipairs(bolts) do b.BackgroundTransparency = 0.7 end
			task.wait(0.05)
			skyFlash.BackgroundTransparency = 0.62
			for _, b in ipairs(bolts) do b.BackgroundTransparency = 0.1 end
			task.wait(0.07)
			skyFlash.BackgroundTransparency = 1
			for _, b in ipairs(bolts) do b:Destroy() end
		end
	end)

	-- Distant Pixel Pine Trees along the Village Horizon
	local function makePixelPine(pxPos: number, scale: number, zIdx: number, tintCol: Color3)
		local trunk = Instance.new("Frame")
		trunk.Size = UDim2.new(0, 10 * scale, 0, 26 * scale)
		trunk.Position = UDim2.new(0, pxPos - 5 * scale, 0, 480 - 26 * scale)
		trunk.BackgroundColor3 = Color3.fromRGB(46, 30, 26)
		trunk.BorderSizePixel = 1
		trunk.BorderColor3 = Color3.fromRGB(16, 18, 28)
		trunk.ZIndex = zIdx
		trunk.Parent = villageLayer

		local tiers = { {w=44, h=14, y=24}, {w=34, h=14, y=36}, {w=22, h=12, y=46}, {w=10, h=8, y=54} }
		for _, t in ipairs(tiers) do
			local leaf = Instance.new("Frame")
			leaf.Size = UDim2.new(0, t.w * scale, 0, t.h * scale)
			leaf.Position = UDim2.new(0, pxPos - math.floor(t.w * scale * 0.5), 0, 480 - t.y * scale)
			leaf.BackgroundColor3 = tintCol
			leaf.BorderSizePixel = 1
			leaf.BorderColor3 = Color3.fromRGB(14, 20, 30)
			leaf.ZIndex = zIdx
			leaf.Parent = villageLayer
		end
	end
	for _, tx in ipairs({ 275, 625, 925, 1065, 1495 }) do
		makePixelPine(tx, 1.45, 3, Color3.fromRGB(22, 46, 48))
	end

	-- Atmospheric Twilight Horizon Mist, Ambient Darkness Veil & Smooth Volumetric Radial Lights
	local RADIAL_GLOW_ID = "rbxassetid://135995276888623"

	local moonGlow = Instance.new("ImageLabel")
	moonGlow.Size = UDim2.new(0, 220, 0, 220)
	moonGlow.Position = UDim2.new(0, 1052, 0, -40)
	moonGlow.BackgroundTransparency = 1
	moonGlow.Image = RADIAL_GLOW_ID
	moonGlow.ImageColor3 = Color3.fromRGB(147, 197, 253)
	moonGlow.ImageTransparency = 0.72
	moonGlow.ZIndex = 2
	moonGlow.Parent = villageLayer

	local horizonMist = Instance.new("Frame")
	horizonMist.Name = "HorizonMist"
	horizonMist.Size = UDim2.new(0, 2000, 0, 76)
	horizonMist.Position = UDim2.new(0, 0, 0, 404)
	horizonMist.BackgroundColor3 = Color3.fromRGB(24, 38, 66)
	horizonMist.BackgroundTransparency = 0.65
	horizonMist.BorderSizePixel = 0
	horizonMist.ZIndex = 3
	horizonMist.Parent = villageLayer
	local mistGrad = Instance.new("UIGradient")
	mistGrad.Rotation = 90
	mistGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	mistGrad.Parent = horizonMist

	-- HD-2D Ambient Darkness Veil: deep dark-fantasy night so light pools pop dramatically
	local villageDarkness = Instance.new("Frame")
	villageDarkness.Name = "AmbientDarknessVeil"
	villageDarkness.Size = UDim2.new(0, 2000, 0, 800)
	villageDarkness.Position = UDim2.new(0, 0, 0, 0)
	villageDarkness.BackgroundColor3 = Color3.fromRGB(3, 4, 12)
	villageDarkness.BackgroundTransparency = 0.22
	villageDarkness.BorderSizePixel = 0
	villageDarkness.ZIndex = 13
	villageDarkness.Parent = villageLayer

	-- Cinematic Edge Vignette on Canvas (modern dark-fantasy framing)
	local vigDefs = {
		{ pos = UDim2.new(0, 0, 0, 0), sz = UDim2.new(1, 0, 0, 90), rot = 90 },
		{ pos = UDim2.new(0, 0, 1, -110), sz = UDim2.new(1, 0, 0, 110), rot = 270 },
		{ pos = UDim2.new(0, 0, 0, 0), sz = UDim2.new(0, 130, 1, 0), rot = 0 },
		{ pos = UDim2.new(1, -130, 0, 0), sz = UDim2.new(0, 130, 1, 0), rot = 180 },
	}
	for _, vd in ipairs(vigDefs) do
		local vf = Instance.new("Frame")
		vf.Size = vd.sz
		vf.Position = vd.pos
		vf.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
		vf.BackgroundTransparency = 0.35
		vf.BorderSizePixel = 0
		vf.ZIndex = 34
		vf.Parent = canvas
		local vg = Instance.new("UIGradient")
		vg.Rotation = vd.rot
		vg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		vg.Parent = vf
	end

	-- 2D Post-Process Shader Color Grading + Moonlight God-Rays + Cool Ground Mist
	local shaderGrade = Instance.new("Frame")
	shaderGrade.Name = "ShaderColorGrade"
	shaderGrade.Size = UDim2.new(1, 0, 1, 0)
	shaderGrade.BackgroundColor3 = Color3.fromRGB(18, 24, 48)
	shaderGrade.BackgroundTransparency = 0.90
	shaderGrade.BorderSizePixel = 0
	shaderGrade.ZIndex = 33
	shaderGrade.Parent = canvas
	local sgGrad = Instance.new("UIGradient")
	sgGrad.Rotation = 90
	sgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 22, 52)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(20, 24, 44)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 22, 32)),
	})
	sgGrad.Parent = shaderGrade

	local groundMist = Instance.new("Frame")
	groundMist.Name = "CoolGroundMist"
	groundMist.Size = UDim2.new(0, 2000, 0, 38)
	groundMist.Position = UDim2.new(0, 0, 0, 444)
	groundMist.BackgroundColor3 = Color3.fromRGB(30, 48, 82)
	groundMist.BackgroundTransparency = 0.78
	groundMist.BorderSizePixel = 0
	groundMist.ZIndex = 14
	groundMist.Parent = villageLayer
	local gmGrad = Instance.new("UIGradient")
	gmGrad.Rotation = 90
	gmGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.35),
	})
	gmGrad.Parent = groundMist

	-- Helper: Smooth Elliptical Downward Volumetric Light (no round orb!)
	local function addWarmLight(parent: Instance, lx: number, ly: number, baseSize: number, col: Color3, zIdx: number, flicker: boolean)
		local ow = baseSize
		local oh = math.floor(baseSize * 1.22)
		local outer = Instance.new("ImageLabel")
		outer.Size = UDim2.new(0, ow, 0, oh)
		outer.Position = UDim2.new(0, lx - math.floor(ow * 0.5), 0, ly - math.floor(oh * 0.36))
		outer.BackgroundTransparency = 1
		outer.Image = RADIAL_GLOW_ID
		outer.ImageColor3 = col
		outer.ImageTransparency = 0.28
		outer.ZIndex = zIdx
		outer.Parent = parent

		local cw = math.floor(baseSize * 0.40)
		local ch = math.floor(cw * 1.12)
		local core = Instance.new("ImageLabel")
		core.Size = UDim2.new(0, cw, 0, ch)
		core.Position = UDim2.new(0, lx - math.floor(cw * 0.5), 0, ly - math.floor(ch * 0.42))
		core.BackgroundTransparency = 1
		core.Image = RADIAL_GLOW_ID
		core.ImageColor3 = Color3.fromRGB(255, 244, 210)
		core.ImageTransparency = 0.40
		core.ZIndex = zIdx
		core.Parent = parent

		if flicker then
			table.insert(warmFlickers, { outer = outer, core = core, phase = math.random() * 6.28, x = lx })
		end
	end

	-- 2. Four 16-Bit Dark-Fantasy Pixel Art Village Buildings
	local function placePixelBuilding(assetId: string, x: number, w: number, h: number, signText: string?, glowX: number?, glowY: number?)
		local img = Instance.new("ImageLabel")
		img.Name = signText or "VillageBuilding"
		img.Size = UDim2.new(0, w, 0, h)
		img.Position = UDim2.new(0, x, 0, 480 - h)
		img.BackgroundTransparency = 1
		img.Image = assetId
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = 4
		img.Parent = villageLayer

		if glowX and glowY then
			addWarmLight(villageLayer, x + glowX + 20, 480 - h + glowY + 14, 210, Color3.fromRGB(251, 146, 60), 14, true)
		end

		if signText then
			local sign = Instance.new("TextLabel")
			sign.Size = UDim2.new(0, 118, 0, 18)
			sign.Position = UDim2.new(0, x + math.floor(w * 0.5) - 59, 0, 480 - h - 22)
			sign.BackgroundColor3 = Color3.fromRGB(24, 20, 26)
			sign.BorderSizePixel = 2
			sign.BorderColor3 = Color3.fromRGB(190, 142, 72)
			sign.Font = Enum.Font.Arcade
			sign.TextSize = 10
			sign.TextColor3 = Color3.fromRGB(253, 224, 110)
			sign.Text = signText
			sign.ZIndex = 8
			sign.Parent = villageLayer
		end
	end

	placePixelBuilding("rbxassetid://107382610678522", 25, 230, 211, "PANDAI BESI", nil, nil)
	placePixelBuilding("rbxassetid://112034979557223", 315, 230, 253, "BALAI KNIGHT", nil, nil)
	placePixelBuilding("rbxassetid://86623281389539", 685, 226, 214, "PENGINAPAN", nil, nil)
	placePixelBuilding("rbxassetid://76529020420796", 1120, 128, 290, nil, nil, nil)

	local winFlickers = {}
	-- Helper: Warm Window Glass Refraction & Downward Sill Spill (interior lamp light pouring out)
	local function addWindowGlassGlow(wx: number, wy: number, ww: number, wh: number)
		local pane = Instance.new("Frame")
		pane.Size = UDim2.new(0, ww, 0, wh)
		pane.Position = UDim2.new(0, wx - math.floor(ww * 0.5), 0, wy - math.floor(wh * 0.5))
		pane.BackgroundColor3 = Color3.fromRGB(255, 224, 138)
		pane.BackgroundTransparency = 0.46
		pane.BorderSizePixel = 0
		pane.ZIndex = 14
		pane.Parent = villageLayer

		-- Downward & outward light refraction spilling onto window sill & wall below
		local sillSpill = Instance.new("ImageLabel")
		sillSpill.Size = UDim2.new(0, ww + 42, 0, wh + 50)
		sillSpill.Position = UDim2.new(0, wx - math.floor((ww + 42) * 0.5), 0, wy - math.floor(wh * 0.5) - 4)
		sillSpill.BackgroundTransparency = 1
		sillSpill.Image = "rbxassetid://115834154259213"
		sillSpill.ImageColor3 = Color3.fromRGB(255, 198, 92)
		sillSpill.ImageTransparency = 0.44
		sillSpill.ZIndex = 14
		sillSpill.Parent = villageLayer

		-- Soft surrounding frame refraction halo
		local bounce = Instance.new("ImageLabel")
		bounce.Size = UDim2.new(0, ww + 56, 0, wh + 52)
		bounce.Position = UDim2.new(0, wx - math.floor((ww + 56) * 0.5), 0, wy - math.floor((wh + 52) * 0.5))
		bounce.BackgroundTransparency = 1
		bounce.Image = RADIAL_GLOW_ID
		bounce.ImageColor3 = Color3.fromRGB(255, 190, 82)
		bounce.ImageTransparency = 0.54
		bounce.ZIndex = 14
		bounce.Parent = villageLayer

		table.insert(winFlickers, { pane = pane, spill = sillSpill, bounce = bounce, phase = (#winFlickers * 1.1) })
	end

	-- Helper: Animated Flickering Pixel Torch / Forge Flame + Focused Glow
	local function addAnimatedTorchFlame(fx: number, fy: number, scale: number, glowSize: number)
		addWarmLight(villageLayer, fx, fy + 2, glowSize, Color3.fromRGB(251, 146, 60), 14, true)

		local outerF = Instance.new("Frame")
		outerF.Size = UDim2.new(0, math.floor(8 * scale), 0, math.floor(11 * scale))
		outerF.Position = UDim2.new(0, fx - math.floor(4 * scale), 0, fy - math.floor(8 * scale))
		outerF.BackgroundColor3 = Color3.fromRGB(249, 115, 22)
		outerF.BackgroundTransparency = 0.15
		outerF.BorderSizePixel = 0
		outerF.ZIndex = 15
		outerF.Parent = villageLayer

		local innerF = Instance.new("Frame")
		innerF.Size = UDim2.new(0, math.floor(4 * scale), 0, math.floor(6 * scale))
		innerF.Position = UDim2.new(0.5, -math.floor(2 * scale), 1, -math.floor(6 * scale))
		innerF.BackgroundColor3 = Color3.fromRGB(254, 240, 138)
		innerF.BorderSizePixel = 0
		innerF.ZIndex = 16
		innerF.Parent = outerF

		table.insert(torchFlames, { outer = outerF, fx = fx, fy = fy, scale = scale, phase = math.random() * 6.28 })
	end

	-- Exact Building Window Glass Glows
	addWindowGlassGlow(88, 419, 14, 18) -- Pandai Besi window
	for _, wPos in ipairs({ {354, 358}, {399, 358}, {459, 358}, {504, 358} }) do
		addWindowGlassGlow(wPos[1], wPos[2], 14, 20) -- Balai Knight upstairs
	end
	addWindowGlassGlow(366, 432, 12, 18) -- Balai Knight downstairs L
	addWindowGlassGlow(493, 432, 12, 18) -- Balai Knight downstairs R
	addWindowGlassGlow(741, 378, 14, 18) -- Penginapan upstairs
	addWindowGlassGlow(1183, 283, 14, 22) -- Watchtower arched window

	-- Exact Animated Torches, Forge Fire & Hanging Lanterns
	addAnimatedTorchFlame(177, 445, 1.5, 120) -- Pandai Besi Forge Hearth
	addAnimatedTorchFlame(1156, 268, 0.9, 86) -- Watchtower Left Torch
	addAnimatedTorchFlame(1213, 267, 0.9, 86) -- Watchtower Right Torch
	addWarmLight(villageLayer, 779, 442, 82, Color3.fromRGB(253, 205, 86), 14, true) -- Penginapan Hanging Lantern

	-- Portal & Ambient Village Fireflies / Forge Embers
	addWarmLight(villageLayer, 1422, 410, 260, Color3.fromRGB(45, 212, 191), 14, true)
	for i = 1, 10 do
		local ff = Instance.new("Frame")
		local isEmber = (i <= 4)
		ff.Size = UDim2.new(0, isEmber and 3 or 4, 0, isEmber and 3 or 4)
		local fx = isEmber and math.random(120, 220) or math.random(80, 1480)
		local fy = isEmber and math.random(390, 455) or math.random(310, 455)
		ff.Position = UDim2.new(0, fx, 0, fy)
		ff.BackgroundColor3 = isEmber and Color3.fromRGB(251, 146, 60) or Color3.fromRGB(253, 224, 110)
		ff.BackgroundTransparency = 0.25
		ff.BorderSizePixel = 0
		ff.ZIndex = 12
		ff.Parent = villageLayer
		table.insert(fireflies, {
			frame = ff,
			bx = fx,
			by = fy,
			isEmber = isEmber,
			phase = i * 0.9,
			speed = isEmber and (1.4 + (i % 3) * 0.3) or (0.8 + (i % 4) * 0.25),
		})
	end

	-- 3. Glowing Street Lamps with Flickering Shader Cones
	local lampPositions = { 268, 558, 668, 938, 1260 }
	local lampFlickers = {}
	for idx, lx in ipairs(lampPositions) do
		local post = Instance.new("Frame")
		post.Size = UDim2.new(0, 6, 0, 82)
		post.Position = UDim2.new(0, lx, 0, 398)
		post.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
		post.BorderSizePixel = 1
		post.BorderColor3 = Color3.fromRGB(14, 16, 22)
		post.ZIndex = 7
		post.Parent = villageLayer

		local arm = Instance.new("Frame")
		arm.Size = UDim2.new(0, 18, 0, 4)
		arm.Position = UDim2.new(0, 0, 0, 0)
		arm.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
		arm.BorderSizePixel = 0
		arm.ZIndex = 7
		arm.Parent = post

		-- Parent shader cone, ground pool & bulb directly to villageLayer (ZIndex=14..15) so they shine ABOVE ZIndex=13 darkness!
		local lightCone = Instance.new("ImageLabel")
		lightCone.Name = "LampShaderCone"
		lightCone.Size = UDim2.new(0, 108, 0, 104)
		lightCone.Position = UDim2.new(0, lx + 16 - 54, 0, 392)
		lightCone.BackgroundTransparency = 1
		lightCone.Image = "rbxassetid://115834154259213"
		lightCone.ImageColor3 = Color3.fromRGB(255, 214, 110)
		lightCone.ImageTransparency = 0.18
		lightCone.ZIndex = 14
		lightCone.Parent = villageLayer

		local groundPool = Instance.new("ImageLabel")
		groundPool.Size = UDim2.new(0, 118, 0, 22)
		groundPool.Position = UDim2.new(0, lx + 16 - 59, 0, 470)
		groundPool.BackgroundTransparency = 1
		groundPool.Image = RADIAL_GLOW_ID
		groundPool.ImageColor3 = Color3.fromRGB(255, 214, 110)
		groundPool.ImageTransparency = 0.28
		groundPool.ZIndex = 14
		groundPool.Parent = villageLayer

		local lantern = Instance.new("Frame")
		lantern.Size = UDim2.new(0, 12, 0, 14)
		lantern.Position = UDim2.new(0, lx + 10, 0, 402)
		lantern.BackgroundColor3 = Color3.fromRGB(255, 246, 175)
		lantern.BorderSizePixel = 2
		lantern.BorderColor3 = Color3.fromRGB(245, 158, 11)
		lantern.ZIndex = 15
		lantern.Parent = villageLayer

		table.insert(lampFlickers, { cone = lightCone, pool = groundPool, bulb = lantern, phase = idx * 1.3 })
	end

	-- Swaying Pixel Grass Tufts along Village Ground
	local grassTufts = {}
	for gx = 18, 1520, 56 do
		local blade = Instance.new("Frame")
		local bh = (gx % 112 == 18) and 10 or 7
		blade.Size = UDim2.new(0, 4, 0, bh)
		blade.AnchorPoint = Vector2.new(0.5, 1)
		blade.Position = UDim2.new(0, gx, 0, 480)
		blade.BackgroundColor3 = (gx % 112 == 18) and Color3.fromRGB(34, 138, 72) or Color3.fromRGB(26, 112, 58)
		blade.BorderSizePixel = 0
		blade.ZIndex = 12
		blade.Parent = villageLayer
		table.insert(grassTufts, { frame = blade, gx = gx })
	end

	-- Unified Ambient Object Animation Loop (12.5 Hz, viewport-culled, zero TweenService churn)
	task.spawn(function()
		while villageLayer and villageLayer.Parent do
			if p.zone == "village" then
				local t = tick()
				local camX = p.x or 600
				moonBloom.ImageTransparency = 0.22 + math.sin(t * 1.4) * 0.08
				for _, st in ipairs(starTwinkles) do
					st.glow.ImageTransparency = 0.38 + math.sin(t * st.speed + st.phase) * 0.30
				end
				for _, g in ipairs(grassTufts) do
					if math.abs(g.gx - camX) < 850 then
						g.frame.Rotation = math.sin(t * 2.6 + g.gx * 0.018) * 11
					end
				end
				for _, lf in ipairs(lampFlickers) do
					local f = math.sin(t * 5.2 + lf.phase) * 0.05 + math.sin(t * 11.7 + lf.phase) * 0.025
					lf.cone.ImageTransparency = math.clamp(0.18 + f, 0.10, 0.30)
					lf.pool.ImageTransparency = math.clamp(0.28 + f, 0.18, 0.40)
					lf.bulb.BackgroundTransparency = math.clamp(f * 0.8, 0, 0.18)
				end
				for _, wf in ipairs(winFlickers) do
					local f = math.sin(t * 3.8 + wf.phase) * 0.04 + math.sin(t * 8.1 + wf.phase) * 0.02
					wf.pane.BackgroundTransparency = math.clamp(0.46 + f, 0.34, 0.58)
					wf.spill.ImageTransparency = math.clamp(0.44 + f, 0.32, 0.56)
					wf.bounce.ImageTransparency = math.clamp(0.54 + f, 0.42, 0.66)
				end
				for _, wm in ipairs(warmFlickers) do
					if math.abs(wm.x - camX) < 900 then
						local d = math.sin(t * 4.2 + wm.phase) * 0.04 + math.sin(t * 11.3 + wm.phase) * 0.025
						wm.outer.ImageTransparency = math.clamp(0.28 + d, 0.18, 0.42)
						wm.core.ImageTransparency = math.clamp(0.40 + d, 0.28, 0.56)
					end
				end
				for _, tf in ipairs(torchFlames) do
					if math.abs(tf.fx - camX) < 850 then
						local tt = t * 12 + tf.phase
						local hOff = math.floor(math.sin(tt) * 2.5 * tf.scale)
						local xOff = math.floor(math.cos(tt * 1.4) * 1.2 * tf.scale)
						tf.outer.Size = UDim2.new(0, math.floor(8 * tf.scale), 0, math.max(4, math.floor(10 * tf.scale) + hOff))
						tf.outer.Position = UDim2.new(0, tf.fx - math.floor(4 * tf.scale) + xOff, 0, tf.fy - math.floor(7 * tf.scale) - hOff)
					end
				end
				for _, ff in ipairs(fireflies) do
					if math.abs(ff.bx - camX) < 850 then
						if ff.isEmber then
							local prog = (t * ff.speed * 0.45 + ff.phase) % 1
							ff.frame.Position = UDim2.new(0, ff.bx + math.sin(prog * 6.28 + ff.phase) * 10, 0, ff.by - prog * 34)
							ff.frame.BackgroundTransparency = 0.2 + prog * 0.72
						else
							local ang = t * ff.speed + ff.phase
							ff.frame.Position = UDim2.new(0, ff.bx + math.sin(ang) * 14, 0, ff.by + math.cos(ang * 1.3) * 12)
							ff.frame.BackgroundTransparency = 0.38 + math.sin(ang * 2) * 0.25
						end
					end
				end
			end
			task.wait(0.08)
		end
	end)

	-- Rising Pixel Chimney Smoke (Pandai Besi & Penginapan)
	task.spawn(function()
		local chimneys = { {162, 270}, {838, 268} }
		while villageLayer and villageLayer.Parent do
			if p.zone == "village" then
				local camX = p.x or 600
				for _, ch in ipairs(chimneys) do
					if math.abs(ch[1] - camX) < 850 then
						local puff = Instance.new("Frame")
						puff.Size = UDim2.new(0, 7, 0, 7)
						puff.Position = UDim2.new(0, ch[1] + math.random(-3, 3), 0, ch[2])
						puff.BackgroundColor3 = Color3.fromRGB(115, 125, 150)
						puff.BackgroundTransparency = 0.52
						puff.BorderSizePixel = 0
						puff.ZIndex = 12
						puff.Parent = villageLayer
						TweenService:Create(puff, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
							Position = puff.Position + UDim2.new(0, math.random(12, 24), 0, -math.random(36, 54)),
							Size = UDim2.new(0, 12, 0, 12),
							BackgroundTransparency = 1,
						}):Play()
						Debris:AddItem(puff, 1.55)
					end
				end
			end
			task.wait(1.2)
		end
	end)

	-- Merchant Lantern Staff Focused Glow
	addWarmLight(villageLayer, 1058, 434, 78, Color3.fromRGB(253, 210, 95), 14, true)

	-- Anvil & Glowing Forge outside Pandai Besi (x = 212)
	local anvil = Instance.new("Frame")
	anvil.Size = UDim2.new(0, 26, 0, 16)
	anvil.Position = UDim2.new(0, 212, 0, 464)
	anvil.BackgroundColor3 = Color3.fromRGB(75, 85, 99)
	anvil.BorderSizePixel = 2
	anvil.BorderColor3 = Color3.fromRGB(20, 22, 30)
	anvil.ZIndex = 8
	anvil.Parent = villageLayer

	-- Training Dummy near Class Master (x = 492)
	local dummyPost = Instance.new("Frame")
	dummyPost.Size = UDim2.new(0, 6, 0, 46)
	dummyPost.Position = UDim2.new(0, 496, 0, 434)
	dummyPost.BackgroundColor3 = Color3.fromRGB(92, 60, 38)
	dummyPost.BorderSizePixel = 0
	dummyPost.ZIndex = 8
	dummyPost.Parent = villageLayer
	local dummyBody = Instance.new("Frame")
	dummyBody.Size = UDim2.new(0, 20, 0, 24)
	dummyBody.Position = UDim2.new(0, -7, 0, 6)
	dummyBody.BackgroundColor3 = Color3.fromRGB(217, 179, 108)
	dummyBody.BorderSizePixel = 2
	dummyBody.BorderColor3 = Color3.fromRGB(68, 48, 28)
	dummyBody.ZIndex = 9
	dummyBody.Parent = dummyPost
	local dummyHead = Instance.new("Frame")
	dummyHead.Size = UDim2.new(0, 14, 0, 14)
	dummyHead.Position = UDim2.new(0, -4, 0, -10)
	dummyHead.BackgroundColor3 = Color3.fromRGB(234, 198, 128)
	dummyHead.BorderSizePixel = 2
	dummyHead.BorderColor3 = Color3.fromRGB(68, 48, 28)
	dummyHead.ZIndex = 9
	dummyHead.Parent = dummyPost

	-- Stone Well (16-bit Pixel Art)
	local well = Instance.new("ImageLabel")
	well.Name = "StoneWell"
	well.Size = UDim2.new(0, 72, 0, 81)
	well.Position = UDim2.new(0, 620, 0, 399)
	well.BackgroundTransparency = 1
	well.Image = "rbxassetid://132153341738275"
	well.ScaleType = Enum.ScaleType.Fit
	well.ResampleMode = Enum.ResamplerMode.Pixelated
	well.ZIndex = 9
	well.Parent = villageLayer

	-- Merchant Stall (16-bit Pixel Art)
	local stall = Instance.new("ImageLabel")
	stall.Name = "MerchantStall"
	stall.Size = UDim2.new(0, 114, 0, 90)
	stall.Position = UDim2.new(0, 962, 0, 390)
	stall.BackgroundTransparency = 1
	stall.Image = "rbxassetid://138716487796964"
	stall.ScaleType = Enum.ScaleType.Fit
	stall.ResampleMode = Enum.ResamplerMode.Pixelated
	stall.ZIndex = 8
	stall.Parent = villageLayer

	-- Pixel Bushes along the Village
	for _, bx in ipairs({ 20, 285, 690, 905, 1085, 1465 }) do
		stampPixelTile(villageLayer, ENV_TILES.BUSH, bx, 480 - (10 * 4), 4, 8, false)
	end

	-- 4. Village Pixel Ground (3 Tiled ImageLabels instead of 9,000+ Frames)
	local function makeTiledStrip(parent: Instance, assetId: string, x: number, y: number, w: number, h: number, tw: number, th: number, z: number)
		local strip = Instance.new("ImageLabel")
		strip.Size = UDim2.new(0, w, 0, h)
		strip.Position = UDim2.new(0, x, 0, y)
		strip.BackgroundTransparency = 1
		strip.Image = assetId
		strip.ScaleType = Enum.ScaleType.Tile
		strip.TileSize = UDim2.new(0, tw, 0, th)
		strip.ResampleMode = Enum.ResamplerMode.Pixelated
		strip.ZIndex = z
		strip.Parent = parent
	end
	makeTiledStrip(villageLayer, "rbxassetid://108592275413787", 0, 480, 1984, 64, 64, 64, 9)
	makeTiledStrip(villageLayer, "rbxassetid://139173987471481", 0, 544, 1984, 48, 64, 48, 9)
	makeTiledStrip(villageLayer, "rbxassetid://126465711701840", 0, 592, 1984, 48, 64, 48, 9)

	local VillageNPCs = require(script.Parent:WaitForChild("VillageNPCs"))
	local function buildPixelNPC(kind: string, nx: number, ny: number): Frame
		return VillageNPCs.Build(villageLayer, kind, nx, ny)
	end
	-- Ambient Anime Pixel NPCs: Blacksmith & Merchant (feet planted at y = 480)
	buildPixelNPC("smith", 160, 392)
	buildPixelNPC("merchant", 980, 392)

	-- 5. 3 Interactive Village Elements:
	-- A) NPC Class Master / Altar Pelatihan (16-bit Pixel Art)
	local altar = Instance.new("ImageLabel")
	altar.Name = "TrainingAltar"
	altar.Size = UDim2.new(0, 66, 0, 72)
	altar.Position = UDim2.new(0, 496, 0, 408)
	altar.BackgroundTransparency = 1
	altar.Image = "rbxassetid://136830949116939"
	altar.ScaleType = Enum.ScaleType.Fit
	altar.ResampleMode = Enum.ResamplerMode.Pixelated
	altar.ZIndex = 10
	altar.Parent = villageLayer
	addWarmLight(villageLayer, 529, 434, 64, Color3.fromRGB(110, 195, 225), 14, true)

	local master = buildPixelNPC("master", 538, 392)
	local mLbl = Instance.new("TextLabel")
	mLbl.Size = UDim2.new(0, 180, 0, 18)
	mLbl.Position = UDim2.new(0, -42, 0, -14)
	mLbl.BackgroundTransparency = 1
	mLbl.Font = Enum.Font.Arcade
	mLbl.TextSize = 12
	mLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
	mLbl.TextStrokeTransparency = 0
	mLbl.Text = "CLASS MASTER [E]"
	mLbl.ZIndex = 18
	mLbl.Parent = master

	-- B) Papan Status / Guild Quest Board (16-bit Pixel Art)
	local board = Instance.new("ImageLabel")
	board.Name = "StatusBoard"
	board.Size = UDim2.new(0, 84, 0, 81)
	board.Position = UDim2.new(0, 846, 0, 399)
	board.BackgroundTransparency = 1
	board.Image = "rbxassetid://110010141633210"
	board.ScaleType = Enum.ScaleType.Fit
	board.ResampleMode = Enum.ResamplerMode.Pixelated
	board.ZIndex = 10
	board.Parent = villageLayer
	local bLbl = Instance.new("TextLabel")
	bLbl.Size = UDim2.new(0, 180, 0, 18)
	bLbl.Position = UDim2.new(0, -48, 0, -22)
	bLbl.BackgroundTransparency = 1
	bLbl.Font = Enum.Font.Arcade
	bLbl.TextSize = 12
	bLbl.TextColor3 = Color3.fromRGB(253, 224, 71)
	bLbl.TextStrokeTransparency = 0
	bLbl.Text = "PAPAN STATUS [E]"
	bLbl.ZIndex = 18
	bLbl.Parent = board

	-- C) NPC Penjaga Gerbang Dungeon + Towering 16-bit Gothic Gate (x = 1310)
	local gate = Instance.new("ImageLabel")
	gate.Name = "DungeonGate"
	gate.Size = UDim2.new(0, 114, 0, 156)
	gate.Position = UDim2.new(0, 1370, 0, 324)
	gate.BackgroundTransparency = 1
	gate.Image = "rbxassetid://104768807117011"
	gate.ScaleType = Enum.ScaleType.Fit
	gate.ResampleMode = Enum.ResamplerMode.Pixelated
	gate.ZIndex = 10
	gate.Parent = villageLayer
	addWarmLight(villageLayer, 1427, 420, 110, Color3.fromRGB(95, 190, 210), 14, true)
	local keeper = buildPixelNPC("keeper", 1286, 392)
	local kLbl = Instance.new("TextLabel")
	kLbl.Size = UDim2.new(0, 200, 0, 18)
	kLbl.Position = UDim2.new(0, -52, 0, -14)
	kLbl.BackgroundTransparency = 1
	kLbl.Font = Enum.Font.Arcade
	kLbl.TextSize = 12
	kLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
	kLbl.TextStrokeTransparency = 0
	kLbl.Text = "PENJAGA GERBANG [E]"
	kLbl.ZIndex = 18
	kLbl.Parent = keeper

	villageInteractables = {
		{ id = "master", x = 582, label = "[E / Tap] Class Master & Skill Tree", action = function() Engine2D.ToggleSkillTree() end },
		{ id = "status", x = 888, label = "[E / Tap] Papan Status Karakter", action = function() Engine2D.ToggleStatusMenu() end },
		{ id = "gate", x = 1332, label = "[E / Tap] Penjaga Gerbang Dungeon", action = function() Engine2D.OpenGateDialog() end },
	}

	-- Floating Proximity Prompt in World
	interactPrompt = Instance.new("Frame")
	interactPrompt.Name = "InteractPrompt"
	interactPrompt.Size = UDim2.new(0, 300, 0, 30)
	interactPrompt.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
	interactPrompt.BorderSizePixel = 2
	interactPrompt.BorderColor3 = Color3.fromRGB(253, 224, 71)
	interactPrompt.Visible = false
	interactPrompt.ZIndex = 40
	interactPrompt.Parent = villageLayer

	interactPromptLbl = Instance.new("TextLabel")
	interactPromptLbl.Size = UDim2.new(1, 0, 1, 0)
	interactPromptLbl.BackgroundTransparency = 1
	interactPromptLbl.Font = Enum.Font.Arcade
	interactPromptLbl.TextSize = 12
	interactPromptLbl.TextColor3 = Color3.fromRGB(253, 224, 71)
	interactPromptLbl.ZIndex = 41
	interactPromptLbl.Parent = interactPrompt

	interactPrompt.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and nearestInteractable then
			nearestInteractable.action()
		end
	end)
end

function Engine2D.BuildDungeonArchitecture()
	local PX = 4

	-- HD-2D Dungeon Darkness Veil
	local dungeonDarkness = Instance.new("Frame")
	dungeonDarkness.Name = "DungeonAmbientDarkness"
	dungeonDarkness.Size = UDim2.new(0, 2000, 0, 800)
	dungeonDarkness.Position = UDim2.new(0, 0, 0, 0)
	dungeonDarkness.BackgroundColor3 = Color3.fromRGB(2, 5, 10)
	dungeonDarkness.BackgroundTransparency = 0.24
	dungeonDarkness.BorderSizePixel = 0
	dungeonDarkness.ZIndex = 13
	dungeonDarkness.Parent = dungeonLayer

	-- 2.1 Pixel Twilight Forest Sky Bands (Stepped 16-bit bands)
	local skyBands = {
		{ y = 0, h = 140, col = Color3.fromRGB(12, 24, 22) },
		{ y = 140, h = 130, col = Color3.fromRGB(16, 32, 28) },
		{ y = 270, h = 120, col = Color3.fromRGB(20, 40, 34) },
		{ y = 390, h = 100, col = Color3.fromRGB(16, 34, 26) },
	}
	for _, band in ipairs(skyBands) do
		local bf = Instance.new("Frame")
		bf.Size = UDim2.new(0, 2000, 0, band.h)
		bf.Position = UDim2.new(0, 0, 0, band.y)
		bf.BackgroundColor3 = band.col
		bf.BorderSizePixel = 0
		bf.ZIndex = 1
		bf.Parent = dungeonLayer
	end

	-- Distant Pixel Tree Silhouettes & Stepped Pixel Canopies
	local bgTrees = { 50, 220, 410, 620, 840, 1050, 1280, 1490, 1720 }
	for i, tx in ipairs(bgTrees) do
		local trunk = Instance.new("Frame")
		trunk.Size = UDim2.new(0, 36, 0, 480)
		trunk.Position = UDim2.new(0, tx + 20, 0, 0)
		trunk.BackgroundColor3 = Color3.fromRGB(16, 28, 22)
		trunk.BorderSizePixel = 0
		trunk.ZIndex = 2
		trunk.Parent = dungeonLayer
		stampPixelTile(dungeonLayer, ENV_TILES.CANOPY, tx - 8, (i % 3) * 24, 4, 2, true)
	end

	-- 2.2 Foreground Ancient Pixel Trees & Wooden Ruin Struts
	local pillarPositions = { 110, 460, 820, 1180, 1520, 1860 }
	for idx, px in ipairs(pillarPositions) do
		-- Pixel Bark Trunk
		local pil = Instance.new("Frame")
		pil.Size = UDim2.new(0, 48, 0, 480)
		pil.Position = UDim2.new(0, px, 0, 0)
		pil.BackgroundColor3 = Color3.fromRGB(64, 42, 28)
		pil.BorderSizePixel = 4
		pil.BorderColor3 = Color3.fromRGB(18, 22, 24)
		pil.ZIndex = 3
		pil.Parent = dungeonLayer

		for by = 0, 460, 24 do
			local notch = Instance.new("Frame")
			notch.Size = UDim2.new(0, 8, 0, 12)
			notch.Position = UDim2.new(0, (by % 48 == 0) and 8 or 28, 0, by)
			notch.BackgroundColor3 = Color3.fromRGB(42, 26, 18)
			notch.BorderSizePixel = 0
			notch.ZIndex = 4
			notch.Parent = pil
		end

		-- Wooden Cross-Braced Pixel Strut beside Tree
		local strut = Instance.new("Frame")
		strut.Size = UDim2.new(0, 16, 0, 480)
		strut.Position = UDim2.new(0, px + 52, 0, 0)
		strut.BackgroundColor3 = Color3.fromRGB(36, 24, 18)
		strut.BorderSizePixel = 2
		strut.BorderColor3 = Color3.fromRGB(18, 22, 24)
		strut.ZIndex = 3
		strut.Parent = dungeonLayer

		for sy = 16, 440, 32 do
			local bar = Instance.new("Frame")
			bar.Size = UDim2.new(0, 16, 0, 4)
			bar.Position = UDim2.new(0, 0, 0, sy)
			bar.BackgroundColor3 = Color3.fromRGB(98, 62, 38)
			bar.BorderSizePixel = 0
			bar.ZIndex = 4
			bar.Parent = strut
		end

		-- Overhead Pixel Canopy Cluster
		stampPixelTile(dungeonLayer, ENV_TILES.CANOPY, px - 24, -12, 5, 5, false)

		-- Pixelated Amber Forest Lantern (square pixel glow, no circles!)
		local lan = Instance.new("Frame")
		lan.Size = UDim2.new(0, 16, 0, 20)
		lan.Position = UDim2.new(0, px + 16, 0, 190)
		lan.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
		lan.BorderSizePixel = 4
		lan.BorderColor3 = Color3.fromRGB(18, 22, 24)
		lan.ZIndex = 6
		lan.Parent = dungeonLayer

		local lanCore = Instance.new("Frame")
		lanCore.Size = UDim2.new(0, 8, 0, 8)
		lanCore.Position = UDim2.new(0, 4, 0, 6)
		lanCore.BackgroundColor3 = Color3.fromRGB(254, 240, 138)
		lanCore.BorderSizePixel = 0
		lanCore.ZIndex = 7
		lanCore.Parent = lan
	end

	-- 2.3 Pixel Bushes & Hanging Pixel Vines + Fireflies
	local bushSpots = { 180, 350, 610, 740, 980, 1120, 1360, 1740 }
	for _, bx in ipairs(bushSpots) do
		stampPixelTile(dungeonLayer, ENV_TILES.BUSH, bx, 480 - (10 * 4), 4, 12, false)
	end

	local vinePositions = { 210, 330, 630, 970, 1330, 1690 }
	for i, vx in ipairs(vinePositions) do
		local vLen = 96 + ((i % 3) * 40)
		local vine = Instance.new("Frame")
		vine.Size = UDim2.new(0, 4, 0, vLen)
		vine.Position = UDim2.new(0, vx, 0, 0)
		vine.BackgroundColor3 = Color3.fromRGB(28, 102, 54)
		vine.BorderSizePixel = 0
		vine.ZIndex = 5
		vine.Parent = dungeonLayer

		for ly = 16, vLen - 8, 20 do
			local leaf = Instance.new("Frame")
			leaf.Size = UDim2.new(0, 8, 0, 4)
			leaf.Position = UDim2.new(0, (ly % 40 == 16) and -8 or 4, 0, ly)
			leaf.BackgroundColor3 = Color3.fromRGB(134, 239, 128)
			leaf.BorderSizePixel = 0
			leaf.ZIndex = 6
			leaf.Parent = vine
		end
	end

	local dFireflies = {}
	for i = 1, 10 do
		local ff = Instance.new("Frame")
		local bx = math.random(60, 1800)
		local by = math.random(120, 440)
		ff.Size = UDim2.new(0, 4, 0, 4)
		ff.Position = UDim2.new(0, bx, 0, by)
		ff.BackgroundColor3 = Color3.fromRGB(190, 242, 100)
		ff.BorderSizePixel = 0
		ff.ZIndex = 12
		ff.Parent = dungeonLayer
		table.insert(dFireflies, { frame = ff, bx = bx, by = by, phase = i * 0.8 })
	end
	task.spawn(function()
		while dungeonLayer and dungeonLayer.Parent do
			if p.zone ~= "village" then
				local t = tick()
				local camX = p.x or 600
				for _, df in ipairs(dFireflies) do
					if math.abs(df.bx - camX) < 850 then
						local a = t * 1.1 + df.phase
						df.frame.Position = UDim2.new(0, df.bx + math.sin(a) * 24, 0, df.by + math.cos(a * 1.3) * 18)
						df.frame.BackgroundTransparency = 0.35 + math.sin(a * 2) * 0.25
					end
				end
			end
			task.wait(0.08)
		end
	end)

	-- 2.4 16-Bit Pixel Tilemap Ground & Mossy Stone Platforms (Tiled ImageLabels)
	for _, plat in ipairs(platforms) do
		if plat.typ == "bridge" then
			local bw = math.ceil(plat.w / 64) * 64
			local function makeDungeonTile(assetId: string, y: number, h: number, th: number)
				local strip = Instance.new("ImageLabel")
				strip.Size = UDim2.new(0, bw, 0, h)
				strip.Position = UDim2.new(0, plat.x, 0, y)
				strip.BackgroundTransparency = 1
				strip.Image = assetId
				strip.ScaleType = Enum.ScaleType.Tile
				strip.TileSize = UDim2.new(0, 64, 0, th)
				strip.ResampleMode = Enum.ResamplerMode.Pixelated
				strip.ZIndex = 9
				strip.Parent = dungeonLayer
			end
			makeDungeonTile("rbxassetid://108592275413787", plat.y, 64, 64)
			makeDungeonTile("rbxassetid://139173987471481", plat.y + 64, 48, 48)
			makeDungeonTile("rbxassetid://126465711701840", plat.y + 112, 48, 48)
		else
			local numTiles = math.max(1, math.floor(plat.w / 64))
			for col = 0, numTiles - 1 do
				stampPixelTile(dungeonLayer, ENV_TILES.PLAT, plat.x + col * 64, plat.y, PX, 10, false)
			end
		end
	end

	-- 2.5 Pixelated Ancient Forest Shrine (Boss Chamber Portal - Zero UICorner!)
	stampPixelTile(dungeonLayer, ENV_TILES.SHRINE, 1600, 480 - (26 * 4), 4, 11, false)

	local portLabel = Instance.new("TextLabel")
	portLabel.Size = UDim2.new(0, 150, 0, 20)
	portLabel.Position = UDim2.new(0, 1600 - 35, 0, 480 - (26 * 4) - 24)
	portLabel.BackgroundTransparency = 1
	portLabel.Font = Enum.Font.Arcade
	portLabel.TextSize = 14
	portLabel.TextColor3 = Color3.fromRGB(167, 243, 208)
	portLabel.TextStrokeColor3 = Color3.fromRGB(10, 24, 18)
	portLabel.TextStrokeTransparency = 0
	portLabel.Text = "[ FOREST SHRINE ]"
	portLabel.ZIndex = 12
	portLabel.Parent = dungeonLayer
end

-- ========================================================
-- 3. PLAYER CHARACTER: ARMORED WHITE KNIGHT (12-FRAME SPRITE SHEET)
-- ========================================================

local EVOLUTION_SPRITE_SLOTS = {
	Knight = {
		title = "White Knight",
		W = Color3.fromRGB(252, 253, 255),
		S = Color3.fromRGB(212, 224, 240),
		C = Color3.fromRGB(236, 242, 250),
		V = Color3.fromRGB(56, 189, 248),
		slash = Color3.fromRGB(125, 211, 252),
		customFrames = nil, -- Placeholder slot for custom Lv1-9 RLE sprite sheet
	},
	AstralVanguard = {
		title = "Astral Vanguard",
		W = Color3.fromRGB(224, 248, 255),
		S = Color3.fromRGB(125, 211, 252),
		C = Color3.fromRGB(14, 116, 144),
		V = Color3.fromRGB(56, 235, 255),
		slash = Color3.fromRGB(56, 189, 248),
		customFrames = nil, -- Placeholder slot for Astral Vanguard RLE sprite sheet
	},
	GrandTemplar = {
		title = "Grand Templar",
		W = Color3.fromRGB(255, 250, 220),
		S = Color3.fromRGB(250, 204, 21),
		C = Color3.fromRGB(254, 243, 199),
		V = Color3.fromRGB(253, 224, 71),
		slash = Color3.fromRGB(250, 204, 21),
		customFrames = nil, -- Placeholder slot for Grand Templar RLE sprite sheet
	},
	CrimsonLord = {
		title = "Crimson Lord",
		W = Color3.fromRGB(70, 28, 38),
		S = Color3.fromRGB(159, 18, 57),
		C = Color3.fromRGB(136, 19, 55),
		V = Color3.fromRGB(248, 45, 70),
		slash = Color3.fromRGB(248, 60, 80),
		customFrames = nil, -- Placeholder slot for Crimson Lord RLE sprite sheet
	},
}

local armorWPixels: { Frame } = {}
local armorSPixels: { Frame } = {}
local capeCPixels: { Frame } = {}


function Engine2D.BuildPlayerCharacter()
	playerFrame = Instance.new("Frame")
	playerFrame.Name = "ArmoredWhiteKnight"
	playerFrame.Size = UDim2.new(0, p.w, 0, p.h)
	playerFrame.Position = UDim2.new(0, p.x, 0, p.y)
	playerFrame.BackgroundTransparency = 1
	playerFrame.ZIndex = 20
	playerFrame.Parent = world

	local playerLight = Instance.new("ImageLabel")
	playerLight.Name = "PlayerRimLight"
	playerLight.Size = UDim2.new(0, 190, 0, 190)
	playerLight.Position = UDim2.new(0.5, -95, 0.5, -90)
	playerLight.BackgroundTransparency = 1
	playerLight.Image = "rbxassetid://135995276888623"
	playerLight.ImageColor3 = Color3.fromRGB(165, 215, 255)
	playerLight.ImageTransparency = 0.56
	playerLight.ZIndex = 19
	playerLight.Parent = playerFrame

	local playerShadow = Instance.new("Frame")
	playerShadow.Name = "PixelShadow"
	playerShadow.Size = UDim2.new(0, 44, 0, 6)
	playerShadow.Position = UDim2.new(0.5, -22, 1, -3)
	playerShadow.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	playerShadow.BackgroundTransparency = 0.42
	playerShadow.BorderSizePixel = 0
	playerShadow.ZIndex = 19
	playerShadow.Parent = playerFrame

	local allKnightImgs: { ImageLabel } = {}
	local function makeKnightImg(name: string, assetId: string, tint: Color3?): ImageLabel
		local img = Instance.new("ImageLabel")
		img.Name = name
		img.Size = UDim2.new(0, 80, 0, 80)
		img.Position = UDim2.new(0, 8, 0, 20)
		img.BackgroundTransparency = 1
		img.Image = assetId
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ScaleType = Enum.ScaleType.Fit
		if tint then img.ImageColor3 = tint end
		-- Keep Visible=true + ImageTransparency=1 so Roblox streams/decodes all frames on spawn (no blink)
		img.Visible = true
		img.ImageTransparency = 1
		img.ZIndex = 21
		img.Parent = playerFrame
		table.insert(allKnightImgs, img)
		return img
	end

	local idle1R = makeKnightImg("Idle1R", "rbxassetid://111167487170802", nil)
	local idle1L = makeKnightImg("Idle1L", "rbxassetid://90954701938959", nil)
	local idle2R = makeKnightImg("Idle2R", "rbxassetid://138144212131195", nil)
	local idle2L = makeKnightImg("Idle2L", "rbxassetid://127448407397679", nil)
	local idle3R = makeKnightImg("Idle3R", "rbxassetid://89454786622781", nil)
	local idle3L = makeKnightImg("Idle3L", "rbxassetid://138291429488049", nil)
	local idle4R = makeKnightImg("Idle4R", "rbxassetid://133651813842271", nil)
	local idle4L = makeKnightImg("Idle4L", "rbxassetid://120181278559639", nil)
	local idle5R = makeKnightImg("Idle5R", "rbxassetid://109734021807299", nil)
	local idle5L = makeKnightImg("Idle5L", "rbxassetid://96071453354406", nil)
	local idle6R = makeKnightImg("Idle6R", "rbxassetid://138346265632303", nil)
	local idle6L = makeKnightImg("Idle6L", "rbxassetid://98991899022244", nil)
	local run1R = makeKnightImg("Run1R", "rbxassetid://83388538114992", nil)
	local run1L = makeKnightImg("Run1L", "rbxassetid://137115753282990", nil)
	local run2R = makeKnightImg("Run2R", "rbxassetid://128651444357501", nil)
	local run2L = makeKnightImg("Run2L", "rbxassetid://94934836806279", nil)
	local run3R = makeKnightImg("Run3R", "rbxassetid://84741361538015", nil)
	local run3L = makeKnightImg("Run3L", "rbxassetid://72428048251619", nil)
	local run4R = makeKnightImg("Run4R", "rbxassetid://126106642431269", nil)
	local run4L = makeKnightImg("Run4L", "rbxassetid://79620855099274", nil)
	local run5R = makeKnightImg("Run5R", "rbxassetid://137463892178979", nil)
	local run5L = makeKnightImg("Run5L", "rbxassetid://120324173308592", nil)
	local run6R = makeKnightImg("Run6R", "rbxassetid://97889746766209", nil)
	local run6L = makeKnightImg("Run6L", "rbxassetid://80339244197788", nil)
	local atk1R = makeKnightImg("Atk1R", "rbxassetid://74528080807902", nil)
	local atk1L = makeKnightImg("Atk1L", "rbxassetid://118709883436783", nil)
	local atk2R = makeKnightImg("Atk2R", "rbxassetid://78070018995005", nil)
	local atk2L = makeKnightImg("Atk2L", "rbxassetid://92614143836970", nil)
	local atk3R = makeKnightImg("Atk3R", "rbxassetid://104349684218153", nil)
	local atk3L = makeKnightImg("Atk3L", "rbxassetid://77177461554180", nil)
	local atk4R = makeKnightImg("Atk4R", "rbxassetid://119927017938675", nil)
	local atk4L = makeKnightImg("Atk4L", "rbxassetid://110634884022521", nil)
	local dash1R = makeKnightImg("Dash1R", "rbxassetid://110323645382040", nil)
	local dash1L = makeKnightImg("Dash1L", "rbxassetid://87290524309824", nil)
	local dash2R = makeKnightImg("Dash2R", "rbxassetid://110889540268807", nil)
	local dash2L = makeKnightImg("Dash2L", "rbxassetid://102869594227527", nil)
	local dash3R = makeKnightImg("Dash3R", "rbxassetid://102267641121604", nil)
	local dash3L = makeKnightImg("Dash3L", "rbxassetid://114188536975397", nil)
	local dash4R = makeKnightImg("Dash4R", "rbxassetid://139121168868811", nil)
	local dash4L = makeKnightImg("Dash4L", "rbxassetid://80160472756015", nil)
	local heavy1R = makeKnightImg("Heavy1R", "rbxassetid://107065279070673", nil)
	local heavy1L = makeKnightImg("Heavy1L", "rbxassetid://97297825705713", nil)
	local heavy2R = makeKnightImg("Heavy2R", "rbxassetid://103345522102564", nil)
	local heavy2L = makeKnightImg("Heavy2L", "rbxassetid://79489157980829", nil)
	local heavy3R = makeKnightImg("Heavy3R", "rbxassetid://108434924801559", nil)
	local heavy3L = makeKnightImg("Heavy3L", "rbxassetid://99711717699039", nil)
	local heavy4R = makeKnightImg("Heavy4R", "rbxassetid://104788884365090", nil)
	local heavy4L = makeKnightImg("Heavy4L", "rbxassetid://84513211922878", nil)

	-- Modular Swappable Weapon ImageLabel (attached to Knight's hand pivot during attacks)
	local wImg = Instance.new("ImageLabel")
	wImg.Name = "PlayerWeapon"
	wImg.Size = UDim2.new(0, 50, 0, 50)
	wImg.AnchorPoint = Vector2.new(0.5, 0.5)
	wImg.Position = UDim2.new(0, 62, 0, 66)
	wImg.BackgroundTransparency = 1
	wImg.Image = EQUIPPED_WEAPON_IMAGE
	wImg.ResampleMode = Enum.ResamplerMode.Pixelated
	wImg.ScaleType = Enum.ScaleType.Fit
	wImg.Visible = false
	wImg.ZIndex = 23
	wImg.Parent = playerFrame
	playerWeaponImg = wImg
	table.insert(allKnightImgs, wImg)

	-- Off-hand Dual Sword (Vanguard)
	local offImg = Instance.new("ImageLabel")
	offImg.Name = "PlayerOffhandWeapon"
	offImg.Size = UDim2.new(0, 38, 0, 38)
	offImg.AnchorPoint = Vector2.new(0.5, 0.5)
	offImg.Position = UDim2.new(0, 44, 0, 52)
	offImg.BackgroundTransparency = 1
	offImg.Image = EVOLUTION_ASSETS.AstralVanguard.weapon
	offImg.ResampleMode = Enum.ResamplerMode.Pixelated
	offImg.ScaleType = Enum.ScaleType.Fit
	offImg.Visible = false
	offImg.ZIndex = 20
	offImg.Parent = playerFrame
	playerOffhandImg = offImg
	table.insert(allKnightImgs, offImg)

	-- Templar 16-bit Pixel Shield Asset (strapped on back when idle/run)
	local sh = Instance.new("ImageLabel")
	sh.Name = "PlayerTemplarShield"
	sh.Size = UDim2.new(0, 28, 0, 28)
	sh.AnchorPoint = Vector2.new(0.5, 0.5)
	sh.Position = UDim2.new(0, 42, 0, 54)
	sh.BackgroundTransparency = 1
	sh.Image = EVOLUTION_ASSETS.GrandTemplar.shield
	sh.ResampleMode = Enum.ResamplerMode.Pixelated
	sh.ScaleType = Enum.ScaleType.Fit
	sh.Visible = false
	sh.ZIndex = 20
	sh.Parent = playerFrame
	playerShieldFrame = sh
	table.insert(allKnightImgs, sh)

	-- Evolution Character Sprite Slots (Idle 4f, Attack 6f, Run 4f, Jump 2f, Evade 2f, Parry 4f R & L)
	evoIdleRight, evoIdleLeft = {}, {}
	evoAtkRight, evoAtkLeft = {}, {}
	evoRunRight, evoRunLeft = {}, {}
	evoJumpRight, evoJumpLeft = {}, {}
	evoEvadeRight, evoEvadeLeft = {}, {}
	evoParryRight, evoParryLeft = {}, {}
	evoComboRight, evoComboLeft = { {}, {}, {}, {} }, { {}, {}, {}, {} }
	for c = 1, 4 do
		local rKey = "combo" .. c .. "R"
		local lKey = "combo" .. c .. "L"
		for i = 1, 4 do
			table.insert(evoComboRight[c], makeKnightImg("EvoC" .. c .. "_" .. i .. "R", (EVOLUTION_ASSETS.Knight :: any)[rKey][i]))
			table.insert(evoComboLeft[c], makeKnightImg("EvoC" .. c .. "_" .. i .. "L", (EVOLUTION_ASSETS.Knight :: any)[lKey][i]))
		end
	end
	for i = 1, 4 do
		table.insert(evoIdleRight, makeKnightImg("EvoIdle" .. i .. "R", EVOLUTION_ASSETS.Knight.idleR[i]))
		table.insert(evoIdleLeft, makeKnightImg("EvoIdle" .. i .. "L", EVOLUTION_ASSETS.Knight.idleL[i]))
		table.insert(evoRunRight, makeKnightImg("EvoRun" .. i .. "R", EVOLUTION_ASSETS.Knight.runR[i]))
		table.insert(evoRunLeft, makeKnightImg("EvoRun" .. i .. "L", EVOLUTION_ASSETS.Knight.runL[i]))
		table.insert(evoParryRight, makeKnightImg("EvoParry" .. i .. "R", EVOLUTION_ASSETS.GrandTemplar.parryR[i]))
		table.insert(evoParryLeft, makeKnightImg("EvoParry" .. i .. "L", EVOLUTION_ASSETS.GrandTemplar.parryL[i]))
	end
	for i = 1, 6 do
		table.insert(evoAtkRight, makeKnightImg("EvoAtk" .. i .. "R", EVOLUTION_ASSETS.Knight.atkR[i]))
		table.insert(evoAtkLeft, makeKnightImg("EvoAtk" .. i .. "L", EVOLUTION_ASSETS.Knight.atkL[i]))
	end
	for i = 1, 2 do
		table.insert(evoJumpRight, makeKnightImg("EvoJump" .. i .. "R", EVOLUTION_ASSETS.Knight.jumpR[i]))
		table.insert(evoJumpLeft, makeKnightImg("EvoJump" .. i .. "L", EVOLUTION_ASSETS.Knight.jumpL[i]))
		table.insert(evoEvadeRight, makeKnightImg("EvoEvade" .. i .. "R", EVOLUTION_ASSETS.Knight.evadeR[i]))
		table.insert(evoEvadeLeft, makeKnightImg("EvoEvade" .. i .. "L", EVOLUTION_ASSETS.Knight.evadeL[i]))
	end
	local hurtR = makeKnightImg("HurtR", "rbxassetid://72184867433276", Color3.fromRGB(255, 110, 120))
	local hurtL = makeKnightImg("HurtL", "rbxassetid://90838983131476", Color3.fromRGB(255, 110, 120))

	idleRight = { idle1R, idle2R, idle3R, idle4R, idle5R, idle6R }
	idleLeft = { idle1L, idle2L, idle3L, idle4L, idle5L, idle6L }
	walkRight, walkLeft = { run1R, run2R, run3R, run4R, run5R, run6R }, { run1L, run2L, run3L, run4L, run5L, run6L }
	atkRight, atkLeft = { atk1R, atk2R, atk3R, atk4R }, { atk1L, atk2L, atk3L, atk4L }
	dashAtkRight, dashAtkLeft = { dash1R, dash2R, dash3R, dash4R }, { dash1L, dash2L, dash3L, dash4L }
	heavyRight, heavyLeft = { heavy1R, heavy2R, heavy3R, heavy4R }, { heavy1L, heavy2L, heavy3L, heavy4L }
	hurtRight, hurtLeft = { hurtR }, { hurtL }

	idleRight[1].ImageTransparency = 0
	anim.activeFrame = idleRight[1]
	task.spawn(function()
		for _, kImg in ipairs(allKnightImgs) do
			if kImg ~= anim.activeFrame then
				kImg.ImageTransparency = 0.99
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(allKnightImgs)
		end)
		task.wait(0.3)
		for _, kImg in ipairs(allKnightImgs) do
			if kImg ~= anim.activeFrame and kImg ~= anim.prevFrame and kImg ~= playerWeaponImg then
				kImg.ImageTransparency = 1
			elseif kImg == playerWeaponImg then
				kImg.ImageTransparency = 0
			end
		end
	end)
end

-- ========================================================
-- 4. SPAWN ANIME MONSTERS: SHADOW KITSUNE & DEMON SAMURAI
-- ========================================================
function Engine2D.SpawnMonsters()
	for _, m in ipairs(mobs) do
		local mFrame = Instance.new("Frame")
		mFrame.Name = "Mob_" .. m.name
		mFrame.Size = UDim2.new(0, m.w, 0, m.h)
		mFrame.Position = UDim2.new(0, m.x, 0, m.y)
		mFrame.BackgroundTransparency = 1
		mFrame.Visible = false
		m.isAlive = false
		mFrame.ZIndex = 20
		mFrame.Parent = dungeonLayer
		m.frame = mFrame

		local nameTag = Instance.new("TextLabel")
		nameTag.Size = UDim2.new(0, 160, 0, 14)
		nameTag.Position = UDim2.new(0, (m.w / 2) - 80, 0, -26)
		nameTag.BackgroundTransparency = 1
		nameTag.Font = Enum.Font.Arcade
		nameTag.TextSize = 12
		nameTag.TextColor3 = (m.kind == "kitsune") and Color3.fromRGB(216, 180, 254) or Color3.fromRGB(251, 191, 36)
		nameTag.TextStrokeColor3 = Color3.fromRGB(10, 10, 15)
		nameTag.TextStrokeTransparency = 0
		nameTag.Text = string.format("[Lv.%d] %s", m.lvl, m.name)
		nameTag.ZIndex = 25
		nameTag.Parent = mFrame

		local hpBg = Instance.new("Frame")
		hpBg.Size = UDim2.new(0, 50, 0, 6)
		hpBg.Position = UDim2.new(0, (m.w / 2) - 25, 0, -10)
		hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
		hpBg.BorderSizePixel = 1
		hpBg.BorderColor3 = Color3.fromRGB(0, 0, 0)
		hpBg.ZIndex = 25
		hpBg.Parent = mFrame

		local hpFill = Instance.new("Frame")
		hpFill.Size = UDim2.new(1, 0, 1, 0)
		hpFill.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
		hpFill.BorderSizePixel = 0
		hpFill.ZIndex = 26
		hpFill.Parent = hpBg
		m.hpFill = hpFill

		if m.kind == "kitsune" then
			local kHead = Instance.new("Frame")
			kHead.Size = UDim2.new(0, 26, 0, 20)
			kHead.Position = UDim2.new(0, 9, 0, 2)
			kHead.BackgroundColor3 = Color3.fromRGB(30, 27, 46)
			kHead.BorderSizePixel = 1
			kHead.BorderColor3 = Color3.fromRGB(15, 12, 24)
			kHead.ZIndex = 21
			kHead.Parent = mFrame

			local earL = Instance.new("Frame")
			earL.Size = UDim2.new(0, 8, 0, 16)
			earL.Position = UDim2.new(0, 2, 0, -14)
			earL.Rotation = -15
			earL.BackgroundColor3 = Color3.fromRGB(30, 27, 46)
			earL.BorderSizePixel = 1
			earL.BorderColor3 = Color3.fromRGB(15, 12, 24)
			earL.ZIndex = 20
			earL.Parent = kHead

			local earInL = Instance.new("Frame")
			earInL.Size = UDim2.new(0, 4, 0, 10)
			earInL.Position = UDim2.new(0, 2, 0, 4)
			earInL.BackgroundColor3 = Color3.fromRGB(244, 114, 182)
			earInL.BorderSizePixel = 0
			earInL.ZIndex = 21
			earInL.Parent = earL

			local earR = Instance.new("Frame")
			earR.Size = UDim2.new(0, 8, 0, 16)
			earR.Position = UDim2.new(0, 16, 0, -14)
			earR.Rotation = 15
			earR.BackgroundColor3 = Color3.fromRGB(30, 27, 46)
			earR.BorderSizePixel = 1
			earR.BorderColor3 = Color3.fromRGB(15, 12, 24)
			earR.ZIndex = 20
			earR.Parent = kHead

			local earInR = Instance.new("Frame")
			earInR.Size = UDim2.new(0, 4, 0, 10)
			earInR.Position = UDim2.new(0, 2, 0, 4)
			earInR.BackgroundColor3 = Color3.fromRGB(244, 114, 182)
			earInR.BorderSizePixel = 0
			earInR.ZIndex = 21
			earInR.Parent = earR

			local kEye = Instance.new("Frame")
			kEye.Size = UDim2.new(0, 6, 0, 4)
			kEye.Position = UDim2.new(0, 16, 0, 7)
			kEye.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
			kEye.BorderSizePixel = 0
			kEye.ZIndex = 23
			kEye.Parent = kHead

			local kScarf = Instance.new("Frame")
			kScarf.Size = UDim2.new(0, 20, 0, 12)
			kScarf.Position = UDim2.new(0, -12, 0, 18)
			kScarf.Rotation = -15
			kScarf.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
			kScarf.BorderSizePixel = 0
			kScarf.ZIndex = 18
			kScarf.Parent = mFrame

			local kTorso = Instance.new("Frame")
			kTorso.Size = UDim2.new(0, 24, 0, 22)
			kTorso.Position = UDim2.new(0, 10, 0, 22)
			kTorso.BackgroundColor3 = Color3.fromRGB(49, 46, 70)
			kTorso.BorderSizePixel = 1
			kTorso.BorderColor3 = Color3.fromRGB(20, 18, 30)
			kTorso.ZIndex = 20
			kTorso.Parent = mFrame

			local kLegL = Instance.new("Frame")
			kLegL.Size = UDim2.new(0, 8, 0, 20)
			kLegL.Position = UDim2.new(0, 11, 0, 44)
			kLegL.BackgroundColor3 = Color3.fromRGB(30, 27, 46)
			kLegL.BorderSizePixel = 0
			kLegL.ZIndex = 19
			kLegL.Parent = mFrame

			local kLegR = Instance.new("Frame")
			kLegR.Size = UDim2.new(0, 8, 0, 20)
			kLegR.Position = UDim2.new(0, 25, 0, 44)
			kLegR.BackgroundColor3 = Color3.fromRGB(24, 21, 38)
			kLegR.BorderSizePixel = 0
			kLegR.ZIndex = 19
			kLegR.Parent = mFrame

			local dagger = Instance.new("Frame")
			dagger.Size = UDim2.new(0, 6, 0, 32)
			dagger.Position = UDim2.new(0, 34, 0, 16)
			dagger.Rotation = 25
			dagger.BackgroundColor3 = Color3.fromRGB(192, 132, 252)
			dagger.BorderSizePixel = 1
			dagger.BorderColor3 = Color3.fromRGB(243, 232, 255)
			dagger.ZIndex = 22
			dagger.Parent = mFrame
		else
			local sSkull = Instance.new("Frame")
			sSkull.Size = UDim2.new(0, 28, 0, 22)
			sSkull.Position = UDim2.new(0, 9, 0, 0)
			sSkull.BackgroundColor3 = Color3.fromRGB(241, 245, 249)
			sSkull.BorderSizePixel = 2
			sSkull.BorderColor3 = Color3.fromRGB(30, 41, 59)
			sSkull.ZIndex = 21
			sSkull.Parent = mFrame
			local sC = Instance.new("UICorner")
			sC.CornerRadius = UDim.new(0, 4)
			sC.Parent = sSkull

			local hornL = Instance.new("Frame")
			hornL.Size = UDim2.new(0, 8, 0, 14)
			hornL.Position = UDim2.new(0, 2, 0, -10)
			hornL.Rotation = -25
			hornL.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
			hornL.BorderSizePixel = 1
			hornL.BorderColor3 = Color3.fromRGB(69, 10, 10)
			hornL.ZIndex = 20
			hornL.Parent = sSkull

			local hornR = Instance.new("Frame")
			hornR.Size = UDim2.new(0, 8, 0, 14)
			hornR.Position = UDim2.new(0, 18, 0, -10)
			hornR.Rotation = 25
			hornR.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
			hornR.BorderSizePixel = 1
			hornR.BorderColor3 = Color3.fromRGB(69, 10, 10)
			hornR.ZIndex = 20
			hornR.Parent = sSkull

			local sEye1 = Instance.new("Frame")
			sEye1.Size = UDim2.new(0, 5, 0, 5)
			sEye1.Position = UDim2.new(0, 6, 0, 8)
			sEye1.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
			sEye1.BorderSizePixel = 0
			sEye1.ZIndex = 22
			sEye1.Parent = sSkull

			local sEye2 = Instance.new("Frame")
			sEye2.Size = UDim2.new(0, 5, 0, 5)
			sEye2.Position = UDim2.new(0, 17, 0, 8)
			sEye2.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
			sEye2.BorderSizePixel = 0
			sEye2.ZIndex = 22
			sEye2.Parent = sSkull

			local sArmor = Instance.new("Frame")
			sArmor.Size = UDim2.new(0, 28, 0, 24)
			sArmor.Position = UDim2.new(0, 9, 0, 22)
			sArmor.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
			sArmor.BorderSizePixel = 1
			sArmor.BorderColor3 = Color3.fromRGB(15, 23, 42)
			sArmor.ZIndex = 20
			sArmor.Parent = mFrame

			local sode = Instance.new("Frame")
			sode.Size = UDim2.new(0, 10, 0, 12)
			sode.Position = UDim2.new(0, -4, 0, 2)
			sode.BackgroundColor3 = Color3.fromRGB(234, 179, 8)
			sode.BorderSizePixel = 1
			sode.BorderColor3 = Color3.fromRGB(113, 63, 18)
			sode.ZIndex = 22
			sode.Parent = sArmor

			local sLegL = Instance.new("Frame")
			sLegL.Size = UDim2.new(0, 7, 0, 20)
			sLegL.Position = UDim2.new(0, 12, 0, 46)
			sLegL.BackgroundColor3 = Color3.fromRGB(226, 232, 240)
			sLegL.BorderSizePixel = 1
			sLegL.BorderColor3 = Color3.fromRGB(51, 65, 85)
			sLegL.ZIndex = 19
			sLegL.Parent = mFrame

			local sLegR = Instance.new("Frame")
			sLegR.Size = UDim2.new(0, 7, 0, 20)
			sLegR.Position = UDim2.new(0, 27, 0, 46)
			sLegR.BackgroundColor3 = Color3.fromRGB(203, 213, 225)
			sLegR.BorderSizePixel = 1
			sLegR.BorderColor3 = Color3.fromRGB(51, 65, 85)
			sLegR.ZIndex = 19
			sLegR.Parent = mFrame

			local nodachi = Instance.new("Frame")
			nodachi.Size = UDim2.new(0, 10, 0, 48)
			nodachi.Position = UDim2.new(0, 36, 0, 8)
			nodachi.Rotation = 18
			nodachi.BackgroundColor3 = Color3.fromRGB(148, 163, 184)
			nodachi.BorderSizePixel = 1
			nodachi.BorderColor3 = Color3.fromRGB(30, 41, 59)
			nodachi.ZIndex = 23
			nodachi.Parent = mFrame
		end
	end
end

-- ========================================================
-- 5. PURE 1:1 MOBILE & KEYBOARD HUD (ZERO TEMPELAN)
-- ========================================================
function Engine2D.BuildPureHUD()
	local hud = Instance.new("Frame")
	hud.Name = "HUD"
	hud.Size = UDim2.new(1, 0, 1, 0)
	hud.BackgroundTransparency = 1
	hud.ZIndex = 50
	hud.Parent = canvas
	CombatTactics.BuildHUD(hud)

	-- 5.1 Top-Left Minimalist Icon-Based HUD (clears Roblox Topbar, razor-sharp grid)
	local topL = Instance.new("Frame")
	topL.Size = UDim2.new(0, 360, 0, 140)
	topL.Position = UDim2.new(0, 16, 0, 72)
	topL.BackgroundTransparency = 1
	topL.Parent = hud

	local menuBtn = createFrame(topL, UDim2.new(0, 36, 0, 36), UDim2.new(0, 0, 0, 0), Color3.fromRGB(14, 20, 36), 0, Color3.fromRGB(70, 92, 138), 2)
	menuBtn.BackgroundTransparency = 0.15
	local menuIcon = Instance.new("TextLabel")
	menuIcon.Size = UDim2.new(1, 0, 1, 0)
	menuIcon.BackgroundTransparency = 1
	menuIcon.Font = Enum.Font.Arcade
	menuIcon.TextSize = 18
	menuIcon.TextColor3 = Color3.fromRGB(235, 242, 255)
	menuIcon.Text = "≡"
	menuIcon.Parent = menuBtn

	local potBtn = createFrame(topL, UDim2.new(0, 36, 0, 36), UDim2.new(0, 0, 0, 42), Color3.fromRGB(14, 20, 36), 0, Color3.fromRGB(220, 70, 85), 2)
	potBtn.BackgroundTransparency = 0.15
	local potImg = Instance.new("ImageLabel")
	potImg.Size = UDim2.new(0, 28, 0, 28)
	potImg.Position = UDim2.new(0, 4, 0, 4)
	potImg.BackgroundTransparency = 1
	potImg.Image = "rbxassetid://122846748126375"
	potImg.ResampleMode = Enum.ResamplerMode.Pixelated
	potImg.ScaleType = Enum.ScaleType.Fit
	potImg.Parent = potBtn

	heartFrames = {}
	for i = 1, 5 do
		local heartBox = Instance.new("Frame")
		heartBox.Size = UDim2.new(0, 22, 0, 20)
		heartBox.Position = UDim2.new(0, 46 + ((i - 1) * 24), 0, 0)
		heartBox.BackgroundTransparency = 1
		heartBox.Parent = topL

		local hLbl = Instance.new("TextLabel")
		hLbl.Size = UDim2.new(1, 0, 1, 0)
		hLbl.BackgroundTransparency = 1
		hLbl.Font = Enum.Font.Arcade
		hLbl.TextSize = 18
		hLbl.TextColor3 = (i <= 4) and Color3.fromRGB(235, 45, 55) or Color3.fromRGB(56, 189, 248)
		hLbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 20)
		hLbl.TextStrokeTransparency = 0
		hLbl.Text = "♥"
		hLbl.Parent = heartBox
		table.insert(heartFrames, hLbl)
	end

	staminaBars = {}
	for i = 1, 4 do
		local bar = createFrame(topL, UDim2.new(0, 26, 0, 6), UDim2.new(0, 46 + ((i - 1) * 29), 0, 24), Color3.fromRGB(225, 55, 65), 0, Color3.fromRGB(25, 12, 18), 1)
		table.insert(staminaBars, bar)
	end

	local coinRow = Instance.new("Frame")
	coinRow.Size = UDim2.new(0, 96, 0, 20)
	coinRow.Position = UDim2.new(0, 46, 0, 52)
	coinRow.BackgroundTransparency = 1
	coinRow.Parent = topL

	local coinIcon = Instance.new("ImageLabel")
	coinIcon.Size = UDim2.new(0, 18, 0, 18)
	coinIcon.Position = UDim2.new(0, 0, 0, 1)
	coinIcon.BackgroundTransparency = 1
	coinIcon.Image = "rbxassetid://83336057907042"
	coinIcon.ResampleMode = Enum.ResamplerMode.Pixelated
	coinIcon.ScaleType = Enum.ScaleType.Fit
	coinIcon.Parent = coinRow

	coinText = Instance.new("TextLabel")
	coinText.Size = UDim2.new(0, 72, 0, 20)
	coinText.Position = UDim2.new(0, 22, 0, 0)
	coinText.BackgroundTransparency = 1
	coinText.Font = Enum.Font.Arcade
	coinText.TextSize = 16
	coinText.TextColor3 = Color3.fromRGB(253, 224, 71)
	coinText.TextStrokeColor3 = Color3.fromRGB(20, 15, 5)
	coinText.TextStrokeTransparency = 0
	coinText.TextXAlignment = Enum.TextXAlignment.Left
	coinText.Text = tostring(p.coins)
	coinText.Parent = coinRow

	hpNumLbl = Instance.new("TextLabel")
	hpNumLbl.Size = UDim2.new(0, 120, 0, 18)
	hpNumLbl.Position = UDim2.new(0, 172, 0, 1)
	hpNumLbl.BackgroundTransparency = 1
	hpNumLbl.Font = Enum.Font.Arcade
	hpNumLbl.TextSize = 13
	hpNumLbl.TextColor3 = Color3.fromRGB(255, 195, 200)
	hpNumLbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 20)
	hpNumLbl.TextStrokeTransparency = 0
	hpNumLbl.TextXAlignment = Enum.TextXAlignment.Left
	hpNumLbl.Text = string.format("%d/%d HP", p.hp, p.maxHp)
	hpNumLbl.Parent = topL

	zoneBadgeLbl = Instance.new("TextLabel")
	zoneBadgeLbl.Size = UDim2.new(0, 170, 0, 18)
	zoneBadgeLbl.Position = UDim2.new(0, 138, 0, 53)
	zoneBadgeLbl.BackgroundTransparency = 1
	zoneBadgeLbl.Font = Enum.Font.Arcade
	zoneBadgeLbl.TextSize = 11
	zoneBadgeLbl.TextColor3 = Color3.fromRGB(167, 243, 208)
	zoneBadgeLbl.TextStrokeTransparency = 0
	zoneBadgeLbl.TextXAlignment = Enum.TextXAlignment.Left
	zoneBadgeLbl.Text = "VILLAGE (SAFE ZONE)"
	zoneBadgeLbl.Parent = topL

	-- Skill Tree Icon Button (40x40 in Icon Dock)
	local stBtn = createFrame(topL, UDim2.new(0, 40, 0, 40), UDim2.new(0, 46, 0, 82), Color3.fromRGB(14, 20, 36), 0, Color3.fromRGB(56, 189, 248), 2)
	stBtn.BackgroundTransparency = 0.15
	local stImg = Instance.new("ImageLabel")
	stImg.Size = UDim2.new(0, 32, 0, 32)
	stImg.Position = UDim2.new(0, 4, 0, 4)
	stImg.BackgroundTransparency = 1
	stImg.Image = "rbxassetid://117070491004460"
	stImg.ResampleMode = Enum.ResamplerMode.Pixelated
	stImg.ScaleType = Enum.ScaleType.Fit
	stImg.Parent = stBtn

	local kTag = Instance.new("TextLabel")
	kTag.Size = UDim2.new(0, 16, 0, 12)
	kTag.Position = UDim2.new(0, 1, 1, -13)
	kTag.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	kTag.BackgroundTransparency = 0.2
	kTag.BorderSizePixel = 0
	kTag.Font = Enum.Font.Arcade
	kTag.TextSize = 9
	kTag.TextColor3 = Color3.fromRGB(224, 242, 254)
	kTag.Text = "K"
	kTag.Parent = stBtn

	spBadgeLbl = Instance.new("TextLabel")
	spBadgeLbl.Size = UDim2.new(0, 18, 0, 14)
	spBadgeLbl.Position = UDim2.new(1, -14, 0, -4)
	spBadgeLbl.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	spBadgeLbl.BorderSizePixel = 1
	spBadgeLbl.BorderColor3 = Color3.fromRGB(10, 14, 24)
	spBadgeLbl.Font = Enum.Font.Arcade
	spBadgeLbl.TextSize = 10
	spBadgeLbl.TextColor3 = Color3.fromRGB(10, 14, 24)
	spBadgeLbl.Text = "0"
	spBadgeLbl.Parent = stBtn
	stBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Engine2D.ToggleSkillTree()
		end
	end)

	-- 5.2 Top-Right Minimap
	local topR = Instance.new("Frame")
	topR.Size = UDim2.new(0, 240, 0, 110)
	topR.Position = UDim2.new(1, -260, 0, 20)
	topR.BackgroundTransparency = 1
	topR.Parent = hud

	local mapBox = createFrame(topR, UDim2.new(0, 140, 0, 68), UDim2.new(0, 0, 0, 0), Color3.fromRGB(11, 16, 29), 0, Color3.fromRGB(59, 77, 116), 2)
	createFrame(mapBox, UDim2.new(0, 26, 0, 18), UDim2.new(0, 14, 0, 25), Color3.fromRGB(40, 48, 72), 0)
	createFrame(mapBox, UDim2.new(0, 32, 0, 24), UDim2.new(0, 48, 0, 22), Color3.fromRGB(56, 189, 248), 0, Color3.fromRGB(200, 245, 255), 1)
	local r3 = createFrame(mapBox, UDim2.new(0, 30, 0, 18), UDim2.new(0, 90, 0, 25), Color3.fromRGB(55, 22, 32), 0, Color3.fromRGB(239, 68, 68), 1)

	local bIcon = Instance.new("TextLabel")
	bIcon.Size = UDim2.new(1, 0, 1, 0)
	bIcon.BackgroundTransparency = 1
	bIcon.Font = Enum.Font.Arcade
	bIcon.TextSize = 10
	bIcon.TextColor3 = Color3.fromRGB(255, 110, 125)
	bIcon.Text = "BOSS"
	bIcon.Parent = r3

	local pauseBtn = createFrame(topR, UDim2.new(0, 36, 0, 36), UDim2.new(1, -40, 0, 0), Color3.fromRGB(11, 16, 29), 0, Color3.fromRGB(59, 77, 116), 2)
	local pauseIcon = Instance.new("TextLabel")
	pauseIcon.Size = UDim2.new(1, 0, 1, 0)
	pauseIcon.BackgroundTransparency = 1
	pauseIcon.Font = Enum.Font.Arcade
	pauseIcon.TextSize = 16
	pauseIcon.TextColor3 = Color3.fromRGB(235, 242, 255)
	pauseIcon.Text = "||"
	pauseIcon.Parent = pauseBtn

	local cheatBtn = createFrame(topR, UDim2.new(0, 96, 0, 24), UDim2.new(1, -96, 0, 76), Color3.fromRGB(22, 16, 36), 0, Color3.fromRGB(250, 204, 21), 2)
	local cheatBtnLbl = Instance.new("TextLabel")
	cheatBtnLbl.Size = UDim2.new(1, 0, 1, 0)
	cheatBtnLbl.BackgroundTransparency = 1
	cheatBtnLbl.Font = Enum.Font.Arcade
	cheatBtnLbl.TextSize = 11
	cheatBtnLbl.TextColor3 = Color3.fromRGB(253, 224, 71)
	cheatBtnLbl.Text = "[F2] CHEAT"
	cheatBtnLbl.Parent = cheatBtn
	cheatBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Engine2D.ToggleCheatMenu()
		end
	end)

	local killRow = Instance.new("Frame")
	killRow.Size = UDim2.new(0, 100, 0, 24)
	killRow.Position = UDim2.new(1, -100, 0, 46)
	killRow.BackgroundTransparency = 1
	killRow.Parent = topR

	local skullIcon = Instance.new("ImageLabel")
	skullIcon.Size = UDim2.new(0, 22, 0, 22)
	skullIcon.BackgroundTransparency = 1
	skullIcon.Image = "rbxassetid://95413891643354"
	skullIcon.ResampleMode = Enum.ResamplerMode.Pixelated
	skullIcon.ScaleType = Enum.ScaleType.Fit
	skullIcon.Parent = killRow

	killText = Instance.new("TextLabel")
	killText.Size = UDim2.new(0, 70, 0, 22)
	killText.Position = UDim2.new(0, 24, 0, 0)
	killText.BackgroundTransparency = 1
	killText.Font = Enum.Font.Arcade
	killText.TextSize = 18
	killText.TextColor3 = Color3.fromRGB(240, 240, 245)
	killText.TextStrokeColor3 = Color3.fromRGB(15, 15, 20)
	killText.TextStrokeTransparency = 0
	killText.TextXAlignment = Enum.TextXAlignment.Left
	killText.Text = tostring(p.kills)
	killText.Parent = killRow

	-- 5.3 Bottom Level & EXP Bar
	local botC = Instance.new("Frame")
	botC.Size = UDim2.new(0, 360, 0, 34)
	botC.Position = UDim2.new(0.5, -180, 1, -44)
	botC.BackgroundTransparency = 1
	botC.Parent = hud

	lvlHudLbl = Instance.new("TextLabel")
	lvlHudLbl.Size = UDim2.new(0, 62, 0, 22)
	lvlHudLbl.Position = UDim2.new(0, -6, 0, 4)
	lvlHudLbl.BackgroundTransparency = 1
	lvlHudLbl.Font = Enum.Font.Arcade
	lvlHudLbl.TextSize = 18
	lvlHudLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lvlHudLbl.TextStrokeColor3 = Color3.fromRGB(10, 10, 15)
	lvlHudLbl.TextStrokeTransparency = 0
	lvlHudLbl.Text = "Lv " .. tostring(p.level)
	lvlHudLbl.Parent = botC

	local expBarBg = createFrame(botC, UDim2.new(0, 290, 0, 14), UDim2.new(0, 60, 0, 8), Color3.fromRGB(14, 18, 30), 0, Color3.fromRGB(202, 138, 4), 1)
	expFill = createFrame(expBarBg, UDim2.new(p.exp / p.maxExp, 0, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(234, 179, 8), 0)

	expText = Instance.new("TextLabel")
	expText.Size = UDim2.new(1, 0, 1, 0)
	expText.BackgroundTransparency = 1
	expText.Font = Enum.Font.Arcade
	expText.TextSize = 11
	expText.TextColor3 = Color3.fromRGB(255, 255, 255)
	expText.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	expText.TextStrokeTransparency = 0
	expText.Text = string.format("%d / %d", p.exp, p.maxExp)
	expText.Parent = expBarBg

	-- 5.4 Retro 4-Way Cross D-Pad
	local dpad = Instance.new("Frame")
	dpad.Name = "DPad"
	dpad.Size = UDim2.new(0, 150, 0, 150)
	dpad.Position = UDim2.new(0, 40, 1, -190)
	dpad.BackgroundTransparency = 1
	dpad.Parent = hud

	local function makeDpadBtn(pos, arrowText, dirX)
		local btn = createFrame(dpad, UDim2.new(0, 48, 0, 48), pos, Color3.fromRGB(35, 34, 45), 10, Color3.fromRGB(65, 62, 80), 2)
		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.new(1, 0, 1, 0)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.FredokaOne
		arrow.TextSize = 22
		arrow.TextColor3 = Color3.fromRGB(235, 235, 245)
		arrow.Text = arrowText
		arrow.Parent = btn

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				btn.BackgroundColor3 = Color3.fromRGB(75, 72, 95)
				if dirX then p.dpadX = dirX end
				if arrowText == "▲" then Engine2D.ExecuteJump() end
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				btn.BackgroundColor3 = Color3.fromRGB(35, 34, 45)
				if dirX and p.dpadX == dirX then p.dpadX = 0 end
			end
		end)
		return btn
	end

	makeDpadBtn(UDim2.new(0, 51, 0, 0), "▲", nil)
	makeDpadBtn(UDim2.new(0, 0, 0, 51), "◀", -1)
	makeDpadBtn(UDim2.new(0, 102, 0, 51), "▶", 1)
	makeDpadBtn(UDim2.new(0, 51, 0, 102), "▼", nil)

	createFrame(dpad, UDim2.new(0, 36, 0, 36), UDim2.new(0, 57, 0, 57), Color3.fromRGB(28, 27, 36), 6)

	-- 5.5 Action Buttons
	local actionArea = Instance.new("Frame")
	actionArea.Name = "ActionArea"
	actionArea.Size = UDim2.new(0, 220, 0, 220)
	actionArea.Position = UDim2.new(1, -240, 1, -240)
	actionArea.BackgroundTransparency = 1
	actionArea.Parent = hud

	local function makeActionBtn(size, pos, iconText, subLabel, callback)
		local btn = createFrame(actionArea, size, pos, Color3.fromRGB(32, 34, 46), size.X.Offset / 2, Color3.fromRGB(80, 85, 110), 2)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0.75, 0)
		lbl.Position = UDim2.new(0, 0, 0, 2)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextSize = (size.X.Offset > 65) and 34 or 24
		lbl.TextColor3 = Color3.fromRGB(245, 245, 255)
		lbl.Text = iconText
		lbl.Parent = btn

		if subLabel then
			local keyLbl = Instance.new("TextLabel")
			keyLbl.Size = UDim2.new(1, 0, 0, 14)
			keyLbl.Position = UDim2.new(0, 0, 1, -16)
			keyLbl.BackgroundTransparency = 1
			keyLbl.Font = Enum.Font.Arcade
			keyLbl.TextSize = 11
			keyLbl.TextColor3 = Color3.fromRGB(160, 170, 190)
			keyLbl.Text = subLabel
			keyLbl.Parent = btn
		end

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				btn.BackgroundColor3 = Color3.fromRGB(80, 180, 255)
				callback()
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				btn.BackgroundColor3 = Color3.fromRGB(32, 34, 46)
			end
		end)
		return btn
	end

	makeActionBtn(UDim2.new(0, 78, 0, 78), UDim2.new(0, 115, 0, 115), "⚔", "[F/Click]", function()
		Engine2D.ExecuteSlash()
	end)

	makeActionBtn(UDim2.new(0, 56, 0, 56), UDim2.new(0, 35, 0, 130), "»", "[Shift]", function()
		Engine2D.ExecuteDash()
	end)

	makeActionBtn(UDim2.new(0, 56, 0, 56), UDim2.new(0, 125, 0, 42), "▲", "[Space]", function()
		Engine2D.ExecuteJump()
	end)

	parryBtnFrame = makeActionBtn(UDim2.new(0, 54, 0, 54), UDim2.new(0, 50, 0, 55), "🛡", "[Q] PARRY", function()
		Engine2D.ExecuteParry()
	end)
	parryBtnFrame.Visible = false

	ultBtnFrame = makeActionBtn(UDim2.new(0, 54, 0, 54), UDim2.new(0, -16, 0, 75), "★", "[U] ULT", function()
		Engine2D.ExecuteUltimate()
	end)
	ultBtnFrame.Visible = false

	Engine2D.BuildSkillTreeUI(hud)
	Engine2D.BuildStatusAndDialogsUI(hud)
	Engine2D.BuildCheatMenuUI(hud)
end

-- ========================================================
-- 6. CONTROLS & FAST HACK-AND-SLASH COMBAT
-- ========================================================
function Engine2D.BindControls()
	UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if CombatTactics.IsDraftOpen() then
			if input.KeyCode == Enum.KeyCode.One then CombatTactics.TryPickDraftKey(1)
			elseif input.KeyCode == Enum.KeyCode.Two then CombatTactics.TryPickDraftKey(2)
			elseif input.KeyCode == Enum.KeyCode.Three then CombatTactics.TryPickDraftKey(3) end
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
			Engine2D.ExecuteJump()
		elseif input.KeyCode == Enum.KeyCode.K then
			Engine2D.ToggleSkillTree()
		elseif input.KeyCode == Enum.KeyCode.C then
			Engine2D.ToggleStatusMenu()
		elseif input.KeyCode == Enum.KeyCode.F2 then
			Engine2D.ToggleCheatMenu()
		elseif p.isPaused then
			return
		elseif input.KeyCode == Enum.KeyCode.E then
			if p.zone == "village" and nearestInteractable then
				nearestInteractable.action()
			end
		elseif input.KeyCode == Enum.KeyCode.U then
			Engine2D.ExecuteUltimate()
			return
		elseif input.KeyCode == Enum.KeyCode.LeftShift then
			Engine2D.ExecuteDash()
		elseif input.KeyCode == Enum.KeyCode.Q then
			Engine2D.ExecuteParry()
		elseif input.KeyCode == Enum.KeyCode.P then
			CombatTactics.TogglePowerMenu()
		elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.R or input.KeyCode.J or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Engine2D.ExecuteSlash()
		end
	end)
end

function Engine2D.ExecuteJump()
	if p.jumpsLeft > 0 then
		p.vy = JUMP_FORCE
		p.grounded = false
		p.jumpsLeft -= 1
		anim.landDip = -4
	end
end

function Engine2D.ExecuteDash()
	if p.stamina <= 0 or p.isDashing or p.isPaused then return end
	-- BBEE Dash-Cancel: instantly cancel attack recovery into dash
	if anim.isAttacking then
		anim.isAttacking = false
		p.lungeVx = 0
	end
	p.stamina -= 1
	p.isDashing = true
	p.dashTimer = tick()
	anim.targetTilt = p.facing * 16

	-- BBEE Perfect Evade & Frost Tactic
	if p.zone == "dungeon" and world then
		local perfect = false
		for _, m in ipairs(mobs) do
			if m.isAlive then
				local dist = math.abs((m.x + m.w * 0.5) - (p.x + p.w * 0.5))
				if dist < 96 and (m.atkWindup and m.atkWindup > 0 or dist < 68) then
					perfect = true
				end
				if CombatTactics.Has("frost_burst") > 0 and dist < 130 then
					m.chillTimer = 2.5
					Engine2D.DamageMob(m, 9000 * CombatTactics.Has("frost_burst"))
				end
				if CombatTactics.Has("shadow_dash") > 0 and dist < 120 then
					Engine2D.DamageMob(m, 11500 * CombatTactics.Has("shadow_dash"))
				end
				if CombatTactics.Has("burn_nova") > 0 and dist < 115 then
					m.burnTimer = 2.4
					Engine2D.DamageMob(m, 8500 * CombatTactics.Has("burn_nova"))
				end
			end
		end
		if CombatTactics.Has("frost_burst") > 0 then
			CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 46, Color3.fromRGB(103, 232, 249), 150)
		end
		if CombatTactics.Has("shadow_dash") > 0 then
			spawnAnimeAfterimage(p.x, p.y, Color3.fromRGB(168, 85, 247))
			CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 46, Color3.fromRGB(168, 85, 247), 130)
		end
		if CombatTactics.Has("burn_nova") > 0 then
			CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 46, Color3.fromRGB(249, 115, 22), 140)
		end
		if perfect then
			p.invulnTimer = math.max(p.invulnTimer, 0.55)
			anim.hitStopTimer = 0.03
			CombatTactics.AddMP(25, world, p.x, p.y)
			if CombatTactics.HasSynergy("ENERGY") then
				p.hp = math.min(p.maxHp, p.hp + 15)
				p.stamina = math.min(p.maxStamina, p.stamina + 1)
				updateHealthHUD()
			end
			CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 46, Color3.fromRGB(56, 189, 248), 140)
			CombatTactics.SpawnFloatingText(world, p.x + 48, p.y - 12, "PERFECT EVADE! +25 MP", Color3.fromRGB(103, 232, 249))
		end
	end

	for i, bar in ipairs(staminaBars) do
		bar.BackgroundColor3 = (i <= p.stamina) and Color3.fromRGB(215, 45, 50) or Color3.fromRGB(50, 20, 25)
	end

	-- True Pixel-Art Silhouette Afterimage Clones
	for g = 1, 3 do
		task.delay(g * 0.03, function()
			if not playerFrame then return end
			local active = anim.activeFrame
			if not active or not active:IsA("ImageLabel") then return end
			local ghost = active:Clone()
			ghost.Size = UDim2.new(0, 96, 0, 96)
			ghost.Position = UDim2.new(0, p.x, 0, p.y + 5)
			ghost.Visible = true
			ghost.ImageColor3 = (skills.crimson.t3 > 0) and Color3.fromRGB(248, 60, 80) or Color3.fromRGB(56, 189, 248)
			ghost.ImageTransparency = 0.35
			ghost.ZIndex = 18
			ghost.Parent = world
			TweenService:Create(ghost, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				ImageTransparency = 1
			}):Play()
			Debris:AddItem(ghost, 0.19)
		end)
	end

	local dashRegen = (skills.vanguard.t1 > 0) and (0.75 - skills.vanguard.t1 * 0.14) or 0.75
	task.delay(dashRegen, function()
		if p.stamina < p.maxStamina then
			p.stamina += 1
			for i, bar in ipairs(staminaBars) do
				bar.BackgroundColor3 = (i <= p.stamina) and Color3.fromRGB(215, 45, 50) or Color3.fromRGB(50, 20, 25)
			end
		end
	end)
end


local function getBranchPoints(branch: string): number
	local b = (skills :: any)[branch]
	return b.t1 + b.t2 + b.t3
end

local function getOtherBranchPoints(branch: string): number
	local total = 0
	for k, _ in pairs(skills) do
		if k ~= branch then
			total += getBranchPoints(k)
		end
	end
	return total
end

local function updateHealthHUD()
	local ratio = math.clamp(p.hp / math.max(1, p.maxHp), 0, 1)
	local litHearts = math.ceil(ratio * 4)
	for i, hf in ipairs(heartFrames) do
		if i <= 4 then
			(hf :: TextLabel).TextColor3 = (i <= litHearts) and Color3.fromRGB(235, 45, 55) or Color3.fromRGB(55, 25, 30)
		end
	end
	if hpNumLbl then
		hpNumLbl.Text = string.format("%d/%d HP", math.floor(p.hp), math.floor(p.maxHp))
	end
end

local function updateXPHUD()
	if lvlHudLbl then
		lvlHudLbl.Text = (p.level >= p.maxLevel) and "Lv MAX" or ("Lv " .. tostring(p.level))
	end
	if expFill then
		local r = (p.level >= p.maxLevel) and 1 or math.clamp(p.exp / math.max(1, p.maxExp), 0, 1)
		expFill.Size = UDim2.new(r, 0, 1, 0)
	end
	if expText then
		expText.Text = (p.level >= p.maxLevel) and "MAX LEVEL (7/7)" or string.format("%d / %d XP", p.exp, p.maxExp)
	end
	if spBadgeLbl then
		spBadgeLbl.Text = tostring(p.sp)
		spBadgeLbl.BackgroundColor3 = (p.sp > 0) and Color3.fromRGB(253, 224, 71) or Color3.fromRGB(56, 189, 248)
	end
end

local function getFocusBranch(): string?
	local v = getBranchPoints("vanguard")
	local t = getBranchPoints("templar")
	local c = getBranchPoints("crimson")
	if v > 0 then return "vanguard" end
	if t > 0 then return "templar" end
	if c > 0 then return "crimson" end
	return nil
end

local function applyEvolutionSprite(classKey: string)
	local slot = (EVOLUTION_SPRITE_SLOTS :: any)[classKey] or EVOLUTION_SPRITE_SLOTS.Knight
	p.classId = classKey
	p.className = slot.title
	for _, b in ipairs(armorWPixels) do b.BackgroundColor3 = slot.W end
	for _, b in ipairs(armorSPixels) do b.BackgroundColor3 = slot.S end
	for _, b in ipairs(capeCPixels) do b.BackgroundColor3 = slot.C end
	local vCol = (skills.crimson.t3 > 0) and Color3.fromRGB(248, 45, 70) or slot.V
	local evoAst = (EVOLUTION_ASSETS :: any)[classKey]
	if evoAst then
		for i = 1, 4 do
			if evoIdleRight[i] and evoAst.idleR[i] then evoIdleRight[i].Image = evoAst.idleR[i] end
			if evoIdleLeft[i] and evoAst.idleL[i] then evoIdleLeft[i].Image = evoAst.idleL[i] end
			if evoRunRight[i] and evoAst.runR[i] then evoRunRight[i].Image = evoAst.runR[i] end
			if evoRunLeft[i] and evoAst.runL[i] then evoRunLeft[i].Image = evoAst.runL[i] end
		end
		for i = 1, 6 do
			if evoAtkRight[i] and evoAst.atkR[i] then evoAtkRight[i].Image = evoAst.atkR[i] end
			if evoAtkLeft[i] and evoAst.atkL[i] then evoAtkLeft[i].Image = evoAst.atkL[i] end
		end
		for c = 1, 4 do
			local rArr = evoAst["combo" .. c .. "R"]
			local lArr = evoAst["combo" .. c .. "L"]
			if rArr and lArr then
				for i = 1, 4 do
					if evoComboRight[c][i] and rArr[i] then evoComboRight[c][i].Image = rArr[i] end
					if evoComboLeft[c][i] and lArr[i] then evoComboLeft[c][i].Image = lArr[i] end
				end
			end
		end
		for i = 1, 2 do
			if evoJumpRight[i] and evoAst.jumpR[i] then evoJumpRight[i].Image = evoAst.jumpR[i] end
			if evoJumpLeft[i] and evoAst.jumpL[i] then evoJumpLeft[i].Image = evoAst.jumpL[i] end
			if evoEvadeRight[i] and evoAst.evadeR[i] then evoEvadeRight[i].Image = evoAst.evadeR[i] end
			if evoEvadeLeft[i] and evoAst.evadeL[i] then evoEvadeLeft[i].Image = evoAst.evadeL[i] end
		end
		if playerWeaponImg and evoAst.weapon then
			playerWeaponImg.Image = evoAst.weapon
		end
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(allKnightImgs)
			end)
		end)
	elseif playerWeaponImg then
		playerWeaponImg.Image = EQUIPPED_WEAPON_IMAGE
	end
	if playerWeaponImg then
		if classKey == "CrimsonLord" then
			playerWeaponImg.Size = UDim2.new(0, 54, 0, 54)
			playerWeaponImg.AnchorPoint = Vector2.new(0.5, 0.5)
			playerWeaponImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
		elseif classKey ~= "Knight" then
			playerWeaponImg.Size = UDim2.new(0, 40, 0, 40)
			playerWeaponImg.AnchorPoint = Vector2.new(0.5, 0.5)
			playerWeaponImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
		else
			playerWeaponImg.Size = UDim2.new(0, 50, 0, 50)
			playerWeaponImg.AnchorPoint = Vector2.new(0.5, 0.5)
			playerWeaponImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
		end
	end
	if playerShieldFrame then
		playerShieldFrame.Visible = (classKey == "GrandTemplar")
	end
end

local CLASS_STAT_PROFILES = {
	Knight = { STR = {5, 1}, VIT = {5, 1}, AGI = {5, 1}, ARC = {5, 1}, atkBase = 0.28, atkMin = 0.18, role = "Balanced" },
	AstralVanguard = { STR = {6, 2}, VIT = {5, 1}, AGI = {8, 3}, ARC = {5, 1}, atkBase = 0.25, atkMin = 0.18, role = "Speed & Crit" },
	GrandTemplar = { STR = {5, 1}, VIT = {9, 3}, AGI = {4, 1}, ARC = {6, 2}, atkBase = 0.30, atkMin = 0.20, role = "Tank & Holy" },
	CrimsonLord = { STR = {9, 3}, VIT = {5, 1}, AGI = {5, 1}, ARC = {7, 2}, atkBase = 0.38, atkMin = 0.26, role = "Heavy Burst" },
}

local function applySkillStats()
	-- Fixed Automatic Stat Scaling per Evolution Class (no manual customization)
	local prof = (CLASS_STAT_PROFILES :: any)[p.classId] or CLASS_STAT_PROFILES.Knight
	local lv = math.max(0, p.level - 1)
	p.stats.STR = prof.STR[1] + lv * prof.STR[2]
	p.stats.VIT = prof.VIT[1] + lv * prof.VIT[2]
	p.stats.AGI = prof.AGI[1] + lv * prof.AGI[2]
	p.stats.ARC = prof.ARC[1] + lv * prof.ARC[2]
	p.statPoints = 0

	-- Derive combat stats from class-scaled STR, VIT, AGI, ARC + Skill Tree
	p.physAtk = math.floor(100 * (1 + (p.stats.STR - 5) * 0.06))
	p.skillDmgMult = 1 + (p.stats.ARC - 5) * 0.08
	p.critRate = math.clamp(0.10 + (p.stats.AGI - 5) * 0.015, 0.05, 0.75)
	p.attackCooldown = math.max(prof.atkMin, (prof.atkBase - (p.stats.AGI - 5) * 0.0025) * (1 - skills.vanguard.t1 * 0.08))
	p.dashCooldown = math.max(0.28, 0.75 - (p.stats.AGI - 5) * 0.014 - (skills.vanguard.t1 * 0.12))

	local vitBonus = (p.stats.VIT - 5) * 14
	local newMax = math.floor((p.baseMaxHp + vitBonus) * (1 + skills.templar.t1 * 0.125))
	if newMax > p.maxHp then
		p.hp = math.min(newMax, p.hp + (newMax - p.maxHp))
	end
	p.maxHp = newMax
	if parryBtnFrame then
		parryBtnFrame.Visible = (skills.templar.t2 > 0)
	end
	if ultBtnFrame then
		local evolved = (p.classId == "AstralVanguard" or p.classId == "GrandTemplar" or p.classId == "CrimsonLord")
		ultBtnFrame.Visible = (p.level >= 10 and evolved)
	end

	applyEvolutionSprite(p.classId)
	updateHealthHUD()
	updateXPHUD()
	if refreshStatusUI then refreshStatusUI() end
end

function Engine2D.ToggleCheatMenu()
	if not cheatOverlay then return end
	if skillTreeOverlay then skillTreeOverlay.Visible = false end
	if statusOverlay then statusOverlay.Visible = false end
	if gateDialogOverlay then gateDialogOverlay.Visible = false end
	p.isPaused = not cheatOverlay.Visible
	cheatOverlay.Visible = p.isPaused
	if p.isPaused then
		p.dpadX = 0
		if refreshCheatUI then refreshCheatUI() end
	end
end

function Engine2D.BuildCheatMenuUI(hud: Frame)
	cheatOverlay = Instance.new("Frame")
	cheatOverlay.Name = "CheatMenuOverlay"
	cheatOverlay.Size = UDim2.new(1, 0, 1, 0)
	cheatOverlay.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	cheatOverlay.BackgroundTransparency = 0.25
	cheatOverlay.Visible = false
	cheatOverlay.ZIndex = 65
	cheatOverlay.Parent = hud

	local panel = createFrame(cheatOverlay, UDim2.new(0, 480, 0, 340), UDim2.new(0.5, -240, 0.5, -170), Color3.fromRGB(11, 16, 29), 0, Color3.fromRGB(202, 138, 4), 2)
	panel.ZIndex = 66

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -110, 0, 28)
	titleLbl.Position = UDim2.new(0, 16, 0, 12)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Arcade
	titleLbl.TextSize = 18
	titleLbl.TextColor3 = Color3.fromRGB(253, 224, 71)
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = "DEV / CHEAT MENU [F2]"
	titleLbl.ZIndex = 67
	titleLbl.Parent = panel

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 92, 0, 28)
	closeBtn.Position = UDim2.new(1, -106, 0, 12)
	closeBtn.BackgroundColor3 = Color3.fromRGB(45, 18, 28)
	closeBtn.BorderSizePixel = 2
	closeBtn.BorderColor3 = Color3.fromRGB(244, 63, 94)
	closeBtn.Font = Enum.Font.Arcade
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = Color3.fromRGB(255, 220, 225)
	closeBtn.Text = "[F2] CLOSE"
	closeBtn.ZIndex = 67
	closeBtn.Parent = panel
	closeBtn.MouseButton1Click:Connect(function()
		Engine2D.ToggleCheatMenu()
	end)

	local infoLbl = Instance.new("TextLabel")
	infoLbl.Size = UDim2.new(1, -32, 0, 20)
	infoLbl.Position = UDim2.new(0, 16, 0, 44)
	infoLbl.BackgroundTransparency = 1
	infoLbl.Font = Enum.Font.Arcade
	infoLbl.TextSize = 11
	infoLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	infoLbl.TextXAlignment = Enum.TextXAlignment.Left
	infoLbl.Text = "Menu khusus testing: Max Level, Immortal, Reset Class, dll"
	infoLbl.ZIndex = 67
	infoLbl.Parent = panel

	local godBtn: TextButton
	local ohkBtn: TextButton
	local zoneBtn: TextButton

	local function makeCheatBtn(idx: number, col: Color3, text: string, onClick: () -> ())
		local c = (idx - 1) % 2
		local r = math.floor((idx - 1) / 2)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 214, 0, 46)
		b.Position = UDim2.new(0, 18 + c * 230, 0, 78 + r * 58)
		b.BackgroundColor3 = Color3.fromRGB(24, 30, 48)
		b.BorderSizePixel = 2
		b.BorderColor3 = col
		b.Font = Enum.Font.Arcade
		b.TextSize = 12
		b.TextColor3 = Color3.fromRGB(240, 245, 255)
		b.Text = text
		b.TextWrapped = true
		b.ZIndex = 67
		b.Parent = panel
		b.MouseButton1Click:Connect(function()
			onClick()
			if refreshCheatUI then refreshCheatUI() end
		end)
		return b
	end

	godBtn = makeCheatBtn(1, Color3.fromRGB(16, 185, 129), "IMMORTAL: OFF", function()
		p.godMode = not p.godMode
		if p.godMode then
			p.hp = p.maxHp
			updateHealthHUD()
		end
	end)

	ohkBtn = makeCheatBtn(2, Color3.fromRGB(244, 63, 94), "1-HIT KILL: OFF", function()
		p.oneHitKill = not p.oneHitKill
	end)

	makeCheatBtn(3, Color3.fromRGB(250, 204, 21), "LEVEL MAX (LV 20 + 20 SP)", function()
		p.level = p.maxLevel
		p.exp = p.maxExp
		p.sp += 20
		p.statPoints += 20
		p.hp = p.maxHp
		applySkillStats()
		if refreshSkillTreeUI then refreshSkillTreeUI() end
	end)

	makeCheatBtn(4, Color3.fromRGB(56, 189, 248), "+10 SKILL POINT (SP)", function()
		p.sp += 10
		updateXPHUD()
		if refreshSkillTreeUI then refreshSkillTreeUI() end
	end)

	makeCheatBtn(5, Color3.fromRGB(168, 85, 247), "RESET SKILL & CLASS", function()
		local spent = skills.vanguard.t1 + skills.vanguard.t2 + skills.vanguard.t3
			+ skills.templar.t1 + skills.templar.t2 + skills.templar.t3
			+ skills.crimson.t1 + skills.crimson.t2 + skills.crimson.t3
		skills.vanguard = { t1 = 0, t2 = 0, t3 = 0 }
		skills.templar = { t1 = 0, t2 = 0, t3 = 0 }
		skills.crimson = { t1 = 0, t2 = 0, t3 = 0 }
		p.sp += spent
		p.classId = "Knight"
		applySkillStats()
		if refreshSkillTreeUI then refreshSkillTreeUI() end
	end)

	makeCheatBtn(6, Color3.fromRGB(52, 211, 153), "FULL HP & MP", function()
		p.hp = p.maxHp
		updateHealthHUD()
		CombatTactics.AddMP(100, world, p.x, p.y)
	end)

	makeCheatBtn(7, Color3.fromRGB(251, 191, 36), "+10,000 GOLD", function()
		p.coins += 10000
		if coinText then coinText.Text = tostring(p.coins) end
	end)

	zoneBtn = makeCheatBtn(8, Color3.fromRGB(96, 165, 250), "ENTER DUNGEON", function()
		Engine2D.ToggleCheatMenu()
		if p.zone == "village" then
			Engine2D.EnterDungeon()
		else
			Engine2D.ReturnToVillage()
		end
	end)

	refreshCheatUI = function()
		godBtn.Text = p.godMode and "IMMORTAL: ON" or "IMMORTAL: OFF"
		godBtn.BackgroundColor3 = p.godMode and Color3.fromRGB(16, 65, 48) or Color3.fromRGB(24, 30, 48)
		ohkBtn.Text = p.oneHitKill and "1-HIT KILL: ON" or "1-HIT KILL: OFF"
		ohkBtn.BackgroundColor3 = p.oneHitKill and Color3.fromRGB(70, 20, 32) or Color3.fromRGB(24, 30, 48)
		zoneBtn.Text = (p.zone == "village") and "ENTER DUNGEON" or "RETURN TO VILLAGE"
	end
end

function Engine2D.ToggleSkillTree()
	if not skillTreeOverlay then return end
	p.isPaused = not skillTreeOverlay.Visible
	skillTreeOverlay.Visible = p.isPaused
	if p.isPaused then
		p.dpadX = 0
		if refreshSkillTreeUI then refreshSkillTreeUI() end
	end
end

local function makePixelPadlock(parent: Instance)
	local lock = Instance.new("Frame")
	lock.Name = "RedPadlock"
	lock.Size = UDim2.new(0, 22, 0, 24)
	lock.Position = UDim2.new(1, -30, 0, 8)
	lock.BackgroundTransparency = 1
	lock.ZIndex = 65
	lock.Parent = parent

	local shackleTop = Instance.new("Frame")
	shackleTop.Size = UDim2.new(0, 12, 0, 4)
	shackleTop.Position = UDim2.new(0, 5, 0, 0)
	shackleTop.BackgroundColor3 = Color3.fromRGB(248, 60, 80)
	shackleTop.BorderSizePixel = 0
	shackleTop.ZIndex = 65
	shackleTop.Parent = lock

	local shackleL = Instance.new("Frame")
	shackleL.Size = UDim2.new(0, 3, 0, 7)
	shackleL.Position = UDim2.new(0, 4, 0, 3)
	shackleL.BackgroundColor3 = Color3.fromRGB(248, 60, 80)
	shackleL.BorderSizePixel = 0
	shackleL.ZIndex = 65
	shackleL.Parent = lock

	local shackleR = Instance.new("Frame")
	shackleR.Size = UDim2.new(0, 3, 0, 7)
	shackleR.Position = UDim2.new(0, 15, 0, 3)
	shackleR.BackgroundColor3 = Color3.fromRGB(248, 60, 80)
	shackleR.BorderSizePixel = 0
	shackleR.ZIndex = 65
	shackleR.Parent = lock

	local body = Instance.new("Frame")
	body.Size = UDim2.new(0, 18, 0, 13)
	body.Position = UDim2.new(0, 2, 0, 10)
	body.BackgroundColor3 = Color3.fromRGB(220, 38, 60)
	body.BorderSizePixel = 2
	body.BorderColor3 = Color3.fromRGB(255, 180, 190)
	body.ZIndex = 65
	body.Parent = lock

	local keyhole = Instance.new("Frame")
	keyhole.Size = UDim2.new(0, 4, 0, 5)
	keyhole.Position = UDim2.new(0, 7, 0, 4)
	keyhole.BackgroundColor3 = Color3.fromRGB(20, 12, 18)
	keyhole.BorderSizePixel = 0
	keyhole.ZIndex = 66
	keyhole.Parent = body

	return lock
end

function Engine2D.BuildSkillTreeUI(hud: Frame)
	skillTreeOverlay, refreshSkillTreeUI = SkillTreeUI.Build({
		screenGui = hud :: any,
		p = p,
		skills = skills,
		evolutionSlots = EVOLUTION_SPRITE_SLOTS,
		evolutionAssets = EVOLUTION_ASSETS,
		equippedWeaponImage = EQUIPPED_WEAPON_IMAGE,
		idleRight = idleRight,
		atkRight = atkRight,
		getFocusBranch = getFocusBranch,
		getBranchPoints = getBranchPoints,
		getOtherBranchPoints = getOtherBranchPoints,
		applyEvolutionSprite = applyEvolutionSprite,
		applySkillStats = applySkillStats,
		onToggle = function()
			Engine2D.ToggleSkillTree()
		end,
	})
end

function Engine2D.ToggleStatusMenu()
	if not statusOverlay then return end
	if skillTreeOverlay then skillTreeOverlay.Visible = false end
	if gateDialogOverlay then gateDialogOverlay.Visible = false end
	p.isPaused = not statusOverlay.Visible
	statusOverlay.Visible = p.isPaused
	if p.isPaused and refreshStatusUI then
		p.dpadX = 0
		refreshStatusUI()
	end
end

function Engine2D.OpenGateDialog()
	if not gateDialogOverlay or p.zone ~= "village" then return end
	p.isPaused = true
	p.dpadX = 0
	gateDialogOverlay.Visible = true
end

function Engine2D.EnterDungeon()
	if gateDialogOverlay then gateDialogOverlay.Visible = false end
	p.isPaused = false
	p.zone = "dungeon"
	p.runRoom = 1
	p.runXp = 0
	p.runCoins = 0
	villageLayer.Visible = false
	dungeonLayer.Visible = true
	p.x = 180
	p.y = 390
	p.vy = 0
	if zoneBadgeLbl then
		zoneBadgeLbl.Text = "DUNGEON - ROOM 1"
		zoneBadgeLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
	end
	for _, m in ipairs(mobs) do
		m.hp = m.maxHp
		m.isAlive = true
		m.hitStun = 0
		m.vy = 0
		m.atkWindup = 0
		m.chillTimer = 0
		m.burnTimer = 0
		if m.frame then
			m.frame.Visible = true
			m.frame.Rotation = 0
			m.frame.Position = UDim2.new(0, m.x, 0, m.y)
			if m.hpFill then m.hpFill.Size = UDim2.new(1, 0, 1, 0) end
		end
	end
	CombatTactics.ResetRun()
	p.isPaused = true
	CombatTactics.ShowDraft(function(tac)
		p.isPaused = false
		if world then
			CombatTactics.SpawnFloatingText(world, p.x + 48, p.y - 16, "TACTIC: " .. tac.name, tac.color)
		end
	end)
end

function Engine2D.ReturnToVillage()
	if deathOverlay then deathOverlay.Visible = false end
	p.isPaused = false
	p.zone = "village"
	p.hp = p.maxHp
	p.stamina = p.maxStamina
	p.invulnTimer = 0
	p.x = 320
	p.y = 390
	p.vy = 0
	dungeonLayer.Visible = false
	villageLayer.Visible = true
	if zoneBadgeLbl then
		zoneBadgeLbl.Text = "VILLAGE (SAFE ZONE)"
		zoneBadgeLbl.TextColor3 = Color3.fromRGB(167, 243, 208)
	end
	updateHealthHUD()
	for _, m in ipairs(mobs) do
		m.isAlive = false
		if m.frame then m.frame.Visible = false end
	end
	for i = #xpOrbs, 1, -1 do
		if xpOrbs[i].frame then xpOrbs[i].frame:Destroy() end
		table.remove(xpOrbs, i)
	end
	for i = #energyWaves, 1, -1 do
		if energyWaves[i].frame then energyWaves[i].frame:Destroy() end
		table.remove(energyWaves, i)
	end
	for i, bar in ipairs(staminaBars) do
		bar.BackgroundColor3 = Color3.fromRGB(215, 45, 50)
	end
end

local function playPersonaUltCutIn(classKey: string, ultTitle: string, accentCol: Color3)
	if not screenGui then return end
	local evoAst = (EVOLUTION_ASSETS :: any)[classKey]
	if not evoAst or not evoAst.cutIn then return end

	local dim = Instance.new("Frame")
	dim.Size = UDim2.new(1, 0, 1, 0)
	dim.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
	dim.BackgroundTransparency = 0.48
	dim.BorderSizePixel = 0
	dim.ZIndex = 74
	dim.Parent = screenGui

	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 40, 0, 108)
	strip.Position = UDim2.new(-1, -40, 0.36, 0)
	strip.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
	strip.BorderSizePixel = 3
	strip.BorderColor3 = accentCol
	strip.ClipsDescendants = true
	strip.ZIndex = 75
	strip.Parent = screenGui

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(1, 0, 0, 6)
	accentBar.Position = UDim2.new(0, 0, 1, -6)
	accentBar.BackgroundColor3 = accentCol
	accentBar.BorderSizePixel = 0
	accentBar.ZIndex = 76
	accentBar.Parent = strip

	local eyeImg = Instance.new("ImageLabel")
	eyeImg.Size = UDim2.new(0, 420, 0, 96)
	eyeImg.Position = UDim2.new(0.5, -300, 0.5, -48)
	eyeImg.BackgroundTransparency = 1
	eyeImg.Image = evoAst.cutIn
	eyeImg.ResampleMode = Enum.ResamplerMode.Pixelated
	eyeImg.ScaleType = Enum.ScaleType.Fit
	eyeImg.ZIndex = 76
	eyeImg.Parent = strip

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(0, 380, 0, 42)
	titleLbl.Position = UDim2.new(0.5, 130, 0.5, -21)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Arcade
	titleLbl.TextSize = 22
	titleLbl.TextColor3 = accentCol
	titleLbl.TextStrokeColor3 = Color3.fromRGB(5, 6, 12)
	titleLbl.TextStrokeTransparency = 0
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = ultTitle
	titleLbl.ZIndex = 77
	titleLbl.Parent = strip

	TweenService:Create(strip, TweenInfo.new(0.12, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, -20, 0.36, 0),
	}):Play()

	task.delay(0.48, function()
		if strip and strip.Parent then
			TweenService:Create(strip, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(1, 40, 0.36, 0),
			}):Play()
		end
		if dim and dim.Parent then
			TweenService:Create(dim, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				BackgroundTransparency = 1,
			}):Play()
		end
		Debris:AddItem(strip, 0.18)
		Debris:AddItem(dim, 0.18)
	end)
end

function Engine2D.ExecuteUltimate()
	if p.isPaused or p.level < 10 or p.ultCooldown > 0 then return end
	if p.classId ~= "AstralVanguard" and p.classId ~= "GrandTemplar" and p.classId ~= "CrimsonLord" then return end
	p.ultCooldown = 6.0
	p.invulnTimer = math.max(p.invulnTimer, 1.05)
	anim.shakeMag = 16

	local now = tick()
	local slashDir = p.facing
	anim.isAttacking = true
	anim.comboIndex = 6
	anim.attackStartTime = now
	anim.attackEndTime = now + 0.72
	p.lastAttack = now

	local ultName = (p.classId == "AstralVanguard") and "ASTRAL PHANTOM BARRAGE!"
		or ((p.classId == "GrandTemplar") and "SANCTUARY LIGHT JUDGMENT!" or "CRIMSON BLOOD JUDGMENT!")
	local ultCol = (p.classId == "AstralVanguard") and Color3.fromRGB(56, 189, 248)
		or ((p.classId == "GrandTemplar") and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(244, 63, 94))

	playPersonaUltCutIn(p.classId, ultName, ultCol)

	if p.classId == "AstralVanguard" then
		-- Astral Vanguard ULT: 4-Stage Phantom Omni-Combo Dash + Cyan X-Cross Flurry
		for step = 1, 4 do
			task.delay((step - 1) * 0.11, function()
				if not world or not world.Parent then return end
				local tNow = tick()
				anim.isAttacking = true
				anim.attackStartTime = tNow
				anim.attackEndTime = tNow + 0.22
				p.lungeVx = slashDir * ((step % 2 == 1) and 380 or 260)
				spawnAnimeAfterimage(p.x - slashDir * (14 * step), p.y, Color3.fromRGB(56, 189, 248))
				CombatTactics.SpawnBurstRing(world, p.x + slashDir * 68 + 44, p.y + 46, Color3.fromRGB(125, 211, 252), 110 + step * 20)
				for _, rotOff in ipairs({ -30, 30 }) do
					local sw = Instance.new("ImageLabel")
					sw.Size = UDim2.new(0, 156, 0, 118)
					sw.Position = UDim2.new(0, p.x + (slashDir == 1 and 44 or -100), 0, p.y - 6)
					sw.BackgroundTransparency = 1
					sw.Image = (slashDir == 1) and "rbxassetid://98094755332676" or "rbxassetid://72374809372824"
					sw.ImageColor3 = Color3.fromRGB(125, 235, 255)
					sw.ResampleMode = Enum.ResamplerMode.Pixelated
					sw.ScaleType = Enum.ScaleType.Fit
					sw.Rotation = rotOff * slashDir
					sw.ZIndex = 31
					sw.Parent = world
					TweenService:Create(sw, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = UDim2.new(0, 186, 0, 138),
						ImageTransparency = 1,
					}):Play()
					Debris:AddItem(sw, 0.24)
				end
				if p.zone == "dungeon" then
					for _, m in ipairs(mobs) do
						if m.isAlive then
							local dx = (m.x - p.x) * slashDir
							local dy = math.abs((m.y + m.h / 2) - (p.y + p.h / 2))
							if dx > -45 and dx < 225 and dy < 115 then
								m.hitStun = 0.5
								Engine2D.DamageMob(m, math.floor(16500 * p.skillDmgMult))
							end
						end
					end
				end
			end)
		end
	elseif p.classId == "GrandTemplar" then
		-- Grand Templar ULT: Sanctuary Aegis Dome + 4 Sequential Holy Light Pillars + Shield Counter Wave + Heal
		if world then
			CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 52, Color3.fromRGB(250, 204, 21), 190)
			local dome = Instance.new("Frame")
			dome.Size = UDim2.new(0, 92, 0, 96)
			dome.Position = UDim2.new(0, p.x + 2, 0, p.y)
			dome.BackgroundColor3 = Color3.fromRGB(253, 224, 71)
			dome.BackgroundTransparency = 0.50
			dome.BorderSizePixel = 3
			dome.BorderColor3 = Color3.fromRGB(255, 255, 255)
			dome.ZIndex = 30
			dome.Parent = world
			local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dome
			TweenService:Create(dome, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, 210, 0, 210),
				Position = UDim2.new(0, p.x - 56, 0, p.y - 56),
				BackgroundTransparency = 1,
			}):Play()
			Debris:AddItem(dome, 0.50)
		end
		for idx, pxOff in ipairs({ 65, 135, 205, 275 }) do
			task.delay((idx - 1) * 0.10, function()
				spawnTemplarPillar(p.x + slashDir * pxOff, p.y + p.h)
			end)
		end
		p.hp = math.min(p.maxHp, p.hp + math.floor(p.maxHp * 0.25))
		updateHealthHUD()
	elseif p.classId == "CrimsonLord" then
		-- Crimson Lord ULT: 3-Hit Blood Judgment Combo (Sweep -> Launcher -> Giant Overhead Slam + Lifesteal)
		for step = 1, 3 do
			task.delay((step - 1) * 0.16, function()
				if not world or not world.Parent then return end
				local tNow = tick()
				anim.isAttacking = true
				anim.attackStartTime = tNow
				anim.attackEndTime = tNow + 0.26
				p.lungeVx = slashDir * (step == 3 and 280 or 180)
				spawnAnimeAfterimage(p.x, p.y, Color3.fromRGB(248, 45, 70))
				CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 52, Color3.fromRGB(244, 63, 94), 140 + step * 35)
				local giantArc = Instance.new("ImageLabel")
				giantArc.Size = UDim2.new(0, 170 + step * 16, 0, 128 + step * 12)
				giantArc.Position = UDim2.new(0, p.x + (slashDir == 1 and 36 or -120), 0, p.y - 16)
				giantArc.BackgroundTransparency = 1
				giantArc.Image = (slashDir == 1) and "rbxassetid://98094755332676" or "rbxassetid://72374809372824"
				giantArc.ImageColor3 = Color3.fromRGB(255, 65, 90)
				giantArc.ResampleMode = Enum.ResamplerMode.Pixelated
				giantArc.ScaleType = Enum.ScaleType.Fit
				giantArc.Rotation = (step == 2) and (-28 * slashDir) or (step == 1 and (16 * slashDir) or 0)
				giantArc.ZIndex = 32
				giantArc.Parent = world
				TweenService:Create(giantArc, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = giantArc.Size + UDim2.new(0, 42, 0, 32),
					Position = giantArc.Position - UDim2.new(0, 20, 0, 14),
					ImageTransparency = 1,
				}):Play()
				Debris:AddItem(giantArc, 0.30)
				if p.zone == "dungeon" then
					local hits = 0
					for _, m in ipairs(mobs) do
						if m.isAlive and math.abs(m.x - p.x) < 235 then
							hits += 1
							m.vy = (step == 2) and -280 or -140
							m.hitStun = 0.65
							Engine2D.DamageMob(m, math.floor((step == 3 and 28000 or 18000) * p.skillDmgMult))
						end
					end
					p.hp = math.min(p.maxHp, p.hp + 15 + hits * 10)
					updateHealthHUD()
				end
			end)
		end
	end
end

function Engine2D.BuildStatusAndDialogsUI(hud: Frame)
	-- 1. Papan Status / Menu Karakter
	statusOverlay = Instance.new("Frame")
	statusOverlay.Size = UDim2.new(1, 0, 1, 0)
	statusOverlay.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	statusOverlay.BackgroundTransparency = 0.25
	statusOverlay.Visible = false
	statusOverlay.ZIndex = 60
	statusOverlay.Parent = hud

	local stPanel = Instance.new("Frame")
	stPanel.Size = UDim2.new(0, 560, 0, 420)
	stPanel.Position = UDim2.new(0.5, -280, 0.5, -210)
	stPanel.BackgroundColor3 = Color3.fromRGB(20, 22, 36)
	stPanel.BorderSizePixel = 3
	stPanel.BorderColor3 = Color3.fromRGB(250, 204, 21)
	stPanel.ZIndex = 61
	stPanel.Parent = statusOverlay

	local stTitle = Instance.new("TextLabel")
	stTitle.Size = UDim2.new(1, -120, 0, 32)
	stTitle.Position = UDim2.new(0, 16, 0, 10)
	stTitle.BackgroundTransparency = 1
	stTitle.Font = Enum.Font.Arcade
	stTitle.TextSize = 20
	stTitle.TextColor3 = Color3.fromRGB(253, 224, 71)
	stTitle.TextXAlignment = Enum.TextXAlignment.Left
	stTitle.Text = "STATUS KARAKTER [C]"
	stTitle.ZIndex = 62
	stTitle.Parent = stPanel

	local stClose = Instance.new("TextButton")
	stClose.Size = UDim2.new(0, 96, 0, 30)
	stClose.Position = UDim2.new(1, -110, 0, 12)
	stClose.BackgroundColor3 = Color3.fromRGB(45, 32, 48)
	stClose.BorderSizePixel = 2
	stClose.BorderColor3 = Color3.fromRGB(248, 60, 80)
	stClose.Font = Enum.Font.Arcade
	stClose.TextSize = 13
	stClose.TextColor3 = Color3.fromRGB(255, 220, 225)
	stClose.Text = "[C] CLOSE"
	stClose.ZIndex = 62
	stClose.Parent = stPanel
	stClose.MouseButton1Click:Connect(function() Engine2D.ToggleStatusMenu() end)

	local statPtLbl = Instance.new("TextLabel")
	statPtLbl.Size = UDim2.new(1, -32, 0, 24)
	statPtLbl.Position = UDim2.new(0, 16, 0, 46)
	statPtLbl.BackgroundTransparency = 1
	statPtLbl.Font = Enum.Font.Arcade
	statPtLbl.TextSize = 14
	statPtLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
	statPtLbl.TextXAlignment = Enum.TextXAlignment.Left
	statPtLbl.ZIndex = 62
	statPtLbl.Parent = stPanel

	local statRows = {}
	for idx, sName in ipairs({ "STR", "VIT", "AGI", "ARC" }) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(0, 230, 0, 42)
		row.Position = UDim2.new(0, 16, 0, 82 + (idx - 1) * 52)
		row.BackgroundColor3 = Color3.fromRGB(28, 32, 50)
		row.BorderSizePixel = 2
		row.BorderColor3 = Color3.fromRGB(70, 85, 120)
		row.ZIndex = 62
		row.Parent = stPanel

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -20, 1, 0)
		lbl.Position = UDim2.new(0, 12, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Arcade
		lbl.TextSize = 15
		lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 63
		lbl.Parent = row
		statRows[sName] = lbl
	end

	local derivedLbl = Instance.new("TextLabel")
	derivedLbl.Size = UDim2.new(0, 275, 0, 310)
	derivedLbl.Position = UDim2.new(0, 266, 0, 82)
	derivedLbl.BackgroundColor3 = Color3.fromRGB(16, 18, 30)
	derivedLbl.BorderSizePixel = 2
	derivedLbl.BorderColor3 = Color3.fromRGB(70, 85, 120)
	derivedLbl.Font = Enum.Font.Arcade
	derivedLbl.TextSize = 13
	derivedLbl.TextColor3 = Color3.fromRGB(220, 230, 250)
	derivedLbl.TextXAlignment = Enum.TextXAlignment.Left
	derivedLbl.TextYAlignment = Enum.TextYAlignment.Top
	derivedLbl.ZIndex = 62
	derivedLbl.Parent = stPanel

	refreshStatusUI = function()
		local prof = (CLASS_STAT_PROFILES :: any)[p.classId] or CLASS_STAT_PROFILES.Knight
		statPtLbl.Text = string.format("CLASS: %s  |  STAT OTOMATIS (%s)", p.className, prof.role)
		for _, sName in ipairs({ "STR", "VIT", "AGI", "ARC" }) do
			local perLv = prof[sName][2]
			statRows[sName].Text = string.format("%s: %d  (+%d/Lv)", sName, (p.stats :: any)[sName], perLv)
		end
		derivedLbl.Text = string.format(
			"  LEVEL      : %d / %d
  XP         : %d / %d
  MAX HP     : %d
  PHYS ATK   : %d%%
  SKILL DMG  : %d%%
  CRIT RATE  : %d%%
  ATK SPEED  : %.2fs
  DASH CD    : %.2fs",
			p.level, p.maxLevel, p.exp, p.maxExp, p.maxHp, p.physAtk, math.floor(p.skillDmgMult * 100), math.floor(p.critRate * 100), p.attackCooldown, p.dashCooldown
		)
	end

	-- 2. Dialog Konfirmasi Penjaga Gerbang Dungeon
	gateDialogOverlay = Instance.new("Frame")
	gateDialogOverlay.Size = UDim2.new(1, 0, 1, 0)
	gateDialogOverlay.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	gateDialogOverlay.BackgroundTransparency = 0.35
	gateDialogOverlay.Visible = false
	gateDialogOverlay.ZIndex = 65
	gateDialogOverlay.Parent = hud

	local gBox = Instance.new("Frame")
	gBox.Size = UDim2.new(0, 460, 0, 190)
	gBox.Position = UDim2.new(0.5, -230, 0.5, -95)
	gBox.BackgroundColor3 = Color3.fromRGB(22, 24, 38)
	gBox.BorderSizePixel = 3
	gBox.BorderColor3 = Color3.fromRGB(244, 63, 94)
	gBox.ZIndex = 66
	gBox.Parent = gateDialogOverlay

	local gTxt = Instance.new("TextLabel")
	gTxt.Size = UDim2.new(1, -32, 0, 90)
	gTxt.Position = UDim2.new(0, 16, 0, 18)
	gTxt.BackgroundTransparency = 1
	gTxt.Font = Enum.Font.Arcade
	gTxt.TextSize = 15
	gTxt.TextWrapped = true
	gTxt.TextColor3 = Color3.fromRGB(245, 248, 255)
	gTxt.Text = "PENJAGA GERBANG:
A Roguelike Dungeon filled with dangerous monsters.
Enter a Random Room now?"
	gTxt.ZIndex = 67
	gTxt.Parent = gBox

	local goBtn = Instance.new("TextButton")
	goBtn.Size = UDim2.new(0, 190, 0, 40)
	goBtn.Position = UDim2.new(0, 24, 1, -58)
	goBtn.BackgroundColor3 = Color3.fromRGB(45, 85, 65)
	goBtn.BorderSizePixel = 2
	goBtn.BorderColor3 = Color3.fromRGB(74, 222, 128)
	goBtn.Font = Enum.Font.Arcade
	goBtn.TextSize = 14
	goBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	goBtn.Text = "ENTER DUNGEON"
	goBtn.ZIndex = 67
	goBtn.Parent = gBox
	goBtn.MouseButton1Click:Connect(function() Engine2D.EnterDungeon() end)

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0, 160, 0, 40)
	cancelBtn.Position = UDim2.new(1, -184, 1, -58)
	cancelBtn.BackgroundColor3 = Color3.fromRGB(55, 32, 42)
	cancelBtn.BorderSizePixel = 2
	cancelBtn.BorderColor3 = Color3.fromRGB(248, 60, 80)
	cancelBtn.Font = Enum.Font.Arcade
	cancelBtn.TextSize = 14
	cancelBtn.TextColor3 = Color3.fromRGB(255, 220, 225)
	cancelBtn.Text = "CANCEL"
	cancelBtn.ZIndex = 67
	cancelBtn.Parent = gBox
	cancelBtn.MouseButton1Click:Connect(function()
		gateDialogOverlay.Visible = false
		p.isPaused = false
	end)

	-- 3. Layar "KAMU GUGUR" (Death & Respawn ke Desa)
	deathOverlay = Instance.new("Frame")
	deathOverlay.Size = UDim2.new(1, 0, 1, 0)
	deathOverlay.BackgroundColor3 = Color3.fromRGB(16, 6, 10)
	deathOverlay.BackgroundTransparency = 0.2
	deathOverlay.Visible = false
	deathOverlay.ZIndex = 70
	deathOverlay.Parent = hud

	local dBox = Instance.new("Frame")
	dBox.Size = UDim2.new(0, 460, 0, 250)
	dBox.Position = UDim2.new(0.5, -230, 0.5, -125)
	dBox.BackgroundColor3 = Color3.fromRGB(24, 14, 20)
	dBox.BorderSizePixel = 3
	dBox.BorderColor3 = Color3.fromRGB(248, 60, 80)
	dBox.ZIndex = 71
	dBox.Parent = deathOverlay

	local dTitle = Instance.new("TextLabel")
	dTitle.Size = UDim2.new(1, 0, 0, 44)
	dTitle.Position = UDim2.new(0, 0, 0, 14)
	dTitle.BackgroundTransparency = 1
	dTitle.Font = Enum.Font.Arcade
	dTitle.TextSize = 28
	dTitle.TextColor3 = Color3.fromRGB(248, 60, 80)
	dTitle.Text = "YOU HAVE FALLEN"
	dTitle.ZIndex = 72
	dTitle.Parent = dBox

	deathSummaryLbl = Instance.new("TextLabel")
	deathSummaryLbl.Size = UDim2.new(1, -40, 0, 110)
	deathSummaryLbl.Position = UDim2.new(0, 20, 0, 66)
	deathSummaryLbl.BackgroundTransparency = 1
	deathSummaryLbl.Font = Enum.Font.Arcade
	deathSummaryLbl.TextSize = 15
	deathSummaryLbl.TextColor3 = Color3.fromRGB(240, 242, 250)
	deathSummaryLbl.ZIndex = 72
	deathSummaryLbl.Parent = dBox

	local respawnBtn = Instance.new("TextButton")
	respawnBtn.Size = UDim2.new(0, 240, 0, 42)
	respawnBtn.Position = UDim2.new(0.5, -120, 1, -58)
	respawnBtn.BackgroundColor3 = Color3.fromRGB(36, 60, 52)
	respawnBtn.BorderSizePixel = 2
	respawnBtn.BorderColor3 = Color3.fromRGB(74, 222, 128)
	respawnBtn.Font = Enum.Font.Arcade
	respawnBtn.TextSize = 14
	respawnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	respawnBtn.Text = "RETURN TO VILLAGE"
	respawnBtn.ZIndex = 72
	respawnBtn.Parent = dBox
	respawnBtn.MouseButton1Click:Connect(function() Engine2D.ReturnToVillage() end)
end

local function spawnXPOrb(x: number, y: number, amount: number)
	local orb = Instance.new("Frame")
	orb.Name = "XPOrb"
	orb.Size = UDim2.new(0, 10, 0, 10)
	orb.Position = UDim2.new(0, x, 0, y)
	orb.BackgroundColor3 = Color3.fromRGB(56, 235, 165)
	orb.BorderSizePixel = 2
	orb.BorderColor3 = Color3.fromRGB(255, 255, 255)
	orb.ZIndex = 24
	orb.Parent = world
	table.insert(xpOrbs, {
		frame = orb,
		x = x,
		y = y,
		vx = math.random(-95, 95),
		vy = math.random(-240, -140),
		xp = amount,
	})
end

local function grantXP(amount: number)
	p.runXp += amount
	if p.level >= p.maxLevel then return end
	p.exp += amount
	while p.exp >= p.maxExp and p.level < p.maxLevel do
		p.exp -= p.maxExp
		p.level += 1
		p.sp += 1
		p.statPoints += 3
		p.maxExp = math.floor(p.maxExp * 1.25)

		local lvlUp = Instance.new("TextLabel")
		lvlUp.Size = UDim2.new(0, 190, 0, 32)
		lvlUp.Position = UDim2.new(0, p.x - 45, 0, p.y - 42)
		lvlUp.BackgroundTransparency = 1
		lvlUp.Font = Enum.Font.Arcade
		lvlUp.TextSize = 20
		lvlUp.TextColor3 = Color3.fromRGB(253, 224, 71)
		lvlUp.TextStrokeColor3 = Color3.fromRGB(20, 15, 5)
		lvlUp.TextStrokeTransparency = 0
		lvlUp.Text = string.format("LEVEL %d! +1 SP", p.level)
		lvlUp.ZIndex = 35
		lvlUp.Parent = world
		TweenService:Create(lvlUp, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = lvlUp.Position + UDim2.new(0, 0, 0, -52),
			TextTransparency = 1
		}):Play()
		Debris:AddItem(lvlUp, 0.9)
	end
	if p.level >= p.maxLevel then
		p.exp = p.maxExp
	end
	updateXPHUD()
end

function Engine2D.ExecuteParry()
	if skills.templar.t2 <= 0 or p.isPaused then return end
	if p.parryCooldown > 0 or p.parryTimer > 0 then return end
	p.parryTimer = 0.42
	p.parryCooldown = 1.4

	-- Golden Templar Solar Parry Burst Ring
	if world then
		CombatTactics.SpawnBurstRing(world, p.x + 48, p.y + 52, Color3.fromRGB(250, 204, 21), 105)
	end
end

local function spawnVanguardWave(x: number, y: number, dir: number)
	local wave = Instance.new("Frame")
	wave.Size = UDim2.new(0, 24, 0, 48)
	wave.Position = UDim2.new(0, x, 0, y)
	wave.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	wave.BorderSizePixel = 2
	wave.BorderColor3 = Color3.fromRGB(255, 255, 255)
	wave.ZIndex = 27
	wave.Parent = world
	table.insert(energyWaves, {
		frame = wave,
		x = x,
		y = y,
		vx = dir * 560,
		life = 0.65,
		hitIds = {},
	})
end

local function spawnTemplarPillar(tx: number, ty: number)
	local pillar = Instance.new("Frame")
	pillar.Size = UDim2.new(0, 78, 0, 340)
	pillar.Position = UDim2.new(0, tx - 39, 0, ty - 260)
	pillar.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
	pillar.BackgroundTransparency = 0.2
	pillar.BorderSizePixel = 3
	pillar.BorderColor3 = Color3.fromRGB(255, 255, 255)
	pillar.ZIndex = 28
	pillar.Parent = world
	TweenService:Create(pillar, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 12, 0, 340),
		Position = UDim2.new(0, tx - 6, 0, ty - 260),
		BackgroundTransparency = 1
	}):Play()
	Debris:AddItem(pillar, 0.3)

	for _, m in ipairs(mobs) do
		if m.isAlive and math.abs((m.x + m.w * 0.5) - tx) < 85 then
			Engine2D.DamageMob(m, math.random(22000, 31000))
		end
	end
end

local function spawnPixelDust(x: number, y: number, dir: number)
	for i = 1, 2 do
		local d = Instance.new("Frame")
		local sz = (i == 1) and 6 or 4
		d.Size = UDim2.new(0, sz, 0, sz)
		d.Position = UDim2.new(0, x + math.random(-4, 4), 0, y - sz - math.random(0, 4))
		d.BackgroundColor3 = (i == 1) and Color3.fromRGB(200, 220, 200) or Color3.fromRGB(140, 175, 145)
		d.BorderSizePixel = 0
		d.ZIndex = 19
		d.Parent = world
		TweenService:Create(d, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = d.Position + UDim2.new(0, -dir * math.random(12, 24), 0, -math.random(6, 14)),
			BackgroundTransparency = 1
		}):Play()
		Debris:AddItem(d, 0.25)
	end
end

local function spawnAnimeAfterimage(x: number, y: number, col: Color3)
	local active = anim.activeFrame
	if active and active:IsA("ImageLabel") then
		local ghost = active:Clone()
		ghost.Size = UDim2.new(0, 80, 0, 80)
		ghost.Position = UDim2.new(0, x + 8, 0, y + 20)
		ghost.Visible = true
		ghost.ImageColor3 = col
		ghost.ImageTransparency = 0.38
		ghost.ZIndex = 18
		ghost.Parent = world
		TweenService:Create(ghost, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			ImageTransparency = 1,
		}):Play()
		Debris:AddItem(ghost, 0.19)
		return
	end
	local ghost = Instance.new("Frame")
	ghost.Size = UDim2.new(0, 32, 0, 56)
	ghost.Position = UDim2.new(0, x + 32, 0, y + 20)
	ghost.BackgroundColor3 = col
	ghost.BackgroundTransparency = 0.45
	ghost.BorderSizePixel = 0
	ghost.ZIndex = 19
	ghost.Parent = world
	TweenService:Create(ghost, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 20, 0, 52)
	}):Play()
	Debris:AddItem(ghost, 0.17)
end

function Engine2D.TakeDamage(m)
	if p.parryTimer > 0 then
		-- Templar T2: Successful Parry -> Golden Light Burst + Stun!
		p.parryTimer = 0
		p.invulnTimer = 0.5
		anim.shakeMag = 8
		local burst = Instance.new("Frame")
		burst.Size = UDim2.new(0, 90, 0, 90)
		burst.Position = UDim2.new(0, p.x + 3, 0, p.y + 2)
		burst.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
		burst.BorderSizePixel = 3
		burst.BorderColor3 = Color3.fromRGB(255, 255, 255)
		burst.ZIndex = 29
		burst.Parent = world
		TweenService:Create(burst, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 190, 0, 190),
			Position = UDim2.new(0, p.x - 47, 0, p.y - 48),
			BackgroundTransparency = 1
		}):Play()
		Debris:AddItem(burst, 0.28)
		for _, mob in ipairs(mobs) do
			if mob.isAlive and math.abs(mob.x - p.x) < 150 then
				mob.hitStun = 1.6
				Engine2D.DamageMob(mob, 14000)
			end
		end
		return
	end

	if p.godMode or p.invulnTimer > 0 or p.isDashing then return end
	local now = tick()
	p.invulnTimer = 1.1
	anim.isHurting = true
	anim.hurtStartTime = now
	anim.hurtEndTime = now + 0.28
	anim.isAttacking = false

	local knockDir = (p.x >= m.x) and 1 or -1
	p.lungeVx = knockDir * 240
	p.vy = -220
	anim.shakeMag = 7

	local rawDmg = 22
	local dmgScale = 1 - (skills.templar.t1 * 0.175)
	local finalDmg = math.max(5, math.floor(rawDmg * dmgScale))
	p.hp = math.max(0, p.hp - finalDmg)
	updateHealthHUD()

	-- Anime Crimson/White Pixel Hit Spark on Player
	for i = 1, 5 do
		local sp = Instance.new("Frame")
		sp.Size = UDim2.new(0, 6, 0, 6)
		sp.Position = UDim2.new(0, p.x + 44, 0, p.y + 40)
		sp.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(248, 60, 80) or Color3.fromRGB(255, 255, 255)
		sp.BorderSizePixel = 0
		sp.ZIndex = 29
		sp.Parent = world
		TweenService:Create(sp, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = sp.Position + UDim2.new(0, math.random(-40, 40), 0, math.random(-36, 20)),
			BackgroundTransparency = 1
		}):Play()
		Debris:AddItem(sp, 0.24)
	end

	local hitLbl = Instance.new("TextLabel")
	hitLbl.Size = UDim2.new(0, 80, 0, 28)
	hitLbl.Position = UDim2.new(0, p.x + 10, 0, p.y - 20)
	hitLbl.BackgroundTransparency = 1
	hitLbl.Font = Enum.Font.Arcade
	hitLbl.TextSize = 22
	hitLbl.TextColor3 = Color3.fromRGB(248, 60, 80)
	hitLbl.TextStrokeColor3 = Color3.fromRGB(20, 10, 15)
	hitLbl.TextStrokeTransparency = 0
	hitLbl.Text = "-1 HIT!"
	hitLbl.ZIndex = 31
	hitLbl.Parent = world
	TweenService:Create(hitLbl, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = hitLbl.Position + UDim2.new(0, 0, 0, -40),
		TextTransparency = 1
	}):Play()
	Debris:AddItem(hitLbl, 0.48)

	if p.hp <= 0 then
		p.isPaused = true
		if deathOverlay and deathSummaryLbl then
			deathSummaryLbl.Text = string.format(
				"XP This Run : +%d XP\nCoins This Run : +%d Coins\nRoom Reached : Room %d\nPermanent Level : Lv %d (Skills Saved)",
				p.runXp, p.runCoins, p.runRoom, p.level
			)
			deathOverlay.Visible = true
		else
			Engine2D.ReturnToVillage()
		end
	end
end

function Engine2D.ExecuteSlash()
	local now = tick()
	if p.isPaused or anim.isHurting or p.isDashing or now - p.lastAttack < p.attackCooldown then return end

	if now - p.lastAttack > 1.05 then
		anim.comboIndex = 0
	end
	p.combo += 1
	p.lastAttack = now
	anim.isAttacking = true
	anim.isAirAttack = not p.grounded
	anim.attackStartTime = now
	local maxCombo = 4
	anim.comboIndex = (anim.comboIndex % maxCombo) + 1
	local _, _, rankIdx = CombatTactics.GetComboRank()
	local spdBonus = (skills.vanguard.t1 > 0 and (0.12 * skills.vanguard.t1) or 0) + (CombatTactics.Has("blade_momentum") > 0 and rankIdx * 0.06 or 0) + (CombatTactics.HasSynergy("BLADE") and 0.18 or 0)
	local spdMult = math.max(0.45, 1 - spdBonus)
	local minAnimDur = (anim.comboIndex >= 4) and 0.34 or 0.28
	local atkDur = math.max(minAnimDur, p.attackCooldown * ((anim.comboIndex == maxCombo) and 1.32 or 1.18) * spdMult)
	anim.attackEndTime = now + atkDur

	-- Crimson Vow T3: Sacrifice small HP per slash for 2x damage!
	if skills.crimson.t3 > 0 and not p.godMode and p.hp > 5 then
		p.hp = math.max(1, p.hp - 4)
		updateHealthHUD()
	end

	local slashDir = p.facing
	local isAirSnap = anim.isAirAttack
	if isAirSnap then
		p.lungeVx = slashDir * 135
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
			p.vy = math.max(p.vy, 620)
		else
			p.vy = math.min(p.vy, 45)
		end
	else
		-- Stand firmly in place when attacking on ground
		p.lungeVx = 0
	end
	if anim.comboIndex == 2 or anim.comboIndex >= 4 then
		local afterCol = (skills.crimson.t1 > 0) and Color3.fromRGB(248, 60, 80) or (skills.templar.t1 > 0 and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(56, 189, 248))
		spawnAnimeAfterimage(p.x, p.y, afterCol)
	end

	-- Wide 16-bit Pixel Crescent Slash Arc ImageLabel (4-Hit Basic Combo for all classes!)
	local isFin = (anim.comboIndex == maxCombo or anim.comboIndex == 4)
	local comboIdxSnap = anim.comboIndex
	local mainCol = (p.classId == "CrimsonLord" or skills.crimson.t1 > 0) and Color3.fromRGB(248, 60, 80)
		or ((p.classId == "GrandTemplar" or skills.templar.t1 > 0) and Color3.fromRGB(253, 224, 71)
		or ((p.classId == "AstralVanguard") and Color3.fromRGB(56, 220, 255) or Color3.fromRGB(125, 211, 252)))

	task.delay(0.055, function()
		if not world or not world.Parent then return end
		local arcX = p.x + (slashDir == 1 and 58 or -90)
		local arcY = p.y + (comboIdxSnap == 2 and -2 or 8)

		local slashWave = Instance.new("ImageLabel")
		slashWave.Name = "PixelAnimeSlash"
		slashWave.Size = (isAirSnap or isFin) and UDim2.new(0, 156, 0, 124) or UDim2.new(0, 128, 0, 96)
		slashWave.Position = UDim2.new(0, arcX, 0, arcY)
		slashWave.BackgroundTransparency = 1
		if isFin or isAirSnap then
			slashWave.Image = (slashDir == 1) and "rbxassetid://98094755332676" or "rbxassetid://72374809372824"
		else
			slashWave.Image = (slashDir == 1) and "rbxassetid://74276668149316" or "rbxassetid://140662612542699"
		end
		if p.classId ~= "Knight" or skills.crimson.t3 > 0 or isAirSnap then
			slashWave.ImageColor3 = mainCol
		end
		slashWave.ResampleMode = Enum.ResamplerMode.Pixelated
		slashWave.ScaleType = Enum.ScaleType.Fit
		local rotMap = { [1] = 14, [2] = -24, [3] = 22, [4] = 4, [5] = -18, [6] = 6 }
		slashWave.Rotation = (isAirSnap and -28 or (rotMap[comboIdxSnap] or 12)) * slashDir
		slashWave.ImageTransparency = 0.05
		slashWave.ZIndex = 27
		slashWave.Parent = world
		if (isFin or isAirSnap) and world then
			CombatTactics.SpawnBurstRing(world, p.x + slashDir * 78 + 40, p.y + 48, mainCol, isAirSnap and 115 or 105)
		end

		-- Wide melee slash flash (anchored in front of Knight, not on body)
		local slashGlow = Instance.new("Frame")
		slashGlow.Size = UDim2.new(0, 64, 0, 64)
		slashGlow.Position = UDim2.new(0, arcX + (slashDir == 1 and 48 or 16), 0, arcY + 16)
		slashGlow.BackgroundColor3 = mainCol
		slashGlow.BackgroundTransparency = 0.78
		slashGlow.BorderSizePixel = 0
		slashGlow.ZIndex = 26
		slashGlow.Parent = world
		local sgCorner = Instance.new("UICorner")
		sgCorner.CornerRadius = UDim.new(1, 0)
		sgCorner.Parent = slashGlow
		TweenService:Create(slashGlow, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 108, 0, 108),
			Position = slashGlow.Position - UDim2.new(0, 22, 0, 22),
			BackgroundTransparency = 1
		}):Play()
		Debris:AddItem(slashGlow, 0.21)

		for s = 1, 6 do
			local sp = Instance.new("Frame")
			sp.Size = UDim2.new(0, 5, 0, 5)
			sp.Position = UDim2.new(0, arcX + (slashDir == 1 and 80 or 44), 0, arcY + 42 + math.random(-30, 30))
			sp.BackgroundColor3 = (s % 2 == 0) and Color3.fromRGB(255, 255, 255) or mainCol
			sp.BorderSizePixel = 0
			sp.ZIndex = 29
			sp.Parent = world
			TweenService:Create(sp, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = sp.Position + UDim2.new(0, slashDir * math.random(22, 46), 0, math.random(-22, 22)),
				Size = UDim2.new(0, 1, 0, 1),
				BackgroundTransparency = 1
			}):Play()
			Debris:AddItem(sp, 0.23)
		end

		-- Expand forward in melee range (wide sweeping melee arc, no flying ranged projectile!)
		TweenService:Create(slashWave, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, arcX + (slashDir == 1 and 10 or -28), 0, arcY - 7),
			Size = UDim2.new(0, 148, 0, 110),
			ImageTransparency = 1,
		}):Play()
		Debris:AddItem(slashWave, 0.23)

		-- Vanguard Dual Blade Pattern: Cross-Slash Arc on Combo 2/4/5/6!
		if (p.classId == "AstralVanguard" and comboIdxSnap >= 2) or (skills.vanguard.t1 > 0 and comboIdxSnap >= 4) then
			local crossWave = slashWave:Clone()
			crossWave.Rotation = -slashWave.Rotation - (18 * slashDir)
			crossWave.ImageColor3 = Color3.fromRGB(125, 211, 252)
			crossWave.Position = UDim2.new(0, arcX + (slashDir == 1 and 8 or -8), 0, arcY - 6)
			crossWave.Parent = world
			TweenService:Create(crossWave, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = crossWave.Position + UDim2.new(0, slashDir * 16, 0, -4),
				Size = UDim2.new(0, 148, 0, 110),
				ImageTransparency = 1,
			}):Play()
			Debris:AddItem(crossWave, 0.21)
		end
	end)

	if p.zone ~= "dungeon" then
		return
	end

	-- Pure Close-Range Melee Focus (No Ranged Waves!)
	if (anim.comboIndex == 6 or anim.comboIndex == 3) and skills.templar.t3 > 0 then
		spawnTemplarPillar(p.x + slashDir * 86, p.y + p.h)
	end
	if (p.classId == "GrandTemplar" and anim.comboIndex == 2) or (skills.templar.t1 > 0 and (anim.comboIndex == 4 or anim.comboIndex == 5)) and world then
		CombatTactics.SpawnBurstRing(world, p.x + slashDir * 72 + 40, p.y + 46, Color3.fromRGB(250, 204, 21), 95)
	end
	if (p.classId == "CrimsonLord" and anim.comboIndex == 3) or (skills.crimson.t1 > 0 and anim.comboIndex >= 4) and world then
		CombatTactics.SpawnBurstRing(world, p.x + slashDir * 82 + 40, p.y + 46, Color3.fromRGB(244, 63, 94), 120)
	end

	local function calcSlashDmg(): number
		if p.oneHitKill then return 999999 end
		local base = (anim.comboIndex >= 2) and math.random(17500, 25200) or math.random(10500, 15800)
		if p.classId == "CrimsonLord" then
			base = math.floor(base * 1.35)
		end
		if anim.comboIndex >= 4 then
			base = math.floor(base * (1 + (anim.comboIndex - 3) * 0.18))
		end
		-- Crimson Vow T1: Huge damage boost below 50% HP
		if skills.crimson.t1 > 0 and p.hp <= (p.maxHp * 0.5) then
			base = math.floor(base * (1 + skills.crimson.t1 * 0.4))
		end
		-- Crimson Vow T3: Double slash damage in Red Visor Mode
		if skills.crimson.t3 > 0 then
			base = base * 2
		end
		return base
	end

	-- Wide Close-Range Melee Hit Detection + BBEE Launchers & Tactic Synergies
	local hitAny = false
	local reachX = (p.classId == "CrimsonLord" or (skills.crimson.t1 > 0 and anim.comboIndex >= 4)) and 205 or 168
	if anim.comboIndex == 2 and CombatTactics.Has("frost_lance") > 0 and world then
		CombatTactics.SpawnBurstRing(world, p.x + slashDir * 85 + 48, p.y + 52, Color3.fromRGB(103, 232, 249), 110)
	end
	if anim.comboIndex == 3 and CombatTactics.Has("volt_strike") > 0 and world then
		CombatTactics.SpawnLightningBolt(world, p.x + slashDir * 90 + 48, p.y - 220, p.x + slashDir * 90 + 48, p.y + 84)
	end
	for _, m in ipairs(mobs) do
		if m.isAlive then
			local dx = (m.x - p.x) * slashDir
			local dy = math.abs((m.y + m.h / 2) - (p.y + p.h / 2))
			if dx > -32 and dx < reachX and dy < 96 then
				hitAny = true
				if anim.comboIndex == 2 then
					m.vy = (p.classId == "CrimsonLord") and -265 or -210
					m.hitStun = 0.34
					if CombatTactics.Has("frost_lance") > 0 then
						m.chillTimer = 2.0
					end
				elseif anim.comboIndex == 3 and CombatTactics.Has("burn_blaze") > 0 then
					m.burnTimer = 2.6
				end
				-- Grand Templar Shield Bash Pattern (Combo 2/4/5)
				if (p.classId == "GrandTemplar" and anim.comboIndex == 2) or (skills.templar.t1 > 0 and (anim.comboIndex == 4 or anim.comboIndex == 5)) then
					m.x += slashDir * 34
					m.hitStun = math.max(m.hitStun or 0, 0.55)
				end
				local dmg = calcSlashDmg()
				if CombatTactics.Has("blade_execute") > 0 and m.hp < (m.maxHp * 0.45) then
					dmg = math.floor(dmg * 1.45)
				end
				if CombatTactics.HasSynergy("ICE") and (m.chillTimer or 0) > 0 then
					dmg = math.floor(dmg * 1.35)
				end
				if anim.comboIndex == 3 and CombatTactics.Has("volt_strike") > 0 then
					dmg += 12000 * CombatTactics.Has("volt_strike")
				end
				Engine2D.DamageMob(m, dmg)
				-- Astral Vanguard Dual Blade: Second off-hand strike on Combo 2+
				if ((p.classId == "AstralVanguard" and anim.comboIndex >= 2) or (skills.vanguard.t1 > 0 and anim.comboIndex >= 4)) and m.isAlive then
					Engine2D.DamageMob(m, math.floor(dmg * 0.6))
				end
				if CombatTactics.Has("volt_chain") > 0 and (anim.comboIndex >= 2 or math.random() < 0.35) then
					local stormAll = CombatTactics.HasSynergy("THUNDER")
					for _, m2 in ipairs(mobs) do
						if m2 ~= m and m2.isAlive and math.abs(m2.x - m.x) < 240 then
							CombatTactics.SpawnLightningBolt(world, m.x + m.w * 0.5, m.y + m.h * 0.5, m2.x + m2.w * 0.5, m2.y + m2.h * 0.5)
							Engine2D.DamageMob(m2, math.floor((stormAll and 15000 or 11000) * CombatTactics.Has("volt_chain")))
							if not stormAll then break end
						end
					end
				end
			end
		end
	end
	if hitAny then
		-- Crimson Vow T2 Combo 5 (Soul Rend): Lifesteal HP on hit
		if skills.crimson.t2 > 0 and anim.comboIndex >= 5 then
			p.hp = math.min(p.maxHp, p.hp + math.max(5, math.floor(p.maxHp * 0.06)))
			updateHealthHUD()
		end
		CombatTactics.AddMP(8, world, p.x, p.y, function(blastDmg)
			for _, m in ipairs(mobs) do
				if m.isAlive and math.abs(m.x - p.x) < 180 then Engine2D.DamageMob(m, blastDmg) end
			end
		end)
	end

	-- Vanguard T3 or Umbral Echo / Shadow Resonance: Phantom Double-Slash Shadow Hit
	local triggerShadow = skills.vanguard.t3 > 0 or (CombatTactics.Has("shadow_echo") > 0 and (anim.comboIndex == 3 or (anim.comboIndex == 2 and CombatTactics.HasSynergy("SHADOW"))))
	if triggerShadow then
		spawnAnimeAfterimage(p.x + slashDir * 18, p.y, Color3.fromRGB(168, 85, 247))
		local echoMult = CombatTactics.HasSynergy("SHADOW") and 0.90 or 0.65
		task.delay(0.11, function()
			if p.zone ~= "dungeon" then return end
			for _, m in ipairs(mobs) do
				if m.isAlive then
					local dx = (m.x - p.x) * slashDir
					local dy = math.abs((m.y + m.h / 2) - (p.y + p.h / 2))
					if dx > -25 and dx < 165 and dy < 90 then
						Engine2D.DamageMob(m, math.floor(calcSlashDmg() * echoMult))
					end
				end
			end
		end)
	end
end

function Engine2D.DamageMob(m, dmg: number)
	if p.zone ~= "dungeon" or not m.isAlive then return end
	CombatTactics.RegisterHit()
	m.hp = math.max(0, m.hp - dmg)
	m.hitStun = math.max(m.hitStun or 0, 0.22)
	m.atkWindup = 0
	m.hitTilt = p.facing * 15
	anim.hitStopTimer = (dmg > 20000) and 0.055 or 0.032
	anim.shakeMag = math.max(anim.shakeMag, (dmg > 20000) and 6.5 or 4)

	if m.hpFill then
		m.hpFill.Size = UDim2.new(math.clamp(m.hp / m.maxHp, 0, 1), 0, 1, 0)
	end

	-- Brief Anime White Flash on Monster
	if m.frame then
		local flash = Instance.new("Frame")
		flash.Size = UDim2.new(1, 0, 1, 0)
		flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		flash.BackgroundTransparency = 0.25
		flash.BorderSizePixel = 0
		flash.ZIndex = 26
		flash.Parent = m.frame
		Debris:AddItem(flash, 0.09)
	end

	-- Anime Cross Spark + Pixel Hit Sparks
	local sparkH = Instance.new("Frame")
	sparkH.Size = UDim2.new(0, 76, 0, 4)
	sparkH.Position = UDim2.new(0, m.x + (m.w / 2) - 38, 0, m.y + (m.h / 2) - 2)
	sparkH.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	sparkH.BorderSizePixel = 0
	sparkH.ZIndex = 28
	sparkH.Parent = world

	local sparkV = Instance.new("Frame")
	sparkV.Size = UDim2.new(0, 4, 0, 76)
	sparkV.Position = UDim2.new(0, m.x + (m.w / 2) - 2, 0, m.y + (m.h / 2) - 38)
	sparkV.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	sparkV.BorderSizePixel = 0
	sparkV.ZIndex = 28
	sparkV.Parent = world

	TweenService:Create(sparkH, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 130, 0, 0), BackgroundTransparency = 1 }):Play()
	TweenService:Create(sparkV, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 0, 0, 130), BackgroundTransparency = 1 }):Play()
	Debris:AddItem(sparkH, 0.18)
	Debris:AddItem(sparkV, 0.18)

	-- Damage Number Popup
	local dmgLbl = Instance.new("TextLabel")
	dmgLbl.Size = UDim2.new(0, 120, 0, 30)
	dmgLbl.Position = UDim2.new(0, m.x + math.random(-15, 15), 0, m.y - 35)
	dmgLbl.BackgroundTransparency = 1
	dmgLbl.Font = Enum.Font.Arcade
	dmgLbl.TextSize = 26
	dmgLbl.TextColor3 = (dmg > 20000) and Color3.fromRGB(255, 235, 60) or Color3.fromRGB(240, 245, 255)
	dmgLbl.TextStrokeColor3 = Color3.fromRGB(20, 15, 5)
	dmgLbl.TextStrokeTransparency = 0
	dmgLbl.Text = tostring(dmg)
	dmgLbl.ZIndex = 30
	dmgLbl.Parent = world

	TweenService:Create(dmgLbl, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = dmgLbl.Position + UDim2.new(0, 0, 0, -48),
		TextTransparency = 1
	}):Play()
	Debris:AddItem(dmgLbl, 0.5)

	-- Knockback clamped to arena
	m.x = math.clamp(m.x + p.facing * 28, m.minX, m.maxX)

	if m.hp <= 0 then
		m.isAlive = false
		p.kills += 1
		p.coins += 45
		p.runCoins += 45
		if coinText then coinText.Text = tostring(p.coins) end
		if killText then killText.Text = tostring(p.kills) end
		if CombatTactics.Has("surge_siphon") > 0 then
			CombatTactics.AddMP(15 * CombatTactics.Has("surge_siphon"), world, p.x, p.y)
			p.hp = math.min(p.maxHp, p.hp + 8 * CombatTactics.Has("surge_siphon"))
			updateHealthHUD()
		end
		if CombatTactics.HasSynergy("ICE") and (m.chillTimer or 0) > 0 and world then
			CombatTactics.SpawnBurstRing(world, m.x + m.w * 0.5, m.y + m.h * 0.5, Color3.fromRGB(103, 232, 249), 150)
			for _, m2 in ipairs(mobs) do
				if m2 ~= m and m2.isAlive and math.abs(m2.x - m.x) < 140 then
					Engine2D.DamageMob(m2, 14000)
				end
			end
		end
		if p.kills % 4 == 0 and not CombatTactics.IsDraftOpen() then
			p.isPaused = true
			CombatTactics.ShowDraft(function(tac)
				p.isPaused = false
				if world then
					CombatTactics.SpawnFloatingText(world, p.x + 48, p.y - 16, "TACTIC: " .. tac.name, tac.color)
				end
			end)
		end

		-- Drop 3 XP Orbs on Enemy Death
		for o = 1, 3 do
			spawnXPOrb(m.x + m.w * 0.5, m.y + m.h * 0.5, 40)
		end

		-- Crimson Vow T2: Lifesteal on Kill
		if skills.crimson.t2 > 0 then
			local heal = skills.crimson.t2 * 12
			p.hp = math.min(p.maxHp, p.hp + heal)
			updateHealthHUD()
			local hLbl = Instance.new("TextLabel")
			hLbl.Size = UDim2.new(0, 90, 0, 24)
			hLbl.Position = UDim2.new(0, p.x + 10, 0, p.y - 24)
			hLbl.BackgroundTransparency = 1
			hLbl.Font = Enum.Font.Arcade
			hLbl.TextSize = 16
			hLbl.TextColor3 = Color3.fromRGB(74, 222, 128)
			hLbl.TextStrokeColor3 = Color3.fromRGB(10, 20, 12)
			hLbl.TextStrokeTransparency = 0
			hLbl.Text = string.format("+%d HP", heal)
			hLbl.ZIndex = 31
			hLbl.Parent = world
			TweenService:Create(hLbl, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = hLbl.Position + UDim2.new(0, 0, 0, -34),
				TextTransparency = 1
			}):Play()
			Debris:AddItem(hLbl, 0.52)
		end

		m.frame.Visible = false

		-- Fast 2s respawn for continuous hack-and-slash
		task.delay(2.0, function()
			if p.zone ~= "dungeon" then return end
			m.hp = m.maxHp
			m.isAlive = true
			m.hitTilt = 0
			if m.frame then
				m.frame.Visible = true
				m.frame.Rotation = 0
				m.frame.Position = UDim2.new(0, m.x, 0, m.y)
				if m.hpFill then m.hpFill.Size = UDim2.new(1, 0, 1, 0) end
			end
		end)
	end
end

-- ========================================================
-- 7. MAIN GAME LOOP (SWEPT COLLISION, SMOOTH MOVEMENT & CAMERA)
-- ========================================================
function Engine2D.Update(dt)
	if p.isPaused then return end
	-- Clamp dt to prevent tunneling/phasing on lag spikes
	dt = math.min(dt, 0.05)

	if p.parryTimer > 0 then p.parryTimer = math.max(0, p.parryTimer - dt) end
	if p.parryCooldown > 0 then p.parryCooldown = math.max(0, p.parryCooldown - dt) end

	if p.invulnTimer > 0 then
		p.invulnTimer = math.max(0, p.invulnTimer - dt)
	end

	if anim.hitStopTimer > 0 then
		anim.hitStopTimer -= dt
		return
	end

	local now = tick()
	if anim.isHurting and now > anim.hurtEndTime then
		anim.isHurting = false
	end
	if anim.isAttacking and now > anim.attackEndTime then
		anim.isAttacking = false
	end

	local moveX = p.dpadX
	if not anim.isHurting and not (anim.isAttacking and p.grounded) then
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			moveX = -1
		elseif UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			moveX = 1
		end
	else
		moveX = 0
	end

	if moveX ~= 0 then
		p.facing = moveX
	end

	-- Frame-by-frame Anime Sprite Animation (Hurt 2f / Attack 6f / Idle 4f / Run 4f smooth)
	anim.frameTimer += dt
	if playerWeaponImg and not anim.isAttacking then
		if p.classId ~= "Knight" and p.classId ~= "GrandTemplar" then
			playerWeaponImg.ZIndex = 20
			playerWeaponImg.AnchorPoint = Vector2.new(0.5, 0.5)
			playerWeaponImg.Position = UDim2.new(0, (p.facing == 1) and 44 or 52, 0, 52)
			playerWeaponImg.Rotation = (p.facing == 1) and 175 or 95
			playerWeaponImg.ImageTransparency = 0
			playerWeaponImg.Visible = true
		else
			playerWeaponImg.Visible = false
		end
	end
	if playerOffhandImg and not anim.isAttacking then
		if p.classId == "AstralVanguard" then
			playerOffhandImg.ZIndex = 20
			playerOffhandImg.AnchorPoint = Vector2.new(0.5, 0.5)
			playerOffhandImg.Position = UDim2.new(0, (p.facing == 1) and 46 or 50, 0, 52)
			playerOffhandImg.Rotation = (p.facing == 1) and 95 or 175
			playerOffhandImg.ImageTransparency = 0
			playerOffhandImg.Visible = true
		else
			playerOffhandImg.Visible = false
		end
	end
	if playerShieldFrame then
		playerShieldFrame.Visible = false
	end
	local targetFrame: GuiObject? = nil
	local evoScaled = true
	local atkBodyTilt, atkBodyOffX, atkBodyOffY, atkBodyW, atkBodyH = 0, 0, 0, evoScaled and 96 or 80, evoScaled and 82 or 80
	if anim.isHurting then
		local hurtEl = now - anim.hurtStartTime
		local hIdx = (hurtEl < 0.16) and 1 or 2
		hIdx = math.clamp(hIdx, 1, #hurtRight)
		targetFrame = (p.facing == 1) and hurtRight[hIdx] or hurtLeft[hIdx]
	elseif p.parryTimer > 0 and p.classId == "GrandTemplar" and evoParryRight[1] then
		local pProg = math.clamp(1 - (p.parryTimer / 0.42), 0, 0.999)
		local pIdx = math.clamp(math.floor(pProg * 4) + 1, 1, 4)
		targetFrame = (p.facing == 1) and evoParryRight[pIdx] or evoParryLeft[pIdx]
		atkBodyW, atkBodyH = 88, 82
		if playerWeaponImg then playerWeaponImg.Visible = false end
		if playerShieldFrame then playerShieldFrame.Visible = false end
	elseif anim.isAttacking then
		local dur = math.max(0.08, anim.attackEndTime - anim.attackStartTime)
		local prog = math.clamp((now - anim.attackStartTime) / dur, 0, 0.999)
		local seq
		if anim.comboIndex == 4 or anim.comboIndex == 6 then
			seq = (p.facing == 1) and heavyRight or heavyLeft
		elseif anim.comboIndex == 2 or anim.comboIndex == 5 then
			seq = (p.facing == 1) and dashAtkRight or dashAtkLeft
		else
			seq = (p.facing == 1) and atkRight or atkLeft
		end
		-- Non-linear anime attack pacing: snappy windup (0.16), explosive strike (0.36), heavy follow (0.64), smooth recovery
		local fIdx = 4
		local segT = 0
		if prog < 0.16 then
			fIdx = 1
			segT = prog / 0.16
			atkBodyTilt = -6 * p.facing * (1 - segT * 0.4)
			atkBodyOffX = -3 * p.facing
			atkBodyW, atkBodyH = 78, 82
		elseif prog < 0.36 then
			fIdx = 2
			segT = (prog - 0.16) / 0.20
			local whip = 1 - (1 - segT) * (1 - segT)
			atkBodyTilt = (8 * whip - 2 * (1 - whip)) * p.facing
			atkBodyOffX = (6 * whip) * p.facing
			atkBodyW, atkBodyH = math.round(80 + 5 * whip), math.round(80 - 3 * whip)
		elseif prog < 0.64 then
			fIdx = 3
			segT = (prog - 0.36) / 0.28
			atkBodyTilt = (8 * (1 - segT * 0.6)) * p.facing
			atkBodyOffX = (6 - 2 * segT) * p.facing
			atkBodyW, atkBodyH = math.round(84 - 3 * segT), math.round(77 + 2 * segT)
		else
			fIdx = 4
			segT = (prog - 0.64) / 0.36
			local ease = 1 - (1 - segT) * (1 - segT)
			atkBodyTilt = (3.2 * (1 - ease)) * p.facing
			atkBodyOffX = (4 * (1 - ease)) * p.facing
			atkBodyW, atkBodyH = math.round(81 - ease), math.round(79 + ease)
		end
		if evoAtkRight[1] then
			local atkArr = (p.facing == 1) and evoAtkRight or evoAtkLeft
			local jumpArr = (p.facing == 1) and evoJumpRight or evoJumpLeft
			local cIdx = anim.comboIndex
			local cSlot = math.clamp(cIdx, 1, 4)
			local comboArr = (p.facing == 1) and evoComboRight[cSlot] or evoComboLeft[cSlot]
			local comboSeq
			if anim.isAirAttack then
				local c3 = (p.facing == 1) and evoComboRight[3] or evoComboLeft[3]
				local c4 = (p.facing == 1) and evoComboRight[4] or evoComboLeft[4]
				comboSeq = { c3[2] or atkArr[2], c4[2] or atkArr[3], c4[3] or atkArr[4], jumpArr[2] or c4[4] or atkArr[6] }
				atkBodyTilt = 14 * p.facing * math.sin(prog * math.pi)
				atkBodyOffX = 6 * p.facing * math.sin(prog * math.pi)
				atkBodyOffY = -6 * math.sin(prog * math.pi)
				atkBodyW, atkBodyH = 104, 86
			else
				comboSeq = (comboArr and comboArr[1]) and comboArr or { atkArr[1], atkArr[2], atkArr[3], atkArr[6] }
			if cIdx == 1 then
				atkBodyTilt = 5 * p.facing * (1 - prog)
				atkBodyOffX = 6 * p.facing * math.sin(prog * math.pi)
				atkBodyW, atkBodyH = 98, 84
			elseif cIdx == 2 then
				atkBodyOffY = -math.sin(prog * math.pi) * 6
				atkBodyOffX = 8 * p.facing * math.sin(prog * math.pi)
				atkBodyTilt = -5 * p.facing * math.sin(prog * math.pi)
				atkBodyW, atkBodyH = 98, 86
			elseif cIdx == 3 then
				atkBodyOffX = 12 * p.facing * math.sin(prog * math.pi)
				atkBodyOffY = 2
				atkBodyTilt = 6 * p.facing * math.sin(prog * math.pi)
				atkBodyW, atkBodyH = 104, 82
			else
				if p.classId == "AstralVanguard" then
					atkBodyOffX = 8 * p.facing * math.sin(prog * math.pi)
					atkBodyOffY = 0
					atkBodyTilt = 3 * p.facing * math.sin(prog * math.pi)
					atkBodyW, atkBodyH = 130, 84
				elseif prog < 0.45 then
					atkBodyOffY = -math.sin((prog / 0.45) * math.pi) * 14
					atkBodyTilt = -6 * p.facing
					atkBodyW, atkBodyH = 96, 88
				else
					atkBodyOffY = 3 * (1 - prog)
					atkBodyTilt = 8 * p.facing * (1 - prog)
					atkBodyW, atkBodyH = 104, 82
				end
			end
			if p.classId == "GrandTemplar" and not anim.isAirAttack then
				if cIdx >= 4 then
					atkBodyOffX = 8 * p.facing * math.sin(prog * math.pi)
					atkBodyOffY = 0
					atkBodyTilt = 3 * p.facing * math.sin(prog * math.pi)
					atkBodyW, atkBodyH = 110, 82
				else
					atkBodyW, atkBodyH = 84, 72
				end
			end
			end
			local sIdx = math.clamp(math.floor(prog * #comboSeq) + 1, 1, #comboSeq)
			targetFrame = comboSeq[sIdx]
			if playerWeaponImg then playerWeaponImg.Visible = false end
			if playerOffhandImg then playerOffhandImg.Visible = false end
			if playerShieldFrame then playerShieldFrame.Visible = false end
		else
			targetFrame = seq[fIdx]
		end
		if playerWeaponImg and p.classId == "Knight" and not evoAtkRight[1] then
			local cSet = WEAPON_ATTACK_POSES[anim.comboIndex] or WEAPON_ATTACK_POSES[1]
			local wpA = cSet[fIdx] or cSet[1]
			local wpB = cSet[math.min(fIdx + 1, #cSet)] or wpA
			local lerpT = (fIdx < 4) and (1 - (1 - segT) * (1 - segT)) or (segT * 0.45)
			local ix = wpA[1] + (wpB[1] - wpA[1]) * lerpT
			local iy = wpA[2] + (wpB[2] - wpA[2]) * lerpT
			local ir = wpA[3] + (wpB[3] - wpA[3]) * lerpT
			local wx = ((p.facing == 1) and ix or (96 - ix)) + atkBodyOffX
			local rot = (p.facing == 1) and ir or -ir
			local rad = math.rad(rot)
			local gripOff = 15.625
			local cx = wx + math.sin(rad) * gripOff
			local cy = iy - math.cos(rad) * gripOff
			playerWeaponImg.Position = UDim2.new(0, math.round(cx), 0, math.round(cy))
			playerWeaponImg.Rotation = rot
			playerWeaponImg.ImageTransparency = 0
			playerWeaponImg.Visible = true
			if playerOffhandImg then
				if p.classId == "AstralVanguard" then
					local offRot = -rot * 0.75 + (p.facing * 24)
					playerOffhandImg.Position = UDim2.new(0, math.round(cx - p.facing * 12), 0, math.round(cy + 4))
					playerOffhandImg.Rotation = offRot
					playerOffhandImg.ImageTransparency = 0
					playerOffhandImg.Visible = true
				else
					playerOffhandImg.Visible = false
				end
			end
			if playerShieldFrame and p.classId == "GrandTemplar" then
				local bashOff = (anim.comboIndex == 4 or anim.comboIndex == 5) and (p.facing * 14) or 0
				playerShieldFrame.Position = UDim2.new(0, ((p.facing == 1) and 58 or 22) + bashOff, 0, 44)
				playerShieldFrame.Visible = true
			end
		end
	elseif p.isDashing and evoEvadeRight[1] then
		local dIdx = (anim.frameIdx % 2) + 1
		targetFrame = (p.facing == 1) and evoEvadeRight[dIdx] or evoEvadeLeft[dIdx]
		atkBodyTilt = 8 * p.facing
	elseif not p.grounded then
		local jumpIdx = (p.vy < 0) and 1 or 2
		targetFrame = (evoJumpRight[1]) and ((p.facing == 1) and evoJumpRight[jumpIdx] or evoJumpLeft[jumpIdx]) or ((p.facing == 1) and walkRight[jumpIdx] or walkLeft[jumpIdx])
	elseif moveX ~= 0 then
		-- Run cycle: 4 distinct frames
		if anim.state ~= "run" then
			anim.state = "run"
			anim.frameIdx = 1
			anim.frameTimer = 0
		end
		if anim.frameTimer >= 0.068 then
			anim.frameTimer = 0
			anim.frameIdx = (anim.frameIdx % #walkRight) + 1
		end
		if evoRunRight[1] then
			local idx4 = ((anim.frameIdx - 1) % #evoRunRight) + 1
			targetFrame = (p.facing == 1) and evoRunRight[idx4] or evoRunLeft[idx4]
			atkBodyTilt = 5 * p.facing
			atkBodyW, atkBodyH = 96, 82
		else
			local idx = math.clamp(anim.frameIdx, 1, #walkRight)
			targetFrame = (p.facing == 1) and walkRight[idx] or walkLeft[idx]
		end
	else
		if anim.state ~= "idle" then
			anim.state = "idle"
			anim.frameIdx = 1
			anim.frameTimer = 0
		end
		if anim.frameTimer >= 0.15 then
			anim.frameTimer = 0
			anim.frameIdx = (anim.frameIdx % #idleRight) + 1
		end
		if evoIdleRight[1] then
			local idx4 = ((anim.frameIdx - 1) % #evoIdleRight) + 1
			targetFrame = (p.facing == 1) and evoIdleRight[idx4] or evoIdleLeft[idx4]
		else
			local idx = math.clamp(anim.frameIdx, 1, #idleRight)
			targetFrame = (p.facing == 1) and idleRight[idx] or idleLeft[idx]
		end
	end
	-- Hide previous overlap frame once activeFrame is loaded (prevents GPU decode blink)
	if anim.prevFrame and anim.prevFrame ~= anim.activeFrame then
		local aImg = anim.activeFrame :: ImageLabel?
		if not aImg or aImg.IsLoaded then
			local pImg = anim.prevFrame :: ImageLabel
			pImg.ImageTransparency = 1
			pImg.ZIndex = 21
			pImg.Rotation = 0
			pImg.Size = UDim2.new(0, 80, 0, 80)
			pImg.Position = UDim2.new(0, 8, 0, 20)
			anim.prevFrame = nil
		end
	end
	-- Switch frame only once target texture IsLoaded, keeping old frame underneath until loaded
	if targetFrame and targetFrame ~= anim.activeFrame then
		local tImg = targetFrame :: ImageLabel
		if tImg.IsLoaded then
			tImg.ZIndex = 22
			tImg.ImageTransparency = 0
			if anim.activeFrame then
				if anim.prevFrame and anim.prevFrame ~= anim.activeFrame then
					(anim.prevFrame :: ImageLabel).ImageTransparency = 1
				end
				(anim.activeFrame :: ImageLabel).ZIndex = 21
				anim.prevFrame = anim.activeFrame
			end
			anim.activeFrame = targetFrame
		end
	end

	-- Invulnerability: Alpha pulse + Dynamic 2D Character Shader Lighting + Attack Lean/Squash
	if anim.activeFrame then
		local activeImg = anim.activeFrame :: ImageLabel
		activeImg.Rotation = atkBodyTilt
		activeImg.Size = UDim2.new(0, atkBodyW, 0, atkBodyH)
		activeImg.Position = UDim2.new(0, math.round(8 + atkBodyOffX + (80 - atkBodyW) * 0.5), 0, math.round(20 + atkBodyOffY + (80 - atkBodyH)))
		if p.invulnTimer > 0 and not anim.isHurting then
			local alpha = 0.65 + 0.35 * math.sin(now * 18)
			activeImg.ImageTransparency = 1 - alpha
			activeImg.Visible = true
		else
			activeImg.ImageTransparency = 0
			activeImg.Visible = true
		end

		if not anim.isHurting then
			local cx = p.x + 48
			local targetTint = Color3.fromRGB(238, 242, 255) -- Crisp bright anime character visibility
			local rimCol = Color3.fromRGB(190, 225, 255)
			if anim.isAttacking then
				targetTint = Color3.fromRGB(255, 255, 255)
			elseif p.zone == "village" then
				if math.abs(cx - 1422) < 95 then
					targetTint = Color3.fromRGB(190, 255, 238)
					rimCol = Color3.fromRGB(45, 212, 191)
				else
					for _, lx in ipairs({ 177, 284, 574, 684, 779, 954, 1058, 1276 }) do
						if math.abs(cx - lx) < 72 then
							targetTint = Color3.fromRGB(255, 234, 198)
							rimCol = Color3.fromRGB(255, 208, 120)
							break
						end
					end
				end
			else
				for _, lx in ipairs({ 220, 560, 900, 1240, 1580 }) do
					if math.abs(cx - lx) < 85 then
						targetTint = Color3.fromRGB(255, 234, 195)
						rimCol = Color3.fromRGB(253, 224, 110)
						break
					end
				end
			end
			activeImg.ImageColor3 = activeImg.ImageColor3:Lerp(targetTint, math.clamp(dt * 10, 0, 1))
			local pLight = playerFrame and playerFrame:FindFirstChild("PlayerRimLight") :: ImageLabel?
			if pLight then
				pLight.ImageColor3 = pLight.ImageColor3:Lerp(rimCol, math.clamp(dt * 8, 0, 1))
			end
		end
	end

	-- Velocity & Dash/Lunge Physics
	if p.isDashing then
		p.vx = p.facing * DASH_SPEED
		p.vy = 0
		anim.targetTilt = p.facing * 14
		anim.afterimageTimer += dt
		if anim.afterimageTimer >= 0.035 then
			anim.afterimageTimer = 0
			spawnAnimeAfterimage(p.x, p.y, Color3.fromRGB(56, 189, 248))
		end
		if now - p.dashTimer > DASH_DURATION then
			p.isDashing = false
		end
	else
		p.vx = (moveX * WALK_SPEED) + p.lungeVx
		p.lungeVx *= math.max(0, 1 - dt * 13)
		if math.abs(p.lungeVx) < 5 then p.lungeVx = 0 end
		p.vy += GRAVITY * dt
	end

	local prevFeet = p.y + p.h
	p.x += p.vx * dt
	p.y += p.vy * dt
	local playerFeet = p.y + p.h

	-- Swept Platform Collision (Never clips/tembus through bridge or platforms)
	p.grounded = false
	for _, plat in ipairs(platforms) do
		if (p.zone == "dungeon" or plat.typ == "bridge") and p.x + p.w > plat.x and p.x < plat.x + plat.w then
			if plat.typ == "bridge" then
				if playerFeet >= plat.y then
					p.y = plat.y - p.h
					p.vy = 0
					p.grounded = true
					p.jumpsLeft = MAX_JUMPS
					break
				end
			else
				if p.vy >= 0 and prevFeet <= plat.y + 12 and playerFeet >= plat.y then
					p.y = plat.y - p.h
					p.vy = 0
					p.grounded = true
					p.jumpsLeft = MAX_JUMPS
					break
				end
			end
		end
	end

	-- Landing dip + dust
	if p.grounded and not anim.wasGrounded then
		anim.landDip = 6
		spawnPixelDust(p.x + 48, p.y + p.h, p.facing)
	end
	anim.wasGrounded = p.grounded
	anim.landDip *= math.max(0, 1 - dt * 16)

	-- Arena bounds
	p.x = math.clamp(p.x, 20, 1820)
	if p.y > 700 then
		p.x = 350
		p.y = 390
		p.vy = 0
	end

	-- Procedural Animation States (Smooth natural anime lean & step bob)
	local footAlignY = 0
	if p.grounded then
		if anim.isHurting then
			anim.targetTilt = -p.facing * 8
		elseif anim.isAttacking then
			anim.targetTilt = p.facing * 5
		elseif moveX ~= 0 then
			anim.walkCycle += dt * 14
			anim.targetTilt = p.facing * 2
			footAlignY = 0
			anim.dustTimer += dt
			if anim.dustTimer >= 0.16 then
				anim.dustTimer = 0
				spawnPixelDust(p.x + (p.facing == 1 and 26 or 66), p.y + p.h + 2, p.facing)
			end
		else
			anim.walkCycle = 0
			anim.targetTilt = 0
			footAlignY = 0
		end
	else
		anim.walkCycle = 0
		anim.targetTilt = anim.isHurting and (-p.facing * 8) or (p.facing * 3)
	end

	-- Smooth Spring Damping
	anim.tilt += (anim.targetTilt - anim.tilt) * math.clamp(dt * 12, 0, 1)
	if playerSword then
		playerSword.Visible = false
	end

	-- Update Player Frame (Boots flush with platform top)
	if playerFrame then
		playerFrame.Size = UDim2.new(0, p.w, 0, p.h)
		playerFrame.Position = UDim2.new(0, math.floor(p.x), 0, math.floor(p.y + footAlignY + (anim.landDip * 0.4)))
		playerFrame.Rotation = anim.tilt
		local sh = playerFrame:FindFirstChild("PixelShadow") :: Frame?
		if sh then sh.Visible = p.grounded end
	end

	if p.ultCooldown > 0 then p.ultCooldown = math.max(0, p.ultCooldown - dt) end

	-- Village Safe Zone Proximity Prompt
	if p.zone == "village" then
		nearestInteractable = nil
		local bestDist = 95
		for _, item in ipairs(villageInteractables) do
			local d = math.abs((p.x + p.w * 0.5) - item.x)
			if d < bestDist then
				bestDist = d
				nearestInteractable = item
			end
		end
		if interactPrompt and interactPromptLbl then
			if nearestInteractable then
				interactPrompt.Visible = true
				interactPrompt.Position = UDim2.new(0, nearestInteractable.x - 150, 0, 340)
				interactPromptLbl.Text = nearestInteractable.label
			else
				interactPrompt.Visible = false
			end
		end
	end

	CombatTactics.Tick(now)
	-- Update Mobs & BBEE Telegraphed Combat (Dungeon Only!)
	if p.zone == "dungeon" then
	for _, m in ipairs(mobs) do
		if m.isAlive and m.frame then
			if (m.chillTimer or 0) > 0 then m.chillTimer -= dt end
			if (m.burnTimer or 0) > 0 then
				m.burnTimer -= dt
				m.burnTick = (m.burnTick or 0) + dt
				local burnInterval = CombatTactics.HasSynergy("FIRE") and 0.22 or 0.42
				if m.burnTick >= burnInterval then
					m.burnTick = 0
					Engine2D.DamageMob(m, 4800 * math.max(1, CombatTactics.Has("burn_blaze")))
				end
			end
			-- Juggle vertical physics
			if (m.vy or 0) ~= 0 or (m.baseY and m.y < m.baseY) then
				m.baseY = m.baseY or m.y
				m.vy = (m.vy or 0) + 950 * dt
				m.y += m.vy * dt
				if m.y >= m.baseY then
					m.y = m.baseY
					m.vy = 0
				end
			end
			local chillMult = ((m.chillTimer or 0) > 0) and 0.45 or 1.0
			if m.hitStun > 0 then
				m.hitStun -= dt
			elseif (m.atkWindup or 0) > 0 then
				m.atkWindup -= dt
				if m.atkWindup <= 0 then
					local pxC, pyC = p.x + p.w * 0.5, p.y + p.h * 0.5
					local mxC, myC = m.x + m.w * 0.5, m.y + m.h * 0.5
					if p.invulnTimer <= 0 and not p.isDashing and math.abs(pxC - mxC) < 58 and math.abs(pyC - myC) < 54 then
						Engine2D.TakeDamage(m)
					end
				end
			else
				if m.x <= m.minX then m.dir = 1 elseif m.x >= m.maxX then m.dir = -1 end
				m.curSpeed += ((m.dir * m.speed * chillMult) - m.curSpeed) * math.clamp(dt * 6, 0, 1)
				m.x += m.curSpeed * dt
			end
			m.hitTilt = (m.hitTilt or 0) * math.max(0, 1 - dt * 14)
			local mBob = math.sin(now * 7) * 2
			m.frame.Position = UDim2.new(0, math.floor(m.x), 0, math.floor(m.y + mBob))
			m.frame.Rotation = m.hitTilt

			-- Start 0.40s Red '!' Telegraph when close to player (allows Perfect Evade & Parry!)
			if m.hitStun <= 0 and (m.atkWindup or 0) <= 0 and p.invulnTimer <= 0 then
				local pxC, pyC = p.x + p.w * 0.5, p.y + p.h * 0.5
				local mxC, myC = m.x + m.w * 0.5, m.y + m.h * 0.5
				if math.abs(pxC - mxC) < 48 and math.abs(pyC - myC) < 52 then
					m.atkWindup = 0.40
					CombatTactics.SpawnFloatingText(world, mxC, m.y - 28, "!", Color3.fromRGB(248, 113, 113))
				end
			end
		end
	end

	end

	-- Update XP Orbs (Gravity + Magnetize + Collect)
	for i = #xpOrbs, 1, -1 do
		local orb = xpOrbs[i]
		orb.vy += 650 * dt
		orb.x += orb.vx * dt
		orb.y += orb.vy * dt
		orb.vx *= math.max(0, 1 - dt * 4)
		if orb.y >= 466 then
			orb.y = 466
			orb.vy = 0
		end
		local dx = (p.x + p.w * 0.5) - orb.x
		local dy = (p.y + p.h * 0.6) - orb.y
		local dist = math.sqrt(dx * dx + dy * dy)
		if dist < 150 and dist > 1 then
			orb.x += (dx / dist) * 340 * dt
			orb.y += (dy / dist) * 340 * dt
		end
		orb.frame.Position = UDim2.new(0, math.floor(orb.x), 0, math.floor(orb.y))
		if dist < 34 then
			grantXP(orb.xp)
			orb.frame:Destroy()
			table.remove(xpOrbs, i)
		end
	end

	-- Update Vanguard Blue Energy Waves
	for i = #energyWaves, 1, -1 do
		local wv = energyWaves[i]
		wv.life -= dt
		wv.x += wv.vx * dt
		wv.frame.Position = UDim2.new(0, math.floor(wv.x), 0, math.floor(wv.y))
		for _, m in ipairs(mobs) do
			if m.isAlive and not wv.hitIds[m.id] then
				if math.abs((m.x + m.w * 0.5) - (wv.x + 12)) < 42 and math.abs((m.y + m.h * 0.5) - (wv.y + 24)) < 54 then
					wv.hitIds[m.id] = true
					Engine2D.DamageMob(m, math.floor(14000 * skills.vanguard.t2))
				end
			end
		end
		if wv.life <= 0 then
			wv.frame:Destroy()
			table.remove(energyWaves, i)
		end
	end

	-- Smooth 2D Camera Follow + Micro Screen-Shake
	local viewW = canvas.AbsoluteSize.X > 0 and canvas.AbsoluteSize.X or 1280
	local viewH = canvas.AbsoluteSize.Y > 0 and canvas.AbsoluteSize.Y or 720
	local lookahead = p.facing * 65
	local targetCamX = math.clamp(p.x + lookahead - (viewW * 0.4), 0, math.max(0, 1860 - viewW))
	local targetCamY = math.clamp(p.y - (viewH * 0.55), 0, math.max(0, 800 - viewH))

	camX += (targetCamX - camX) * math.clamp(dt * 8, 0, 1)
	camY += (targetCamY - camY) * math.clamp(dt * 8, 0, 1)

	local sx, sy = 0, 0
	if anim.shakeMag > 0.2 then
		sx = (math.random() - 0.5) * 2 * anim.shakeMag
		sy = (math.random() - 0.5) * 2 * anim.shakeMag
		anim.shakeMag *= math.max(0, 1 - dt * 18)
	else
		anim.shakeMag = 0
	end

	if world then
		world.Position = UDim2.new(0, -math.floor(camX + sx), 0, -math.floor(camY + sy))
	end
	if villageBgRef and p.zone == "village" then
		local bgPos = UDim2.new(0, -100 + math.floor(camX * 0.65), 0, 0)
		villageBgRef.Position = bgPos
		if villageSkyLightsRef then
			villageSkyLightsRef.Position = bgPos
		end
	end
end

return Engine2D
