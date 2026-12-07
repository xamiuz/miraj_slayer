local ContentProvider = game:GetService("ContentProvider")
local VillageNPCs = {}

local NPC_IDLE_FRAMES = {
	smith = {
		"rbxassetid://95872159129967",
		"rbxassetid://103741105051487",
		"rbxassetid://135491510220223",
		"rbxassetid://82206451924368",
	},
	master = {
		"rbxassetid://129097180419379",
		"rbxassetid://80483240987505",
		"rbxassetid://88176174957149",
		"rbxassetid://108096784353446",
	},
	merchant = {
		"rbxassetid://139595532839986",
		"rbxassetid://72301852771858",
		"rbxassetid://98160832325164",
		"rbxassetid://87211243208141",
	},
	keeper = {
		"rbxassetid://96562372040630",
		"rbxassetid://102340322658355",
		"rbxassetid://72047174605377",
		"rbxassetid://125244077362356",
	},
}

local NPC_IDLE_SPEED = {
	smith = 0.22,
	master = 0.24,
	merchant = 0.21,
	keeper = 0.26,
}

function VillageNPCs.Build(villageLayer: Frame, kind: string, nx: number, ny: number): Frame
	local npc = Instance.new("Frame")
	npc.Name = "NPC_" .. kind
	npc.Size = UDim2.new(0, 96, 0, 96)
	-- Align boots (y=90 inside 96x96 PNG) flush with Knight's ground baseline (y=484)
	npc.Position = UDim2.new(0, nx, 0, 394)
	npc.BackgroundTransparency = 1
	npc.ZIndex = 15
	npc.Parent = villageLayer

	-- Crisp pixel ground shadow directly under NPC boots
	local shadow = Instance.new("Frame")
	shadow.Name = "PixelShadow"
	shadow.Size = UDim2.new(0, 44, 0, 6)
	shadow.Position = UDim2.new(0.5, -22, 0, 87)
	shadow.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	shadow.BackgroundTransparency = 0.42
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 14
	shadow.Parent = npc

	local assetList: { string } = (NPC_IDLE_FRAMES :: any)[kind] or NPC_IDLE_FRAMES.master
	local frames: { ImageLabel } = {}
	for i, assetId in ipairs(assetList) do
		local img = Instance.new("ImageLabel")
		img.Name = "IdleFrame" .. tostring(i)
		img.Size = UDim2.new(1, 0, 1, 0)
		img.Position = UDim2.new(0, 0, 0, 0)
		img.BackgroundTransparency = 1
		img.Image = assetId
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ScaleType = Enum.ScaleType.Fit
		img.Visible = true
		-- Use 0.99 instead of 1 during initial preload so Roblox doesn't cull texture decode
		img.ImageTransparency = (i == 1) and 0 or 0.99
		img.ZIndex = (i == 1) and 17 or 16
		img.Parent = npc
		table.insert(frames, img)
	end

	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(frames)
		end)
		task.wait(0.2 + math.random() * 0.25)
		for i, f in ipairs(frames) do
			if i ~= 1 then
				f.ImageTransparency = 1
			end
		end
		local idx = 1
		local step = (NPC_IDLE_SPEED :: any)[kind] or 0.22
		while npc and npc.Parent do
			task.wait(step)
			if not npc or not npc.Parent then break end
			local nextIdx = (idx % #frames) + 1
			local curImg = frames[idx]
			local nextImg = frames[nextIdx]
			if nextImg then
				nextImg.ZIndex = 17
				nextImg.ImageTransparency = 0
				if curImg and curImg ~= nextImg then
					curImg.ZIndex = 16
					curImg.ImageTransparency = 1
				end
				idx = nextIdx
			end
		end
	end)

	return npc
end

return VillageNPCs
