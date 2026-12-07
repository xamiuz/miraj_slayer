local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Combat2DController = {}

local Movement2DController: any = nil
local CameraController2D: any = nil

local comboStep = 0
local lastAttackTime = 0
local COMBO_RESET_DELAY = 0.75

local comboCount = 0
local lastComboTime = 0
local onComboChangedCallbacks = {}

function Combat2DController.OnComboChanged(cb: (hits: number) -> ())
	table.insert(onComboChangedCallbacks, cb)
end

function Combat2DController.Init(movementCtrl, cameraCtrl)
	Movement2DController = movementCtrl
	CameraController2D = cameraCtrl
	print("[Combat2DController] Initializing 1:1 Dungeon Slasher Combat...")

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Combat2DController.ExecutePixelSlash()
		end
	end)
end

-- ========================================================
-- 1. PURPLE CRESCENT SLASH AURA DOME (From Screenshot)
-- ========================================================
function Combat2DController.SpawnPurpleAuraDome(centerPos: Vector3, facing: number)
	-- Outer Radiant Purple Dome
	local domeRadius = 4.2
	local auraColor = Color3.fromRGB(225, 45, 205) -- Radiant Magenta / Purple
	local auraOuter = Color3.fromRGB(150, 25, 175)

	-- Spans stepped pixel arc dome
	for i = 0, 7 do
		local angle = math.rad(15 + i * 22)
		local px = math.cos(angle) * domeRadius * facing
		local py = math.sin(angle) * (domeRadius * 0.95)

		local block = Instance.new("Part")
		block.Name = "PurpleAuraBlock"
		block.Size = Vector3.new(1.8, 1.2, 0.25)
		block.Position = centerPos + Vector3.new(px, py + 0.5, 0)
		block.Color = (i % 2 == 0) and auraColor or auraOuter
		block.Material = Enum.Material.Neon
		block.CanCollide = false
		block.Anchored = true
		block.Parent = Workspace

		local tw = TweenService:Create(block, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.new(2.4, 1.8, 0.25),
			Position = block.Position + Vector3.new(px * 0.3, py * 0.3, 0)
		})
		tw:Play()
		Debris:AddItem(block, 0.2)
	end
end

-- ========================================================
-- 2. GROUND FLAME WAVE PROJECTILE (From Screenshot)
-- ========================================================
function Combat2DController.SpawnGroundFlameWave(startPos: Vector3, facing: number)
	local flamePos = startPos + Vector3.new(facing * 2.0, -1.2, 0)

	task.spawn(function()
		local stepDist = 3.2 * facing
		local maxSteps = 8

		for step = 1, maxSteps do
			local currentX = flamePos.X + (step * stepDist)
			local waveCenter = Vector3.new(currentX, flamePos.Y, 0)

			-- Jagged fire teeth blocks (yellow core, orange edge)
			for j = 1, 3 do
				local tooth = Instance.new("Part")
				tooth.Name = "FlameWaveTooth"
				tooth.Size = Vector3.new(1.6, 1.2 + j * 0.6, 0.3)
				tooth.Position = waveCenter + Vector3.new(j * 0.5 * facing, (j * 0.4), 0)
				tooth.Color = (j == 1) and Color3.fromRGB(255, 235, 60) or Color3.fromRGB(255, 120, 20)
				tooth.Material = Enum.Material.Neon
				tooth.CanCollide = false
				tooth.Anchored = true
				tooth.Parent = Workspace

				local tw = TweenService:Create(tooth, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
					Size = tooth.Size * 1.3
				})
				tw:Play()
				Debris:AddItem(tooth, 0.22)
			end

			-- Detect hits on monsters along the flame wave path
			local monstersFolder = Workspace:FindFirstChild("Monsters")
			if monstersFolder then
				for _, mob in ipairs(monstersFolder:GetChildren()) do
					if mob:IsA("Model") and mob.PrimaryPart then
						local mPos = mob.PrimaryPart.Position
						if math.abs(mPos.X - currentX) < 2.5 and math.abs(mPos.Y - waveCenter.Y) < 4.0 then
							local mobHum = mob:FindFirstChildOfClass("Humanoid")
							if mobHum and mobHum.Health > 0 then
								local burnDmg = math.random(35, 65)
								mobHum:TakeDamage(burnDmg)
								Combat2DController.SpawnPixelDamageText(mPos, burnDmg, false)
								Combat2DController.SpawnPixelSparks(mPos, Color3.fromRGB(255, 160, 30))
							end
						end
					end
				end
			end

			task.wait(0.04)
		end
	end)
end

function Combat2DController.ExecutePixelSlash()
	local now = tick()
	local char = player.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	if now - lastAttackTime > COMBO_RESET_DELAY then
		comboStep = 1
	else
		comboStep = (comboStep % 3) + 1
	end
	lastAttackTime = now

	local facing = Movement2DController and Movement2DController.GetFacingDirection() or 1
	local isAirborne = math.abs(hrp.AssemblyLinearVelocity.Y) > 2.5

	-- Combo Colors
	local slashColor = Color3.fromRGB(225, 45, 205) -- Purple aura like screenshot!
	local dmgMultiplier = 1.0

	if isAirborne then
		slashColor = Color3.fromRGB(255, 75, 170)
		dmgMultiplier = 1.4
	elseif comboStep == 2 then
		slashColor = Color3.fromRGB(200, 60, 255)
		dmgMultiplier = 1.3
	elseif comboStep == 3 then
		slashColor = Color3.fromRGB(255, 210, 40)
		dmgMultiplier = 2.0
		if CameraController2D then
			CameraController2D.Shake(0.35, 0.18)
		end
	end

	-- 1. Spawn Purple Crescent Aura Dome (Directly from screenshot!)
	Combat2DController.SpawnPurpleAuraDome(hrp.Position, facing)

	-- 2. Spawn Ground Flame Wave Projectile (Directly from screenshot!)
	Combat2DController.SpawnGroundFlameWave(hrp.Position, facing)

	-- 3. Spawn Stepped Pixel Slash Arc
	local slashCenter = hrp.Position + Vector3.new(facing * 3.2, isAirborne and -0.6 or 0.2, 0)
	local segmentCount = (comboStep == 3) and 6 or 4
	local baseBlockSize = (comboStep == 3) and Vector3.new(1.8, 1.4, 0.3) or Vector3.new(1.5, 1.1, 0.3)

	for i = 1, segmentCount do
		local angle = math.rad(-35 + (i - 1) * 25)
		local offsetX = math.cos(angle) * (1.8 + i * 0.4) * facing
		local offsetY = math.sin(angle) * (1.8 + i * 0.4)

		local block = Instance.new("Part")
		block.Name = "PixelSlashBlock"
		block.Size = baseBlockSize
		block.Position = slashCenter + Vector3.new(offsetX, offsetY, 0)
		block.Color = slashColor
		block.Material = Enum.Material.Neon
		block.CanCollide = false
		block.Anchored = true
		block.Parent = Workspace

		local tw = TweenService:Create(block, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = baseBlockSize * 1.4
		})
		tw:Play()
		Debris:AddItem(block, 0.14)
	end

	-- 4. Detect 2D Monster Hits
	local monstersFolder = Workspace:FindFirstChild("Monsters")
	if monstersFolder then
		local hitCountThisSlash = 0
		for _, mob in ipairs(monstersFolder:GetChildren()) do
			if mob:IsA("Model") and mob.PrimaryPart then
				local mPos = mob.PrimaryPart.Position
				local dx = (mPos.X - hrp.Position.X) * facing
				local dy = math.abs(mPos.Y - hrp.Position.Y)

				if dx > -0.5 and dx < 8.2 and dy < 5.2 then
					hitCountThisSlash += 1

					local baseDmg = math.random(75, 110)
					local finalDmg = math.floor(baseDmg * dmgMultiplier)
					local isCrit = (comboStep == 3) or (math.random() < 0.25)
					if isCrit then finalDmg = math.floor(finalDmg * 1.5) end

					local mobHum = mob:FindFirstChildOfClass("Humanoid")
					if mobHum then mobHum:TakeDamage(finalDmg) end

					Combat2DController.SpawnPixelSparks(mPos, isCrit and Color3.fromRGB(255, 230, 80) or slashColor)
					Combat2DController.SpawnPixelDamageText(mPos, finalDmg, isCrit)

					local remotes = ReplicatedStorage:FindFirstChild("CombatRemotes")
					local atkRemote = remotes and remotes:FindFirstChild("AttackRequest") :: RemoteEvent
					if atkRemote then atkRemote:FireServer(mob) end
				end
			end
		end

		if hitCountThisSlash > 0 then
			comboCount += hitCountThisSlash
			lastComboTime = now
			for _, cb in ipairs(onComboChangedCallbacks) do cb(comboCount) end
		end
	end
end

-- Pixel Burst Hit Sparks (Cubic 8-Bit Pixel Shards)
function Combat2DController.SpawnPixelSparks(pos: Vector3, color: Color3)
	for i = 1, 6 do
		local spark = Instance.new("Part")
		spark.Size = Vector3.new(0.45, 0.45, 0.45)
		spark.Position = pos
		spark.Color = color
		spark.Material = Enum.Material.Neon
		spark.CanCollide = false
		spark.Anchored = true
		spark.Parent = Workspace

		local offset = Vector3.new((math.random() - 0.5) * 3.5, (math.random() - 0.5) * 3.5, 0)
		local tw = TweenService:Create(spark, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = pos + offset,
			Transparency = 1,
			Size = Vector3.new(0.15, 0.15, 0.15)
		})
		tw:Play()
		Debris:AddItem(spark, 0.2)
	end
end

-- ========================================================
-- 3. STACKED PIXEL DAMAGE NUMBERS [ 433 ] (From Screenshot)
-- ========================================================
function Combat2DController.SpawnPixelDamageText(pos: Vector3, dmg: number, isCrit: boolean)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 90, 0, 32)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.AlwaysOnTop = true

	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 1, 0)
	container.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	container.BackgroundTransparency = 0.35
	container.BorderSizePixel = 1
	container.BorderColor3 = Color3.fromRGB(60, 60, 75)
	container.Parent = bb

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Arcade
	lbl.TextSize = isCrit and 22 or 17
	lbl.TextColor3 = isCrit and Color3.fromRGB(255, 220, 50) or Color3.fromRGB(245, 245, 250)
	lbl.TextStrokeTransparency = 1
	lbl.Text = "[ " .. tostring(dmg) .. " ]" -- Bracket style matching screenshot!
	lbl.Parent = container

	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Position = pos + Vector3.new((math.random() - 0.5) * 1.4, 1.4, 0)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.Anchored = true
	anchor.Parent = Workspace
	bb.Adornee = anchor
	bb.Parent = anchor

	local tw = TweenService:Create(anchor, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, 2.4, 0)
	})
	tw:Play()
	Debris:AddItem(anchor, 0.6)
end

return Combat2DController
