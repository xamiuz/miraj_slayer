local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Assets = Shared and Shared:WaitForChild("Assets", 10)
local WeaponBuilder = Assets and require(Assets:WaitForChild("WeaponBuilder", 10))

local CharacterCustomizer = {}

StarterPlayer.LoadCharacterAppearance = false

-- Locate or grab the VRoid Anime Model template from ANY possible container
local function getOrMigrateVroidTemplate(): Model?
	-- 1. Check if already stored in ReplicatedStorage
	local existing = ReplicatedStorage:FindFirstChild("AnimeCharacterTemplate")
	if existing and existing:IsA("Model") then
		return existing
	end

	-- 2. Check if user put it in StarterPlayer as StarterCharacter or Man
	local spTarget = StarterPlayer:FindFirstChild("StarterCharacter") or StarterPlayer:FindFirstChild("Man")
	if spTarget and spTarget:IsA("Model") then
		spTarget.Name = "AnimeCharacterTemplate"
		spTarget.Archivable = true
		spTarget.Parent = ReplicatedStorage
		print("[CharacterCustomizer] Found in StarterPlayer! Safely moved to ReplicatedStorage.")
		return spTarget
	end

	-- 3. Check Workspace for Man, StarterCharacter, or any Model with VRoid meshes/bones
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("Model") and not Players:GetPlayerFromCharacter(child) then
			local n = child.Name:lower()
			local isVroid = (n == "man" or n == "startercharacter" or n:find("vroid") or child:FindFirstChild("Body", true) or child:FindFirstChild("Face", true) or child:FindFirstChild("J_Bip_C_Hips", true))
			if isVroid then
				child.Name = "AnimeCharacterTemplate"
				child.Archivable = true
				child.Parent = ReplicatedStorage
				print("[CharacterCustomizer] Found '" .. n .. "' in Workspace! Moved to ReplicatedStorage.AnimeCharacterTemplate.")
				return child
			end
		end
	end

	-- 4. Check ReplicatedStorage for 'Man' or 'StarterCharacter'
	local repTarget = ReplicatedStorage:FindFirstChild("Man") or ReplicatedStorage:FindFirstChild("StarterCharacter")
	if repTarget and repTarget:IsA("Model") then
		repTarget.Name = "AnimeCharacterTemplate"
		return repTarget
	end

	return nil
end

function CharacterCustomizer.Init()
	print("[CharacterCustomizer] Initializing Anime Morph System...")

	-- Migrate template on startup
	getOrMigrateVroidTemplate()

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(char)
			task.wait(0.1)
			CharacterCustomizer.MorphPlayerToAnime(player, char)
		end)

		if player.Character then
			task.spawn(CharacterCustomizer.MorphPlayerToAnime, player, player.Character)
		end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			task.spawn(CharacterCustomizer.MorphPlayerToAnime, player, player.Character)
		end
	end
end

function CharacterCustomizer.MorphPlayerToAnime(player: Player, char: Model)
	local humanoid = char:WaitForChild("Humanoid", 10) :: Humanoid
	local hrp = char:WaitForChild("HumanoidRootPart", 10) :: BasePart
	if not humanoid or not hrp then
		warn("[CharacterCustomizer] Missing Humanoid or HumanoidRootPart!")
		return
	end

	-- 1. Anti-Trip / Stable Physics & Camera
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid.AutoRotate = true
	humanoid.HipHeight = 2.4

	-- 2. HIDE ALL DEFAULT WHITE ROBLOX BODY PARTS 100%
	local function hideDefaultPart(desc: Instance)
		if desc:IsA("BasePart") then
			if desc.Name ~= "HumanoidRootPart" and not desc:FindFirstAncestor("AnimeVRoidRig") and not desc:FindFirstAncestor("ToramSword") then
				desc.Transparency = 1
				desc.CastShadow = false
				desc.CanCollide = false
			end
		elseif desc:IsA("Decal") or desc:IsA("Texture") then
			if not desc:FindFirstAncestor("AnimeVRoidRig") then
				desc.Transparency = 1
			end
		elseif desc:IsA("Accessory") or desc:IsA("Shirt") or desc:IsA("Pants") or desc:IsA("ShirtGraphic") then
			desc:Destroy()
		end
	end

	-- Hide existing parts immediately
	for _, desc in ipairs(char:GetDescendants()) do
		hideDefaultPart(desc)
	end

	-- Catch any asynchronously loaded parts from Roblox avatar pipeline
	char.DescendantAdded:Connect(hideDefaultPart)

	-- 3. Retrieve the Anime Model Template
	local template = getOrMigrateVroidTemplate()
	if not template then
		warn("[CharacterCustomizer] VRoid Anime Model template not found anywhere!")
		return
	end

	-- Clean up old morph if respawning
	local oldMorph = char:FindFirstChild("AnimeVRoidRig")
	if oldMorph then oldMorph:Destroy() end

	-- Clone template onto character
	template.Archivable = true
	for _, desc in ipairs(template:GetDescendants()) do
		desc.Archivable = true
	end

	local vroidClone = template:Clone()
	vroidClone.Name = "AnimeVRoidRig"

	-- Unanchor all parts so it moves seamlessly with player, disable collision
	for _, part in ipairs(vroidClone:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CastShadow = true
		end
	end

	-- Scale properly to human height (~5.6 studs)
	local _, currentSize = vroidClone:GetBoundingBox()
	local height = currentSize.Y
	if height < 3 or height > 8 then
		local targetH = 5.6
		local factor = targetH / math.max(0.1, height)
		vroidClone:ScaleTo(factor)
	end

	-- Position on player
	vroidClone:PivotTo(hrp.CFrame * CFrame.new(0, -1.2, 0))
	vroidClone.Parent = char

	-- Weld firmly to HumanoidRootPart
	local primaryMesh = vroidClone:FindFirstChildWhichIsA("MeshPart", true) or vroidClone:FindFirstChildWhichIsA("BasePart", true)
	if primaryMesh then
		local weld = Instance.new("WeldConstraint")
		weld.Name = "VRoidRootWeld"
		weld.Part0 = hrp
		weld.Part1 = primaryMesh
		weld.Parent = hrp
	else
		warn("[CharacterCustomizer] Could not find BasePart/MeshPart in VRoid model to weld!")
	end

	-- 4. Equip 3D Toram Sword
	task.delay(0.2, function()
		if not char.Parent or not WeaponBuilder then return end
		local old = char:FindFirstChild("ToramSword")
		if old then old:Destroy() end

		local sword = WeaponBuilder.CreateSword()
		WeaponBuilder.EquipToCharacter(sword, char)
	end)

	print("[CharacterCustomizer] Successfully morphed player to Anime VRoid character!")
end

return CharacterCustomizer
