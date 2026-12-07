local Workspace = game:GetService("Workspace")

local DungeonBuilder = {}

local COLORS = {
	BrickDark = Color3.fromRGB(36, 34, 40),
	BrickMid = Color3.fromRGB(48, 45, 54),
	BrickHighlight = Color3.fromRGB(68, 65, 78),
	WoodPlank = Color3.fromRGB(115, 58, 38), -- Dark wooden bridge from screenshot
	WoodDarkTrim = Color3.fromRGB(65, 30, 18),
	CrateWood = Color3.fromRGB(140, 92, 55),
	IronSpike = Color3.fromRGB(130, 135, 145),
	IronSpikeRust = Color3.fromRGB(165, 50, 40),
	ArchStone = Color3.fromRGB(60, 56, 68),
	ArchVoid = Color3.fromRGB(18, 16, 22),
}

function DungeonBuilder.Init()
	print("[DungeonBuilder] Building 1:1 Dungeon Slasher Stage...")

	local dungeonFolder = Workspace:FindFirstChild("DungeonArena") :: Folder
	if dungeonFolder then dungeonFolder:Destroy() end

	dungeonFolder = Instance.new("Folder")
	dungeonFolder.Name = "DungeonArena"
	dungeonFolder.Parent = Workspace

	-- ========================================================
	-- 1. BACKGROUND BRICK WALL (MATCHING SCREENSHOT)
	-- ========================================================
	local bg = Instance.new("Part")
	bg.Name = "DungeonBackdrop"
	bg.Size = Vector3.new(120, 40, 2)
	bg.Position = Vector3.new(0, 14, -5.5)
	bg.Color = COLORS.BrickDark
	bg.Material = Enum.Material.SmoothPlastic
	bg.Anchored = true
	bg.CanCollide = false
	bg.Parent = dungeonFolder

	-- Small horizontal brick line details
	for y = 0, 32, 2.5 do
		local line = Instance.new("Part")
		line.Size = Vector3.new(120, 0.15, 0.1)
		line.Position = Vector3.new(0, y, -4.4)
		line.Color = Color3.fromRGB(25, 23, 28)
		line.Material = Enum.Material.SmoothPlastic
		line.Anchored = true
		line.CanCollide = false
		line.Parent = dungeonFolder
	end

	-- Center Circular Stone Archway (From Screenshot)
	local archCenter = Vector3.new(8, 9, -5.2)
	local archVoid = Instance.new("Part")
	archVoid.Name = "ArchPortalVoid"
	archVoid.Size = Vector3.new(12, 14, 0.2)
	archVoid.Position = archCenter
	archVoid.Color = COLORS.ArchVoid
	archVoid.Material = Enum.Material.SmoothPlastic
	archVoid.Anchored = true
	archVoid.CanCollide = false
	archVoid.Parent = dungeonFolder

	-- Stone Arch Ring Segments
	for i = 0, 8 do
		local angle = math.rad(i * 22.5)
		local seg = Instance.new("Part")
		seg.Size = Vector3.new(2.8, 2.0, 0.4)
		seg.Position = archCenter + Vector3.new(math.cos(angle) * 6.5, math.sin(angle) * 6.5 + 1.0, 0.2)
		seg.Color = COLORS.ArchStone
		seg.Material = Enum.Material.SmoothPlastic
		seg.Anchored = true
		seg.CanCollide = false
		seg.Parent = dungeonFolder
	end

	-- Wall Torch Mounted Beside Archway (Right side, from screenshot)
	local torchSconce = Instance.new("Part")
	torchSconce.Size = Vector3.new(0.8, 1.8, 0.8)
	torchSconce.Position = Vector3.new(20, 9.5, -4.2)
	torchSconce.Color = Color3.fromRGB(20, 20, 25)
	torchSconce.Material = Enum.Material.SmoothPlastic
	torchSconce.Anchored = true
	torchSconce.CanCollide = false
	torchSconce.Parent = dungeonFolder

	local torchFlame = Instance.new("Part")
	torchFlame.Size = Vector3.new(0.8, 1.0, 0.8)
	torchFlame.Position = Vector3.new(20, 10.8, -4.2)
	torchFlame.Color = Color3.fromRGB(255, 145, 30)
	torchFlame.Material = Enum.Material.Neon
	torchFlame.Anchored = true
	torchFlame.CanCollide = false
	torchFlame.Parent = dungeonFolder

	local torchLight = Instance.new("PointLight")
	torchLight.Color = Color3.fromRGB(255, 165, 55)
	torchLight.Brightness = 2.8
	torchLight.Range = 22
	torchLight.Shadows = true
	torchLight.Parent = torchFlame

	-- ========================================================
	-- 2. LEFT ELEVATED STONE LEDGE & WOODEN CRATES
	-- ========================================================
	local leftLedge = Instance.new("Part")
	leftLedge.Name = "LeftStoneLedge"
	leftLedge.Size = Vector3.new(38, 16, 8)
	leftLedge.Position = Vector3.new(-32, 0, 0)
	leftLedge.Color = COLORS.BrickMid
	leftLedge.Material = Enum.Material.SmoothPlastic
	leftLedge.Anchored = true
	leftLedge.Parent = dungeonFolder

	-- Left upper platform trim
	local leftTrim = Instance.new("Part")
	leftTrim.Size = Vector3.new(38.2, 0.8, 8.2)
	leftTrim.Position = Vector3.new(-32, 8.2, 0)
	leftTrim.Color = COLORS.BrickHighlight
	leftTrim.Material = Enum.Material.SmoothPlastic
	leftTrim.Anchored = true
	leftTrim.Parent = dungeonFolder

	-- Stacked Wooden Crates on the Left Ledge (From Screenshot)
	local function createCrate(pos: Vector3, size: Vector3)
		local crate = Instance.new("Part")
		crate.Name = "DungeonCrate"
		crate.Size = size
		crate.Position = pos
		crate.Color = COLORS.CrateWood
		crate.Material = Enum.Material.Wood
		crate.Anchored = true
		crate.Parent = dungeonFolder

		local trim = Instance.new("Part")
		trim.Size = size + Vector3.new(-0.2, 0.15, -0.2)
		trim.Position = pos
		trim.Color = COLORS.WoodDarkTrim
		trim.Material = Enum.Material.SmoothPlastic
		trim.Anchored = true
		trim.CanCollide = false
		trim.Parent = dungeonFolder
	end

	createCrate(Vector3.new(-28, 10.4, 0), Vector3.new(3.5, 3.5, 3.5))
	createCrate(Vector3.new(-24, 10.4, 0), Vector3.new(3.5, 3.5, 3.5))
	createCrate(Vector3.new(-26, 13.9, 0), Vector3.new(3.2, 3.2, 3.2))

	-- ========================================================
	-- 3. SUSPENDED WOODEN BRIDGE PLATFORM (CENTER)
	-- ========================================================
	local bridgeX = 14
	local bridgeY = 3.6
	local bridgeLength = 44

	local bridge = Instance.new("Part")
	bridge.Name = "WoodenBridge"
	bridge.Size = Vector3.new(bridgeLength, 1.4, 7)
	bridge.Position = Vector3.new(bridgeX, bridgeY, 0)
	bridge.Color = COLORS.WoodPlank
	bridge.Material = Enum.Material.SmoothPlastic
	bridge.Anchored = true
	bridge.Parent = dungeonFolder

	-- Wooden plank segments on top
	for px = bridgeX - bridgeLength/2, bridgeX + bridgeLength/2 - 2, 2.8 do
		local plank = Instance.new("Part")
		plank.Name = "Plank"
		plank.Size = Vector3.new(2.4, 0.3, 7.2)
		plank.Position = Vector3.new(px + 1.2, bridgeY + 0.8, 0)
		plank.Color = ((px % 5.6 == 0) and Color3.fromRGB(135, 68, 45) or COLORS.WoodPlank)
		plank.Material = Enum.Material.SmoothPlastic
		plank.Anchored = true
		plank.Parent = dungeonFolder
	end

	-- Dark Iron Under-Brackets holding bridge
	local bUnder = Instance.new("Part")
	bUnder.Size = Vector3.new(bridgeLength + 0.8, 0.5, 7.2)
	bUnder.Position = Vector3.new(bridgeX, bridgeY - 0.9, 0)
	bUnder.Color = COLORS.WoodDarkTrim
	bUnder.Material = Enum.Material.SmoothPlastic
	bUnder.Anchored = true
	bUnder.Parent = dungeonFolder

	-- ========================================================
	-- 4. DEADLY SPIKE PIT HAZARD (UNDERNEATH BRIDGE)
	-- ========================================================
	-- Pit base floor
	local pitFloor = Instance.new("Part")
	pitFloor.Name = "SpikePitBase"
	pitFloor.Size = Vector3.new(bridgeLength + 8, 4, 8)
	pitFloor.Position = Vector3.new(bridgeX, -8, 0)
	pitFloor.Color = Color3.fromRGB(15, 16, 20)
	pitFloor.Material = Enum.Material.SmoothPlastic
	pitFloor.Anchored = true
	pitFloor.Parent = dungeonFolder

	-- Dense rows of vertical metal spikes (Matching screenshot!)
	local spikeMinX = bridgeX - bridgeLength/2 - 2
	local spikeMaxX = bridgeX + bridgeLength/2 + 2

	for sx = spikeMinX, spikeMaxX, 1.1 do
		-- Spike shaft
		local shaft = Instance.new("Part")
		shaft.Name = "SpikeShaft"
		shaft.Size = Vector3.new(0.35, 6.5, 0.35)
		shaft.Position = Vector3.new(sx, -3.2, 0)
		shaft.Color = COLORS.IronSpike
		shaft.Material = Enum.Material.Metal
		shaft.Anchored = true
		shaft.Parent = dungeonFolder

		-- Sharp Triangular Tip
		local tip = Instance.new("WedgePart")
		tip.Name = "SpikeTip"
		tip.Size = Vector3.new(0.35, 1.4, 0.35)
		tip.Position = Vector3.new(sx, 0.7, 0)
		tip.Color = (math.abs(sx) % 3 == 0) and COLORS.IronSpikeRust or COLORS.IronSpike
		tip.Material = Enum.Material.Metal
		tip.Anchored = true
		tip.Parent = dungeonFolder

		-- Spike damage trigger
		tip.Touched:Connect(function(hit)
			local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:TakeDamage(35)
			end
		end)
	end

	-- ========================================================
	-- 5. RIGHT STONE LEDGE
	-- ========================================================
	local rightLedge = Instance.new("Part")
	rightLedge.Name = "RightStoneLedge"
	rightLedge.Size = Vector3.new(35, 20, 8)
	rightLedge.Position = Vector3.new(bridgeX + bridgeLength/2 + 17.5, 0, 0)
	rightLedge.Color = COLORS.BrickMid
	rightLedge.Material = Enum.Material.SmoothPlastic
	rightLedge.Anchored = true
	rightLedge.Parent = dungeonFolder

	local rightTrim = Instance.new("Part")
	rightTrim.Size = Vector3.new(35.2, 0.8, 8.2)
	rightTrim.Position = Vector3.new(bridgeX + bridgeLength/2 + 17.5, 10.2, 0)
	rightTrim.Color = COLORS.BrickHighlight
	rightTrim.Material = Enum.Material.SmoothPlastic
	rightTrim.Anchored = true
	rightTrim.Parent = dungeonFolder

	-- Invisible 2D Movement Barriers
	local fBar = Instance.new("Part")
	fBar.Size = Vector3.new(130, 45, 1)
	fBar.Position = Vector3.new(0, 15, 3.8)
	fBar.Transparency = 1
	fBar.CanCollide = true
	fBar.Anchored = true
	fBar.Parent = dungeonFolder

	local bBar = Instance.new("Part")
	bBar.Size = Vector3.new(130, 45, 1)
	bBar.Position = Vector3.new(0, 15, -3.8)
	bBar.Transparency = 1
	bBar.CanCollide = true
	bBar.Anchored = true
	bBar.Parent = dungeonFolder

	-- Position SpawnLocation onto the wooden bridge
	local spawn = Workspace:FindFirstChild("SpawnLocation") :: SpawnLocation
	if spawn then
		spawn.Position = Vector3.new(14, 4.4, 0)
		spawn.Size = Vector3.new(4, 0.4, 4)
		spawn.Transparency = 1 -- Invisible spawn pad
		spawn.CanCollide = true
		spawn.Anchored = true
	end

	print("[DungeonBuilder] 1:1 Dungeon Slasher Stage Built!")
end

return DungeonBuilder
