local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local TargetController = {}
local currentTarget: Model? = nil
local targetHighlight: Highlight? = nil

local onTargetChangedCallbacks = {}

function TargetController.Init()
	targetHighlight = Instance.new("Highlight")
	targetHighlight.Name = "TargetLockHighlight"
	targetHighlight.FillColor = Color3.fromRGB(240, 60, 60)
	targetHighlight.FillTransparency = 0.8
	targetHighlight.OutlineColor = Color3.fromRGB(255, 220, 50)
	targetHighlight.OutlineTransparency = 0.1
	targetHighlight.Enabled = false
	targetHighlight.Parent = Workspace

	-- Click to target
	mouse.Button1Down:Connect(function()
		local target = mouse.Target
		if not target then return end

		local model = target:FindFirstAncestorOfClass("Model")
		if model and model.Parent and model.Parent.Name == "Monsters" then
			TargetController.SetTarget(model)
		end
	end)

	-- Tab key to cycle target
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.Tab then
			TargetController.TargetNearest()
		end
	end)

	-- Check target death or deletion
	task.spawn(function()
		while true do
			task.wait(0.2)
			if currentTarget then
				if not currentTarget.Parent or not currentTarget:FindFirstChild("Humanoid") or currentTarget.Humanoid.Health <= 0 then
					TargetController.SetTarget(nil)
				end
			end
		end
	end)
end

function TargetController.SetTarget(target: Model?)
	if currentTarget == target then return end
	currentTarget = target

	if currentTarget and currentTarget.PrimaryPart then
		targetHighlight.Adornee = currentTarget
		targetHighlight.Enabled = true
	else
		targetHighlight.Enabled = false
		targetHighlight.Adornee = nil
	end

	for _, callback in ipairs(onTargetChangedCallbacks) do
		task.spawn(callback, currentTarget)
	end
end

function TargetController.TargetNearest()
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	local mobFolder = Workspace:FindFirstChild("Monsters")
	if not mobFolder then return end

	local hrpPos = char.HumanoidRootPart.Position
	local nearestModel: Model? = nil
	local nearestDist = 60

	for _, mob in ipairs(mobFolder:GetChildren()) do
		if mob:IsA("Model") and mob.PrimaryPart and mob:FindFirstChild("Humanoid") and mob.Humanoid.Health > 0 then
			local dist = (mob.PrimaryPart.Position - hrpPos).Magnitude
			if dist < nearestDist then
				nearestDist = dist
				nearestModel = mob
			end
		end
	end

	if nearestModel then
		TargetController.SetTarget(nearestModel)
	end
end

function TargetController.GetCurrentTarget(): Model?
	return currentTarget
end

function TargetController.OnTargetChanged(callback: (target: Model?) -> ())
	table.insert(onTargetChangedCallbacks, callback)
end

return TargetController
