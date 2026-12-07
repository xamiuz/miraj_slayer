local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local MobManager = {}
local activeMobs = {}
local mobFolder: Folder

local MOB_PRESETS = {
	{
		Type = "Colon",
		Name = "Colon",
		Level = 1,
		MaxHP = 350,
		Exp = 45,
		ATK = 12,
		DEF = 4,
		Speed = 9,
		Scale = 1.0,
		BodyColor = Color3.fromRGB(120, 190, 60),
		SpawnPos = Vector3.new(22, 2.5, -5),
		DetectionRange = 16,
		AttackRange = 5,
		AttackCooldown = 2.2,
	},
	{
		Type = "Colon",
		Name = "Colon",
		Level = 2,
		MaxHP = 480,
		Exp = 65,
		ATK = 18,
		DEF = 7,
		Speed = 10,
		Scale = 1.15,
		BodyColor = Color3.fromRGB(105, 175, 50),
		SpawnPos = Vector3.new(38, 2.8, 10),
		DetectionRange = 16,
		AttackRange = 5,
		AttackCooldown = 2.0,
	},
	{
		Type = "Lavarka",
		Name = "Lavarka",
		Level = 5,
		MaxHP = 950,
		Exp = 150,
		ATK = 35,
		DEF = 14,
		Speed = 11,
		Scale = 1.3,
		BodyColor = Color3.fromRGB(45, 42, 45), -- Dark basalt
		SpawnPos = Vector3.new(-28, 3, 25),
		DetectionRange = 22,
		AttackRange = 6,
		AttackCooldown = 1.8,
	},
	{
		Type = "BossColon",
		Name = "Boss Colon",
		Level = 10,
		MaxHP = 4500,
		Exp = 800,
		ATK = 65,
		DEF = 28,
		Speed = 9,
		Scale = 2.4,
		BodyColor = Color3.fromRGB(195, 35, 45), -- Crimson King
		SpawnPos = Vector3.new(0, 4.5, 55),
		DetectionRange = 28,
		AttackRange = 8,
		AttackCooldown = 2.5,
		IsBoss = true,
	}
}

function MobManager.Init()
	mobFolder = Workspace:FindFirstChild("Monsters") :: Folder
	if not mobFolder then
		mobFolder = Instance.new("Folder")
		mobFolder.Name = "Monsters"
		mobFolder.Parent = Workspace
	end

	for _, preset in ipairs(MOB_PRESETS) do
		MobManager.SpawnMob(preset)
	end
end

-- ==========================================================
-- 3D PROCEDURAL ASSET GENERATORS FOR TORAM MOBS
-- ==========================================================
local function buildColon3D(model: Model, root: BasePart, preset)
	local s = preset.Scale

	-- 1. Main Round Body
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(2.8 * s, 2.8 * s, 2.8 * s)
	body.Color = preset.BodyColor
	body.Material = Enum.Material.SmoothPlastic
	body.CanCollide = false
	body.Massless = true
	body.CFrame = root.CFrame
	body.Parent = model

	local wb = Instance.new("WeldConstraint")
	wb.Part0 = root
	wb.Part1 = body
	wb.Parent = root

	-- 2. Sprout Stem & Leaf on Head (Iconic Toram Colon Sprout!)
	local stem = Instance.new("Part")
	stem.Name = "Stem"
	stem.Size = Vector3.new(0.2 * s, 0.7 * s, 0.2 * s)
	stem.Color = Color3.fromRGB(80, 150, 40)
	stem.Material = Enum.Material.Wood
	stem.CanCollide = false
	stem.Massless = true
	stem.CFrame = root.CFrame * CFrame.new(0, 1.6 * s, 0)
	stem.Parent = model

	local ws = Instance.new("WeldConstraint")
	ws.Part0 = root
	ws.Part1 = stem
	ws.Parent = root

	local leaf = Instance.new("Part")
	leaf.Name = "Leaf"
	leaf.Size = Vector3.new(0.9 * s, 0.2 * s, 1.4 * s)
	leaf.Color = Color3.fromRGB(140, 220, 50)
	leaf.Material = Enum.Material.SmoothPlastic
	leaf.CanCollide = false
	leaf.Massless = true
	leaf.CFrame = stem.CFrame * CFrame.new(0.3 * s, 0.3 * s, 0) * CFrame.Angles(0, 0, math.rad(25))
	leaf.Parent = model

	local wl = Instance.new("WeldConstraint")
	wl.Part0 = root
	wl.Part1 = leaf
	wl.Parent = root

	-- 3. Anime Eyes (Cute black round eyes with white highlights)
	local function createEye(offsetX: number)
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.35 * s, 0.5 * s, 0.25 * s)
		eye.Color = Color3.fromRGB(20, 20, 25)
		eye.Material = Enum.Material.SmoothPlastic
		eye.CanCollide = false
		eye.Massless = true
		eye.CFrame = root.CFrame * CFrame.new(offsetX * s, 0.3 * s, -1.3 * s)
		eye.Parent = model

		local we = Instance.new("WeldConstraint")
		we.Part0 = root
		we.Part1 = eye
		we.Parent = root

		-- Pupil reflection
		local pupil = Instance.new("Part")
		pupil.Shape = Enum.PartType.Ball
		pupil.Size = Vector3.new(0.12 * s, 0.15 * s, 0.1 * s)
		pupil.Color = Color3.fromRGB(255, 255, 255)
		pupil.CanCollide = false
		pupil.Massless = true
		pupil.CFrame = eye.CFrame * CFrame.new(0.04 * s, 0.1 * s, -0.1 * s)
		pupil.Parent = model

		local wp = Instance.new("WeldConstraint")
		wp.Part0 = root
		wp.Part1 = pupil
		wp.Parent = root
	end

	createEye(-0.55)
	createEye(0.55)

	-- 4. Boss Additions (Golden Crown & Armored Shoulderplates if Boss)
	if preset.IsBoss then
		local crown = Instance.new("Part")
		crown.Name = "BossCrown"
		crown.Size = Vector3.new(1.8 * s, 0.6 * s, 1.8 * s)
		crown.Color = Color3.fromRGB(255, 205, 50)
		crown.Material = Enum.Material.Metal
		crown.CanCollide = false
		crown.Massless = true
		crown.CFrame = root.CFrame * CFrame.new(0, 1.8 * s, 0)
		crown.Parent = model

		local wc = Instance.new("WeldConstraint")
		wc.Part0 = root
		wc.Part1 = crown
		wc.Parent = root
	end
end

local function buildLavarka3D(model: Model, root: BasePart, preset)
	local s = preset.Scale

	-- Beast Body
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(2.4 * s, 2.0 * s, 3.4 * s)
	body.Color = preset.BodyColor
	body.Material = Enum.Material.Slate
	body.CanCollide = false
	body.Massless = true
	body.CFrame = root.CFrame
	body.Parent = model

	local wb = Instance.new("WeldConstraint")
	wb.Part0 = root
	wb.Part1 = body
	wb.Parent = root

	-- Glowing Magma Spikes on Back
	local function createSpike(offsetZ: number, height: number)
		local spike = Instance.new("Part")
		spike.Name = "MagmaSpike"
		spike.Size = Vector3.new(0.5 * s, height * s, 0.5 * s)
		spike.Color = Color3.fromRGB(255, 80, 20)
		spike.Material = Enum.Material.Neon
		spike.CanCollide = false
		spike.Massless = true
		spike.CFrame = root.CFrame * CFrame.new(0, 1.2 * s, offsetZ * s) * CFrame.Angles(math.rad(15), 0, 0)
		spike.Parent = model

		local wsp = Instance.new("WeldConstraint")
		wsp.Part0 = root
		wsp.Part1 = spike
		wsp.Parent = root
	end

	createSpike(-0.6, 1.4)
	createSpike(0.2, 1.8)
	createSpike(0.9, 1.2)
end

function MobManager.SpawnMob(preset)
	local model = Instance.new("Model")
	model.Name = preset.Name

	-- Invisible non-colliding RootPart for Physics
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2 * preset.Scale, 2 * preset.Scale, 2 * preset.Scale)
	root.Transparency = 1
	root.CanCollide = false -- IMPORTANT: Never push/knock player down
	root.Anchored = false
	root.Position = preset.SpawnPos
	root.Parent = model
	model.PrimaryPart = root

	-- Build 3D Asset
	if preset.Type == "Colon" or preset.Type == "BossColon" then
		buildColon3D(model, root, preset)
	elseif preset.Type == "Lavarka" then
		buildLavarka3D(model, root, preset)
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = preset.MaxHP
	humanoid.Health = preset.MaxHP
	humanoid.WalkSpeed = preset.Speed
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	-- Toram Billboard Overhead UI
	local bb = Instance.new("BillboardGui")
	bb.Name = "MobOverhead"
	bb.Size = UDim2.new(0, 160, 0, 36)
	bb.StudsOffset = Vector3.new(0, (2.2 * preset.Scale) + 1.8, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Parent = root

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = (preset.IsBoss and "[BOSS] " or "") .. preset.Name .. "  Lv." .. preset.Level
	nameLabel.TextColor3 = preset.IsBoss and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(255, 255, 255)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 12
	nameLabel.Parent = bb

	local hpBg = Instance.new("Frame")
	hpBg.Name = "HpBg"
	hpBg.Size = UDim2.new(1, 0, 0, 6)
	hpBg.Position = UDim2.new(0, 0, 0, 20)
	hpBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	hpBg.BorderSizePixel = 0
	hpBg.Parent = bb

	local hpCorner = Instance.new("UICorner")
	hpCorner.CornerRadius = UDim.new(0, 3)
	hpCorner.Parent = hpBg

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HpFill"
	hpFill.Size = UDim2.new(1, 0, 1, 0)
	hpFill.BackgroundColor3 = preset.IsBoss and Color3.fromRGB(240, 50, 50) or Color3.fromRGB(80, 210, 90)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 3)
	fillCorner.Parent = hpFill

	local mobData = {
		Model = model,
		Preset = preset,
		CurrentHP = preset.MaxHP,
		MaxHP = preset.MaxHP,
		IsAlive = true,
		LastAttackTime = 0,
	}

	activeMobs[model] = mobData
	model.Parent = mobFolder

	-- AI Loop
	task.spawn(function()
		while mobData.IsAlive and model.Parent do
			task.wait(0.3)
			if not model.PrimaryPart then break end

			local closestPlayer: Player? = nil
			local closestDist = preset.DetectionRange

			for _, p in ipairs(Players:GetPlayers()) do
				local char = p.Character
				if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid") then
					if char.Humanoid.Health > 0 then
						local dist = (char.HumanoidRootPart.Position - root.Position).Magnitude
						if dist < closestDist then
							closestDist = dist
							closestPlayer = p
						end
					end
				end
			end

			if closestPlayer and closestPlayer.Character then
				local char = closestPlayer.Character
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if hrp then
					local dist = (hrp.Position - root.Position).Magnitude
					if dist > preset.AttackRange then
						humanoid:MoveTo(hrp.Position)
					else
						humanoid:MoveTo(root.Position)
						if tick() - mobData.LastAttackTime >= preset.AttackCooldown then
							mobData.LastAttackTime = tick()
							MobManager.MobAttack(mobData, char)
						end
					end
				end
			else
				local distToSpawn = (root.Position - preset.SpawnPos).Magnitude
				if distToSpawn > 8 then
					humanoid:MoveTo(preset.SpawnPos)
				end
			end
		end
	end)
end

function MobManager.MobAttack(mobData, targetChar: Model)
	local targetHum = targetChar:FindFirstChild("Humanoid") :: Humanoid
	if not targetHum or targetHum.Health <= 0 then return end

	local damage = math.max(1, mobData.Preset.ATK)
	targetHum:TakeDamage(damage)

	-- Visual attack flash
	local body = mobData.Model:FindFirstChild("Body") :: BasePart
	if body then
		local orig = body.Color
		body.Color = Color3.fromRGB(255, 255, 255)
		task.delay(0.12, function()
			if body and body.Parent then
				body.Color = orig
			end
		end)
	end
end

function MobManager.GetMobData(model: Model)
	return activeMobs[model]
end

function MobManager.DamageMob(model: Model, damage: number, attackerPlayer: Player): boolean
	local data = activeMobs[model]
	if not data or not data.IsAlive then return false end

	data.CurrentHP = math.clamp(data.CurrentHP - damage, 0, data.MaxHP)

	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		local bb = root:FindFirstChild("MobOverhead")
		if bb then
			local hpBg = bb:FindFirstChild("HpBg")
			if hpBg then
				local fill = hpBg:FindFirstChild("HpFill")
				if fill then
					local ratio = data.CurrentHP / data.MaxHP
					fill.Size = UDim2.new(ratio, 0, 1, 0)
				end
			end
		end
	end

	if data.CurrentHP <= 0 then
		data.IsAlive = false
		local hum = model:FindFirstChild("Humanoid")
		if hum then hum.Health = 0 end

		local PlayerStatsManager = require(script.Parent.PlayerStatsManager)
		PlayerStatsManager.AddExp(attackerPlayer, data.Preset.Exp)

		task.spawn(function()
			task.wait(1.2)
			activeMobs[model] = nil
			model:Destroy()

			task.wait(data.Preset.IsBoss and 20 or 7)
			MobManager.SpawnMob(data.Preset)
		end)
		return true
	end

	return false
end

return MobManager
