local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

print("[Server] === Dungeon Slasher 2D Pure Canvas Server Starting ===")

-- Anchor 3D character in empty void space so it never falls or collides with 3D parts
local function setupVoidAnchor(char: Model)
	local hrp = char:WaitForChild("HumanoidRootPart", 10) :: BasePart
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid
	if not hrp or not hum then return end

	hrp.Anchored = true
	hrp.CFrame = CFrame.new(0, 500, 0)
	hrp.Transparency = 1
	hrp.CanCollide = false

	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Transparency = 1
			desc.CastShadow = false
			desc.CanCollide = false
		elseif desc:IsA("Decal") then
			desc.Transparency = 1
		elseif desc:IsA("Accessory") or desc:IsA("Shirt") or desc:IsA("Pants") then
			desc:Destroy()
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		task.wait(0.1)
		setupVoidAnchor(char)
	end)
	if player.Character then
		setupVoidAnchor(player.Character)
	end
end)

for _, p in ipairs(Players:GetPlayers()) do
	if p.Character then setupVoidAnchor(p.Character) end
end

print("[Server] Dungeon Slasher 2D Pure Canvas Server Ready!")
