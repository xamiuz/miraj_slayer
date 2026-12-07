local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Mob2DManager = {}
local activeMobs = {}
local mobFolder: Folder

local MOB_PRESETS = {
	{
		Name = "ARMORED KNIGHT",
		Level = 3,
		MaxHP = 650,
		Exp = 120,
		ATK = 22,
		Speed = 7,
		Size = Vector3.new(3.8, 5.2, 0.4),
		SpriteId = "rbxassetid://10659528658", -- 16-Bit Pixel Art Knight Sprite
		SpawnX = -2,
		SpawnY = 6.2,
		PatrolMin = -16,
		PatrolMax = 12,
	},
	{
		Name = "ARMORED KNIGHT",
		Level = 4,
		MaxHP = 750,
		Exp = 150,
		ATK = 26,
		Speed = 6,
		Size = Vector3.new(4.0, 5.4, 0.4),
		SpriteId = "rbxassetid://15807208377", -- 16-Bit Heavy Pixel Knight
		SpawnX = -22,
		SpawnY = 10.8,
		PatrolMin = -34,
		PatrolMax = -14,
	},
	{
		Name = "SKELETON BONEGUARD",
		Level = 2,
		MaxHP = 280,
		Exp = 75,
		ATK = 18,
		Speed = 9,
		Size = Vector3.new(3.0, 4.4, 0.4),
		SpriteId = "rbxassetid://7273249766", -- Pixel Skeleton Sprite
		SpawnX = 22,
		SpawnY = 6.2,
		PatrolMin = 14,
		PatrolMax = 32,
	}
}

function Mob2DManager.Init()
	print("[Mob2DManager] Spawning 2D Pixel Art Dungeon Monsters...")

	mobFolder = Workspace:FindFirstChild("Monsters") :: Folder
	if mobFolder then mobFolder:Destroy() end

	mobFolder = Instance.new("Folder")
	mobFolder.Name = "Monsters"
	mobFolder.Parent = Workspace

	for _, preset in ipairs(MOB_PRESETS) do
		Mob2DManager.SpawnMob(preset)
	end
end

function Mob2DManager.SpawnMob(preset)
	local model = Instance.new("Model")
	model.Name = preset.Name

	-- Root Core Part (Constrained strictly to Z = 0)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = preset.Size
	root.Position = Vector3.new(preset.SpawnX, preset.SpawnY, 0)
	root.Transparency = 1 -- Invisible physics capsule
	root.CanCollide = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root

	-- 16-Bit Pixel Art Sprite (BillboardGui with LightInfluence = 0 for 100% flat pixel rendering)
	local spriteGui = Instance.new("BillboardGui")
	spriteGui.Name = "PixelMobSprite"
	spriteGui.Adornee = root
	spriteGui.Size = UDim2.new(preset.Size.X * 1.3, 0, preset.Size.Y * 1.25, 0)
	spriteGui.StudsOffset = Vector3.new(0, 0.2, 0)
	spriteGui.LightInfluence = 0
	spriteGui.AlwaysOnTop = false
	spriteGui.Parent = root

	local spriteImg = Instance.new("ImageLabel")
	spriteImg.Name = "MobGraphic"
	spriteImg.Size = UDim2.new(1, 0, 1, 0)
	spriteImg.BackgroundTransparency = 1
	spriteImg.Image = preset.SpriteId
	spriteImg.ScaleType = Enum.ScaleType.Fit
	spriteImg.ResampleMode = Enum.ResamplerMode.Pixelated
	spriteImg.Parent = spriteGui

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = preset.MaxHP
	hum.Health = preset.MaxHP
	hum.WalkSpeed = preset.Speed
	hum.AutoRotate = false
	hum.Parent = model

	-- Pixel Health & Name Tag (Arcade Font)
	local tagGui = Instance.new("BillboardGui")
	tagGui.Name = "PixelMobTag"
	tagGui.Size = UDim2.new(0, 140, 0, 32)
	tagGui.StudsOffset = Vector3.new(0, preset.Size.Y / 2 + 1.6, 0)
	tagGui.AlwaysOnTop = true
	tagGui.LightInfluence = 0
	tagGui.Adornee = root
	tagGui.Parent = root

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 0, 14)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.Arcade
	nameLbl.TextSize = 13
	nameLbl.TextColor3 = Color3.fromRGB(235, 235, 245)
	nameLbl.TextStrokeColor3 = Color3.fromRGB(15, 15, 20)
	nameLbl.TextStrokeTransparency = 0
	nameLbl.Text = preset.Name .. " Lv." .. preset.Level
	nameLbl.Parent = tagGui

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(1, 0, 0, 8)
	hpBg.Position = UDim2.new(0, 0, 0, 16)
	hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	hpBg.BorderSizePixel = 1
	hpBg.BorderColor3 = Color3.fromRGB(80, 18, 24)
	hpBg.Parent = tagGui

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.new(1, 0, 1, 0)
	hpFill.BackgroundColor3 = Color3.fromRGB(230, 45, 55)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBg

	hum.HealthChanged:Connect(function(health)
		local ratio = math.clamp(health / hum.MaxHealth, 0, 1)
		hpFill.Size = UDim2.new(ratio, 0, 1, 0)
		if health <= 0 then
			Mob2DManager.OnMobDied(model, preset)
		end
	end)

	model.Parent = mobFolder

	local mobData = {
		Model = model,
		Preset = preset,
		PatrolDir = 1,
		IsAlive = true,
		LastAttack = 0,
	}
	activeMobs[model] = mobData

	-- 2D Platformer AI Loop
	task.spawn(function()
		while mobData.IsAlive and model.Parent do
			task.wait(0.1)

			local rPos = root.Position
			if math.abs(rPos.Z) > 0.05 then
				root.CFrame = CFrame.new(rPos.X, rPos.Y, 0)
			end

			local targetChar: Model? = nil
			local minDist = 22

			for _, p in ipairs(Players:GetPlayers()) do
				local char = p.Character
				if char and char:FindFirstChild("HumanoidRootPart") then
					local dx = math.abs(char.HumanoidRootPart.Position.X - rPos.X)
					local dy = math.abs(char.HumanoidRootPart.Position.Y - rPos.Y)
					if dx < minDist and dy < 8 then
						targetChar = char
						minDist = dx
					end
				end
			end

			if targetChar and targetChar.PrimaryPart then
				local pX = targetChar.PrimaryPart.Position.X
				local dir = (pX > rPos.X) and 1 or -1
				-- Flip sprite
				spriteImg.Size = (dir == 1) and UDim2.new(1, 0, 1, 0) or UDim2.new(-1, 0, 1, 0)
				spriteImg.Position = (dir == 1) and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)

				hum:MoveTo(Vector3.new(rPos.X + dir * 6, rPos.Y, 0))

				if minDist < 4.8 and tick() - mobData.LastAttack > 1.8 then
					mobData.LastAttack = tick()
					local pagedHum = targetChar:FindFirstChildOfClass("Humanoid")
					if pagedHum then pagedHum:TakeDamage(preset.ATK) end
				end
			else
				if rPos.X >= preset.PatrolMax then
					mobData.PatrolDir = -1
				elseif rPos.X <= preset.PatrolMin then
					mobData.PatrolDir = 1
				end
				-- Flip sprite
				spriteImg.Size = (mobData.PatrolDir == 1) and UDim2.new(1, 0, 1, 0) or UDim2.new(-1, 0, 1, 0)
				spriteImg.Position = (mobData.PatrolDir == 1) and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)

				hum:MoveTo(Vector3.new(rPos.X + mobData.PatrolDir * 8, rPos.Y, 0))
			end
		end
	end)
end

function Mob2DManager.OnMobDied(model: Model, preset)
	local data = activeMobs[model]
	if not data or not data.IsAlive then return end
	data.IsAlive = false

	task.spawn(function()
		task.wait(0.6)
		activeMobs[model] = nil
		model:Destroy()

		task.wait(8)
		Mob2DManager.SpawnMob(preset)
	end)
end

return Mob2DManager
