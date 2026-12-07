local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatsConfig = require(Shared.Config.StatsConfig)
local Remotes = require(Shared.Network.Remotes)

local player = Players.LocalPlayer
local TargetController: any

local CombatController = {}
local isAttacking = false

local attackRemote: RemoteEvent
local skillRemote: RemoteEvent

function CombatController.Init(targetCtrl)
	TargetController = targetCtrl
	attackRemote = Remotes.GetRemoteEvent("AttackRequest")
	skillRemote = Remotes.GetRemoteEvent("SkillRequest")

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		if input.KeyCode == Enum.KeyCode.F then
			CombatController.ExecuteNormalAttack()
		elseif input.KeyCode == Enum.KeyCode.One then
			CombatController.ExecuteSkill("HardHit")
		elseif input.KeyCode == Enum.KeyCode.Two then
			CombatController.ExecuteSkill("Astute")
		elseif input.KeyCode == Enum.KeyCode.Three then
			CombatController.ExecuteSkill("SonicWave")
		end
	end)
end

function CombatController.FaceTarget(target: Model)
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") or not target.PrimaryPart then return end

	local hrp = char.HumanoidRootPart
	local targetPos = target.PrimaryPart.Position
	local lookAt = Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z)

	hrp.CFrame = CFrame.lookAt(hrp.Position, lookAt)
end

function CombatController.SetTrailEnabled(char: Model, enabled: boolean)
	local sword = char:FindFirstChild("ToramSword")
	if not sword then return end
	local blade = sword:FindFirstChild("Blade")
	if not blade then return end
	local trail = blade:FindFirstChild("SlashTrail") :: Trail
	if trail then
		trail.Enabled = enabled
	end
end

-- Procedural dynamic sword swing animation
function CombatController.PlaySwordSwing(char: Model, swingType: string)
	local rightUpperArm = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
	local shoulder = rightUpperArm and (rightUpperArm:FindFirstChild("RightShoulder") or char:FindFirstChild("Torso") and char.Torso:FindFirstChild("Right Shoulder"))

	CombatController.SetTrailEnabled(char, true)

	-- Visual Slash Effect in front of player
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local slashMesh = Instance.new("Part")
		slashMesh.Size = Vector3.new(4.5, 0.2, 1.2)
		slashMesh.Material = Enum.Material.Neon
		slashMesh.Color = swingType == "HardHit" and Color3.fromRGB(255, 170, 50)
			or swingType == "Astute" and Color3.fromRGB(255, 90, 160)
			or swingType == "SonicWave" and Color3.fromRGB(90, 220, 255)
			or Color3.fromRGB(255, 230, 120)
		slashMesh.CanCollide = false
		slashMesh.Anchored = true

		if swingType == "HardHit" then
			-- Vertical overhead smash
			slashMesh.CFrame = hrp.CFrame * CFrame.new(0, 0, -2.5) * CFrame.Angles(math.rad(90), 0, 0)
		else
			-- Horizontal arc slash
			slashMesh.CFrame = hrp.CFrame * CFrame.new(0, 0, -2.5) * CFrame.Angles(0, 0, math.rad(math.random(-25, 25)))
		end

		slashMesh.Parent = workspace

		local tween = TweenService:Create(slashMesh, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = slashMesh.Size * 1.6
		})
		tween:Play()
		Debris:AddItem(slashMesh, 0.2)
	end

	task.delay(0.22, function()
		CombatController.SetTrailEnabled(char, false)
	end)
end

-- Launches crescent sonic blade projectile for Sonic Wave
function CombatController.LaunchSonicWave(char: Model, target: Model)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp or not target.PrimaryPart then return end

	local wave = Instance.new("Part")
	wave.Name = "SonicWaveProjectile"
	wave.Size = Vector3.new(5, 0.3, 2)
	wave.Color = Color3.fromRGB(90, 220, 255)
	wave.Material = Enum.Material.Neon
	wave.CanCollide = false
	wave.Anchored = true
	wave.CFrame = CFrame.lookAt(hrp.Position + Vector3.new(0, 0.5, 0), target.PrimaryPart.Position)
	wave.Parent = workspace

	local startPos = wave.Position
	local endPos = target.PrimaryPart.Position
	local distance = (endPos - startPos).Magnitude
	local duration = math.clamp(distance / 45, 0.1, 0.45)

	local tween = TweenService:Create(wave, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		CFrame = CFrame.lookAt(endPos, endPos + hrp.CFrame.LookVector)
	})
	tween:Play()

	tween.Completed:Connect(function()
		-- Impact burst
		local burst = Instance.new("Part")
		burst.Shape = Enum.PartType.Ball
		burst.Size = Vector3.new(3, 3, 3)
		burst.Color = Color3.fromRGB(150, 230, 255)
		burst.Material = Enum.Material.Neon
		burst.CanCollide = false
		burst.Anchored = true
		burst.CFrame = CFrame.new(endPos)
		burst.Parent = workspace

		local bTween = TweenService:Create(burst, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Size = Vector3.new(6, 6, 6),
			Transparency = 1
		})
		bTween:Play()
		Debris:AddItem(burst, 0.22)
		wave:Destroy()
	end)
end

function CombatController.ExecuteNormalAttack()
	local target = TargetController.GetCurrentTarget()
	if not target then
		TargetController.TargetNearest()
		target = TargetController.GetCurrentTarget()
	end
	if not target then return end

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	CombatController.FaceTarget(target)
	CombatController.PlaySwordSwing(char, "Normal")

	attackRemote:FireServer(target)
end

function CombatController.ExecuteSkill(skillId: string)
	local target = TargetController.GetCurrentTarget()
	if not target then
		TargetController.TargetNearest()
		target = TargetController.GetCurrentTarget()
	end
	if not target then return end

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	CombatController.FaceTarget(target)
	CombatController.PlaySwordSwing(char, skillId)

	if skillId == "SonicWave" then
		CombatController.LaunchSonicWave(char, target)
	end

	skillRemote:FireServer(skillId, target)
end

return CombatController
