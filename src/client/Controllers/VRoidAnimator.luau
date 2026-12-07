local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local VRoidAnimator = {}

local bones = {}

-- Strict VRoid / Roblox Bone Matcher
local function findBone(char: Model, exactName: string, side: string, partType: string): Bone?
	-- 1. Try exact VRoid standard name first
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Bone") and desc.Name == exactName then
			return desc
		end
	end

	-- 2. Fallback with strict pattern (requires _L_ or _R_ boundary)
	side = side:upper()
	local sidePattern = "_" .. side .. "_"
	partType = partType:lower()

	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Bone") then
			local n = desc.Name
			if n:find(sidePattern) then
				local nLower = n:lower()
				if partType == "upperarm" and (nLower:find("upperarm") or (nLower:find("arm") and not nLower:find("lower") and not nLower:find("fore"))) then
					return desc
				elseif partType == "lowerarm" and (nLower:find("lowerarm") or nLower:find("forearm")) then
					return desc
				elseif partType == "hand" and nLower:find("hand") and not nLower:find("thumb") and not nLower:find("index") then
					return desc
				elseif partType == "upperleg" and (nLower:find("upperleg") or nLower:find("thigh")) and not nLower:find("lower") and not nLower:find("calf") then
					return desc
				elseif partType == "lowerleg" and (nLower:find("lowerleg") or nLower:find("calf") or nLower:find("shin")) then
					return desc
				end
			end
		end
	end
	return nil
end

local function cacheBones(char: Model)
	bones = {
		LeftArm = findBone(char, "J_Bip_L_UpperArm", "L", "upperarm"),
		RightArm = findBone(char, "J_Bip_R_UpperArm", "R", "upperarm"),
		LeftForearm = findBone(char, "J_Bip_L_LowerArm", "L", "lowerarm"),
		RightForearm = findBone(char, "J_Bip_R_LowerArm", "R", "lowerarm"),
		LeftHand = findBone(char, "J_Bip_L_Hand", "L", "hand"),
		RightHand = findBone(char, "J_Bip_R_Hand", "R", "hand"),

		LeftThigh = findBone(char, "J_Bip_L_UpperLeg", "L", "upperleg"),
		RightThigh = findBone(char, "J_Bip_R_UpperLeg", "R", "upperleg"),
		LeftCalf = findBone(char, "J_Bip_L_LowerLeg", "L", "lowerleg"),
		RightCalf = findBone(char, "J_Bip_R_LowerLeg", "R", "lowerleg"),

		Spine = char:FindFirstChild("J_Bip_C_Spine", true) or char:FindFirstChild("J_Bip_C_Chest", true),
		Head = char:FindFirstChild("J_Bip_C_Head", true),
		Hips = char:FindFirstChild("J_Bip_C_Hips", true),
	}

	print(string.format("[VRoidAnimator] Cached bones: L_Arm=%s, R_Arm=%s, L_Leg=%s, R_Leg=%s",
		tostring(bones.LeftArm and bones.LeftArm.Name),
		tostring(bones.RightArm and bones.RightArm.Name),
		tostring(bones.LeftThigh and bones.LeftThigh.Name),
		tostring(bones.RightThigh and bones.RightThigh.Name)
	))
end

-- Client-side instant hiding of default blocky Roblox parts
local function hideDefaultRobloxParts(char: Model)
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			if desc.Name ~= "HumanoidRootPart" and not desc:FindFirstAncestor("AnimeVRoidRig") and not desc:FindFirstAncestor("ToramSword") then
				desc.LocalTransparencyModifier = 1
				desc.Transparency = 1
				desc.CastShadow = false
			end
		elseif desc:IsA("Decal") or desc:IsA("Texture") then
			if not desc:FindFirstAncestor("AnimeVRoidRig") then
				desc.Transparency = 1
			end
		end
	end
end

function VRoidAnimator.Init()
	player.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		hideDefaultRobloxParts(char)
		cacheBones(char)
	end)

	if player.Character then
		hideDefaultRobloxParts(player.Character)
		cacheBones(player.Character)
	end

	RunService.RenderStepped:Connect(function()
		local char = player.Character
		if not char then return end

		hideDefaultRobloxParts(char)

		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then return end

		if not bones.LeftArm or not bones.RightArm then
			cacheBones(char)
			if not bones.LeftArm and not bones.RightArm then return end
		end

		local t = tick()
		local moveSpeed = hum.MoveDirection.Magnitude
		local isMoving = moveSpeed > 0.1

		-- =======================================================
		-- 1. NATURAL STANDING / IDLE POSE (Relax Arms Down to Hips)
		-- =======================================================
		if not isMoving then
			local breath = math.sin(t * 2.5) * 0.03

			-- Lower Left Arm down to left side
			if bones.LeftArm then
				bones.LeftArm.Transform = CFrame.Angles(0, 0, math.rad(-75) - breath)
			end

			-- Lower Right Arm down to right hip near sword handle
			if bones.RightArm then
				bones.RightArm.Transform = CFrame.Angles(math.rad(-15), 0, math.rad(70) + breath)
			end

			-- Forearms: natural inward resting curve
			if bones.LeftForearm then
				bones.LeftForearm.Transform = CFrame.Angles(0, 0, math.rad(-15))
			end
			if bones.RightForearm then
				bones.RightForearm.Transform = CFrame.Angles(0, 0, math.rad(20))
			end

			-- Legs upright
			if bones.LeftThigh then bones.LeftThigh.Transform = CFrame.Angles(0, 0, 0) end
			if bones.RightThigh then bones.RightThigh.Transform = CFrame.Angles(0, 0, 0) end
			if bones.LeftCalf then bones.LeftCalf.Transform = CFrame.Angles(0, 0, 0) end
			if bones.RightCalf then bones.RightCalf.Transform = CFrame.Angles(0, 0, 0) end

			if bones.Spine then
				bones.Spine.Transform = CFrame.Angles(breath * 0.4, 0, 0)
			end

		-- =======================================================
		-- 2. RUNNING / WALKING CYCLE (Strides, Arm Swings, Leg Strides)
		-- =======================================================
		else
			local stepFreq = 12
			local legCycle = math.sin(t * stepFreq)
			local armCycle = math.sin(t * stepFreq)

			-- Left Arm swinging naturally along body
			if bones.LeftArm then
				bones.LeftArm.Transform = CFrame.Angles(-armCycle * math.rad(30), 0, math.rad(-70))
			end

			-- Right Arm holding sword near hip with slight compensation
			if bones.RightArm then
				bones.RightArm.Transform = CFrame.Angles(math.rad(-15) + armCycle * math.rad(15), 0, math.rad(68))
			end

			-- Legs running forward/backward
			if bones.LeftThigh then
				bones.LeftThigh.Transform = CFrame.Angles(legCycle * math.rad(38), 0, 0)
			end
			if bones.RightThigh then
				bones.RightThigh.Transform = CFrame.Angles(-legCycle * math.rad(38), 0, 0)
			end

			-- Knee bending during backswing
			if bones.LeftCalf then
				local bend = (legCycle < 0) and (math.abs(legCycle) * math.rad(45)) or 0
				bones.LeftCalf.Transform = CFrame.Angles(bend, 0, 0)
			end
			if bones.RightCalf then
				local bend = (legCycle > 0) and (math.abs(legCycle) * math.rad(45)) or 0
				bones.RightCalf.Transform = CFrame.Angles(bend, 0, 0)
			end

			-- Spine tilt during run
			if bones.Spine then
				bones.Spine.Transform = CFrame.Angles(math.rad(8), math.sin(t * stepFreq) * math.rad(4), 0)
			end
		end
	end)
end

return VRoidAnimator
