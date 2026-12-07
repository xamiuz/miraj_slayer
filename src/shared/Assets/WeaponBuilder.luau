local WeaponBuilder = {}

-- High-Detail Toram 1-Handed Longsword with Blue Mana Core
function WeaponBuilder.CreateSword(): Model
	local sword = Instance.new("Model")
	sword.Name = "ToramSword"

	-- 1. Grip / Handle
	local grip = Instance.new("Part")
	grip.Name = "Handle"
	grip.Size = Vector3.new(0.28, 1.25, 0.28)
	grip.Color = Color3.fromRGB(45, 30, 22)
	grip.Material = Enum.Material.Wood
	grip.CanCollide = false
	grip.Massless = true
	grip.Parent = sword
	sword.PrimaryPart = grip

	-- Pommel
	local pommel = Instance.new("Part")
	pommel.Name = "Pommel"
	pommel.Shape = Enum.PartType.Ball
	pommel.Size = Vector3.new(0.55, 0.55, 0.55)
	pommel.Color = Color3.fromRGB(240, 195, 60)
	pommel.Material = Enum.Material.Metal
	pommel.CanCollide = false
	pommel.Massless = true
	pommel.CFrame = grip.CFrame * CFrame.new(0, -0.75, 0)
	pommel.Parent = sword

	local wp = Instance.new("WeldConstraint")
	wp.Part0 = grip
	wp.Part1 = pommel
	wp.Parent = grip

	-- 2. Winged Crossguard
	local guardCenter = Instance.new("Part")
	guardCenter.Name = "CrossguardCenter"
	guardCenter.Size = Vector3.new(0.65, 0.35, 0.55)
	guardCenter.Color = Color3.fromRGB(230, 185, 50)
	guardCenter.Material = Enum.Material.Metal
	guardCenter.CanCollide = false
	guardCenter.Massless = true
	guardCenter.CFrame = grip.CFrame * CFrame.new(0, 0.7, 0)
	guardCenter.Parent = sword

	local wc = Instance.new("WeldConstraint")
	wc.Part0 = grip
	wc.Part1 = guardCenter
	wc.Parent = grip

	local guardLeft = Instance.new("WedgePart")
	guardLeft.Name = "CrossguardLeftWing"
	guardLeft.Size = Vector3.new(0.3, 0.35, 0.95)
	guardLeft.Color = Color3.fromRGB(215, 170, 40)
	guardLeft.Material = Enum.Material.Metal
	guardLeft.CanCollide = false
	guardLeft.Massless = true
	guardLeft.CFrame = guardCenter.CFrame * CFrame.new(-0.6, 0.1, 0) * CFrame.Angles(0, 0, math.rad(-25))
	guardLeft.Parent = sword

	local wl = Instance.new("WeldConstraint")
	wl.Part0 = guardCenter
	wl.Part1 = guardLeft
	wl.Parent = guardCenter

	local guardRight = Instance.new("WedgePart")
	guardRight.Name = "CrossguardRightWing"
	guardRight.Size = Vector3.new(0.3, 0.35, 0.95)
	guardRight.Color = Color3.fromRGB(215, 170, 40)
	guardRight.Material = Enum.Material.Metal
	guardRight.CanCollide = false
	guardRight.Massless = true
	guardRight.CFrame = guardCenter.CFrame * CFrame.new(0.6, 0.1, 0) * CFrame.Angles(0, 0, math.rad(25))
	guardRight.Parent = sword

	local wr = Instance.new("WeldConstraint")
	wr.Part0 = guardCenter
	wr.Part1 = guardRight
	wr.Parent = guardCenter

	-- Mana Gem at crossguard
	local gem = Instance.new("Part")
	gem.Name = "ManaGem"
	gem.Shape = Enum.PartType.Ball
	gem.Size = Vector3.new(0.42, 0.42, 0.42)
	gem.Color = Color3.fromRGB(60, 200, 255)
	gem.Material = Enum.Material.Neon
	gem.CanCollide = false
	gem.Massless = true
	gem.CFrame = guardCenter.CFrame * CFrame.new(0, 0.05, 0.3)
	gem.Parent = sword

	local wgem = Instance.new("WeldConstraint")
	wgem.Part0 = guardCenter
	wgem.Part1 = gem
	wgem.Parent = guardCenter

	-- 3. Steel Blade
	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.35, 4.2, 0.12)
	blade.Color = Color3.fromRGB(235, 240, 248)
	blade.Material = Enum.Material.Metal
	blade.CanCollide = false
	blade.Massless = true
	blade.CFrame = guardCenter.CFrame * CFrame.new(0, 2.25, 0)
	blade.Parent = sword

	local wb = Instance.new("WeldConstraint")
	wb.Part0 = guardCenter
	wb.Part1 = blade
	wb.Parent = guardCenter

	-- Glowing Blue Fuller Line (Toram style magic blade channel)
	local fuller = Instance.new("Part")
	fuller.Name = "FullerChannel"
	fuller.Size = Vector3.new(0.12, 3.4, 0.15)
	fuller.Color = Color3.fromRGB(80, 215, 255)
	fuller.Material = Enum.Material.Neon
	fuller.CanCollide = false
	fuller.Massless = true
	fuller.CFrame = blade.CFrame * CFrame.new(0, -0.2, 0)
	fuller.Parent = sword

	local wfuller = Instance.new("WeldConstraint")
	wfuller.Part0 = blade
	wfuller.Part1 = fuller
	wfuller.Parent = blade

	-- Blade Tip
	local tip = Instance.new("WedgePart")
	tip.Name = "BladeTip"
	tip.Size = Vector3.new(0.35, 0.8, 0.12)
	tip.Color = Color3.fromRGB(240, 245, 255)
	tip.Material = Enum.Material.Metal
	tip.CanCollide = false
	tip.Massless = true
	tip.CFrame = blade.CFrame * CFrame.new(0, 2.45, 0) * CFrame.Angles(math.rad(180), 0, 0)
	tip.Parent = sword

	local wtip = Instance.new("WeldConstraint")
	wtip.Part0 = blade
	wtip.Part1 = tip
	wtip.Parent = blade

	-- 4. Slash Trail
	local att0 = Instance.new("Attachment")
	att0.Name = "TrailAtt0"
	att0.Position = Vector3.new(0, -1.9, 0)
	att0.Parent = blade

	local att1 = Instance.new("Attachment")
	att1.Name = "TrailAtt1"
	att1.Position = Vector3.new(0, 2.4, 0)
	att1.Parent = blade

	local trail = Instance.new("Trail")
	trail.Name = "SlashTrail"
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 0.24
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 240, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 180, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 45, 140))
	})
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.7, 0.45),
		NumberSequenceKeypoint.new(1, 1)
	})
	trail.LightEmission = 0.95
	trail.Enabled = false
	trail.Parent = blade

	return sword
end

function WeaponBuilder.EquipToCharacter(sword: Model, character: Model)
	local handle = sword:FindFirstChild("Handle") :: BasePart
	if not handle then return end

	local hrp = character:WaitForChild("HumanoidRootPart", 5) :: BasePart
	if not hrp then return end

	sword.Parent = character

	-- Unanchor all parts so physics stays with player
	for _, part in ipairs(sword:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.Massless = true
		end
	end

	-- Remove old character attach weld only (keep sword's internal welds intact!)
	local oldAttachWeld = handle:FindFirstChild("ToramSwordWeld")
	if oldAttachWeld then oldAttachWeld:Destroy() end

	-- Perfect Toram Online 1-Handed Sword Grip Pose:
	-- Handle positioned at right hand height (waist height ~2.85 studs from ground)
	-- Blade pointed diagonally downward and backward in battle-ready stance (+65 deg pitch, -15 deg yaw)
	handle.CFrame = hrp.CFrame * CFrame.new(1.15, -0.15, -0.15) * CFrame.Angles(math.rad(65), math.rad(-15), math.rad(10))

	local weld = Instance.new("WeldConstraint")
	weld.Name = "ToramSwordWeld"
	weld.Part0 = hrp
	weld.Part1 = handle
	weld.Parent = handle

	print("[WeaponBuilder] Toram Sword equipped firmly in character's right hand stance!")
end

return WeaponBuilder
