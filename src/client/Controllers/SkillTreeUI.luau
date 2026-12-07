--!strict
-- Medieval Dark-Fantasy Pixel-Art Skill Tree & Class Preview UI

local SkillTreeUI = {}

local PALETTE = {
	overlay = Color3.fromRGB(7, 9, 15),
	bgMain = Color3.fromRGB(16, 19, 28),
	bgHeader = Color3.fromRGB(22, 26, 38),
	bgPanel = Color3.fromRGB(20, 24, 34),
	bgCard = Color3.fromRGB(24, 28, 40),
	bgCardActive = Color3.fromRGB(28, 34, 46),
	bgCardLocked = Color3.fromRGB(18, 20, 27),
	bgCardBlocked = Color3.fromRGB(28, 18, 22),
	gold = Color3.fromRGB(198, 160, 74), -- #C6A04A Muted Gold
	steel = Color3.fromRGB(100, 141, 168), -- #648DA8 Steel Blue
	crimson = Color3.fromRGB(154, 48, 56), -- Dark Blood Red
	ivory = Color3.fromRGB(232, 225, 205),
	textMuted = Color3.fromRGB(156, 166, 184),
	borderDim = Color3.fromRGB(56, 64, 82),
	borderLocked = Color3.fromRGB(48, 52, 64),
	btnCloseBg = Color3.fromRGB(36, 22, 26),
	btnCloseText = Color3.fromRGB(218, 180, 182),
}

local function addMedievalCorners(parent: Frame, col: Color3, zIdx: number)
	local offsets = {
		{ UDim2.new(0, 0, 0, 0), 1, 1 },
		{ UDim2.new(1, -8, 0, 0), -1, 1 },
		{ UDim2.new(0, 0, 1, -8), 1, -1 },
		{ UDim2.new(1, -8, 1, -8), -1, -1 },
	}
	for _, cfg in ipairs(offsets) do
		local c = Instance.new("Frame")
		c.Size = UDim2.new(0, 8, 0, 8)
		c.Position = cfg[1]
		c.BackgroundTransparency = 1
		c.ZIndex = zIdx
		c.Parent = parent

		local hBar = Instance.new("Frame")
		hBar.Size = UDim2.new(0, 8, 0, 2)
		hBar.Position = (cfg[3] == 1) and UDim2.new(0, 0, 0, 0) or UDim2.new(0, 0, 1, -2)
		hBar.BackgroundColor3 = col
		hBar.BorderSizePixel = 0
		hBar.ZIndex = zIdx
		hBar.Parent = c

		local vBar = Instance.new("Frame")
		vBar.Size = UDim2.new(0, 2, 0, 8)
		vBar.Position = (cfg[2] == 1) and UDim2.new(0, 0, 0, 0) or UDim2.new(1, -2, 0, 0)
		vBar.BackgroundColor3 = col
		vBar.BorderSizePixel = 0
		vBar.ZIndex = zIdx
		vBar.Parent = c
	end
end

local function makePixelPadlock(parent: Instance): Frame
	local lock = Instance.new("Frame")
	lock.Name = "LockBadge"
	lock.Size = UDim2.new(0, 14, 0, 16)
	lock.Position = UDim2.new(1, -20, 0, 8)
	lock.BackgroundTransparency = 1
	lock.ZIndex = 66
	lock.Parent = parent

	local shackle = Instance.new("Frame")
	shackle.Size = UDim2.new(0, 8, 0, 6)
	shackle.Position = UDim2.new(0, 3, 0, 0)
	shackle.BackgroundTransparency = 1
	shackle.BorderSizePixel = 2
	shackle.BorderColor3 = Color3.fromRGB(130, 134, 146)
	shackle.ZIndex = 66
	shackle.Parent = lock

	local body = Instance.new("Frame")
	body.Size = UDim2.new(0, 12, 0, 10)
	body.Position = UDim2.new(0, 1, 0, 6)
	body.BackgroundColor3 = Color3.fromRGB(88, 92, 104)
	body.BorderSizePixel = 1
	body.BorderColor3 = Color3.fromRGB(40, 44, 54)
	body.ZIndex = 66
	body.Parent = lock
	return lock
end

export type SkillTreeContext = {
	screenGui: ScreenGui,
	p: any,
	skills: any,
	evolutionSlots: any,
	evolutionAssets: any,
	equippedWeaponImage: string,
	idleRight: { ImageLabel },
	atkRight: { ImageLabel },
	getFocusBranch: () -> string?,
	getBranchPoints: (string) -> number,
	getOtherBranchPoints: (string) -> number,
	applyEvolutionSprite: (string) -> (),
	applySkillStats: () -> (),
	onToggle: () -> (),
}

function SkillTreeUI.Build(ctx: SkillTreeContext): (Frame, () -> ())
	local overlay = Instance.new("Frame")
	overlay.Name = "SkillTreeOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = PALETTE.overlay
	overlay.BackgroundTransparency = 0.22
	overlay.Visible = false
	overlay.ZIndex = 60
	overlay.Parent = ctx.screenGui

	local panel = Instance.new("Frame")
	panel.Name = "SkillTreePanel"
	panel.Size = UDim2.new(0, 940, 0, 496)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.BackgroundColor3 = PALETTE.bgMain
	panel.BorderSizePixel = 2
	panel.BorderColor3 = PALETTE.gold
	panel.ZIndex = 61
	panel.Parent = overlay
	addMedievalCorners(panel, PALETTE.ivory, 64)

	-- Header Strip
	local topStrip = Instance.new("Frame")
	topStrip.Size = UDim2.new(1, 0, 0, 64)
	topStrip.BackgroundColor3 = PALETTE.bgHeader
	topStrip.BorderSizePixel = 0
	topStrip.ZIndex = 61
	topStrip.Parent = panel

	local topDivider = Instance.new("Frame")
	topDivider.Size = UDim2.new(1, -24, 0, 1)
	topDivider.Position = UDim2.new(0, 12, 1, -1)
	topDivider.BackgroundColor3 = PALETTE.gold
	topDivider.BackgroundTransparency = 0.45
	topDivider.BorderSizePixel = 0
	topDivider.ZIndex = 62
	topDivider.Parent = topStrip

	local headerIconBox = Instance.new("Frame")
	headerIconBox.Size = UDim2.new(0, 36, 0, 36)
	headerIconBox.Position = UDim2.new(0, 14, 0, 14)
	headerIconBox.BackgroundColor3 = PALETTE.bgPanel
	headerIconBox.BorderSizePixel = 1
	headerIconBox.BorderColor3 = PALETTE.gold
	headerIconBox.ZIndex = 62
	headerIconBox.Parent = panel

	local headerIcon = Instance.new("ImageLabel")
	headerIcon.Size = UDim2.new(0, 28, 0, 28)
	headerIcon.Position = UDim2.new(0, 4, 0, 4)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Image = "rbxassetid://117070491004460"
	headerIcon.ResampleMode = Enum.ResamplerMode.Pixelated
	headerIcon.ScaleType = Enum.ScaleType.Fit
	headerIcon.ZIndex = 63
	headerIcon.Parent = headerIconBox

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(0, 420, 0, 24)
	header.Position = UDim2.new(0, 60, 0, 10)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.Arcade
	header.TextSize = 18
	header.TextColor3 = PALETTE.ivory
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "KNIGHT SKILL TREE & LINEAGE"
	header.ZIndex = 62
	header.Parent = panel

	local spHeader = Instance.new("TextLabel")
	spHeader.Size = UDim2.new(0, 420, 0, 18)
	spHeader.Position = UDim2.new(0, 60, 0, 38)
	spHeader.BackgroundTransparency = 1
	spHeader.Font = Enum.Font.Arcade
	spHeader.TextSize = 12
	spHeader.TextColor3 = PALETTE.gold
	spHeader.TextXAlignment = Enum.TextXAlignment.Left
	spHeader.ZIndex = 62
	spHeader.Parent = panel

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 110, 0, 32)
	closeBtn.Position = UDim2.new(1, -124, 0, 16)
	closeBtn.BackgroundColor3 = PALETTE.btnCloseBg
	closeBtn.BorderSizePixel = 1
	closeBtn.BorderColor3 = PALETTE.crimson
	closeBtn.Font = Enum.Font.Arcade
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = PALETTE.btnCloseText
	closeBtn.Text = "[K] CLOSE"
	closeBtn.ZIndex = 62
	closeBtn.Parent = panel
	closeBtn.MouseButton1Click:Connect(ctx.onToggle)

	local evoBtn = Instance.new("TextButton")
	evoBtn.Size = UDim2.new(0, 236, 0, 32)
	evoBtn.Position = UDim2.new(1, -372, 0, 16)
	evoBtn.BackgroundColor3 = PALETTE.bgPanel
	evoBtn.BorderSizePixel = 1
	evoBtn.BorderColor3 = PALETTE.gold
	evoBtn.Font = Enum.Font.Arcade
	evoBtn.TextSize = 12
	evoBtn.TextColor3 = PALETTE.gold
	evoBtn.Text = "EVOLVE CLASS (LV 10)"
	evoBtn.ZIndex = 62
	evoBtn.Parent = panel

	local refreshFn: () -> ()

	evoBtn.MouseButton1Click:Connect(function()
		if ctx.p.level < 10 then return end
		local focus = ctx.getFocusBranch()
		if focus == "vanguard" then
			ctx.applyEvolutionSprite("AstralVanguard")
		elseif focus == "templar" then
			ctx.applyEvolutionSprite("GrandTemplar")
		elseif focus == "crimson" then
			ctx.applyEvolutionSprite("CrimsonLord")
		else
			return
		end
		ctx.applySkillStats()
		if refreshFn then refreshFn() end
	end)

	local branchDefs = {
		{
			key = "vanguard",
			title = "VANGUARD",
			sub = "Dual Blade | Swift",
			evoId = "AstralVanguard",
			weaponDesc = "Dual Sword + Cross Slash (4-Hit)",
			icon = "rbxassetid://95342071882610",
			col = PALETTE.steel,
			nodes = {
				{ tier = "t1", maxRank = 2, name = "T1: Dual Edge", short = "+Combo 4 & +12% Spd", desc = "Unlocks Cross Slash Mastery & +12% Atk Speed. On Evolution: Dual Blades!" },
				{ tier = "t2", maxRank = 2, name = "T2: Gale Flurry", short = "+Crit & Flurry", desc = "Unlocks Gale Flurry Lunge & +30% Melee Crit." },
				{ tier = "t3", maxRank = 1, name = "T3: Twin Phantom", short = "ULT: Twin Mirage", desc = "ULTIMATE: Adds Twin Phantom Mirage afterimages to every slash!" },
			}
		},
		{
			key = "templar",
			title = "TEMPLAR",
			sub = "Sword & Shield",
			evoId = "GrandTemplar",
			weaponDesc = "Sword & Shield + Holy Pillar",
			icon = "rbxassetid://117070491004460",
			col = PALETTE.gold,
			nodes = {
				{ tier = "t1", maxRank = 2, name = "T1: Aegis Shield", short = "+Guard & +25% HP", desc = "Unlocks Shield Bash Knockback & +25% Max HP. On Evolution: Aegis Shield!" },
				{ tier = "t2", maxRank = 2, name = "T2: Solar Counter", short = "+Stun & [Q] Parry", desc = "Unlocks Shield Stun Bash & [Q] Golden Solar Parry blast." },
				{ tier = "t3", maxRank = 1, name = "T3: Light Pillar", short = "ULT: Holy Pillar", desc = "ULTIMATE: Summons Holy Light Pillar + Aegis Barrier!" },
			}
		},
		{
			key = "crimson",
			title = "CRIMSON VOW",
			sub = "Blood Greatsword",
			evoId = "CrimsonLord",
			weaponDesc = "Blood Greatsword + Visor",
			icon = "rbxassetid://140719604552450",
			col = PALETTE.crimson,
			nodes = {
				{ tier = "t1", maxRank = 2, name = "T1: Blood Cleave", short = "+Cleave & Rage", desc = "Unlocks Wide Crimson Cleave & +DMG below 50% HP. On Evolution: Blood Greatsword!" },
				{ tier = "t2", maxRank = 2, name = "T2: Soul Rend", short = "+Lifesteal Slash", desc = "Unlocks Soul Rend (restores HP on hit)." },
				{ tier = "t3", maxRank = 1, name = "T3: Crimson Visor", short = "ULT: 2x DMG Mode", desc = "ULTIMATE: Crimson Visor Mode (Blood Judgment, sacrifices HP for 2x DMG)!" },
			}
		},
	}

	local previewBranchKey = "vanguard"
	local previewAnimMode = "combo"
	local previewSelectedNode: any = branchDefs[1].nodes[1]

	-- Right-Side Medieval Class Inspector
	local previewPanel = Instance.new("Frame")
	previewPanel.Size = UDim2.new(0, 276, 0, 404)
	previewPanel.Position = UDim2.new(0, 648, 0, 76)
	previewPanel.BackgroundColor3 = PALETTE.bgPanel
	previewPanel.BorderSizePixel = 1
	previewPanel.BorderColor3 = PALETTE.steel
	previewPanel.ZIndex = 62
	previewPanel.Parent = panel
	addMedievalCorners(previewPanel, PALETTE.gold, 65)

	local tabBtns: { [string]: TextButton } = {}
	for tIdx, bDef in ipairs(branchDefs) do
		local tb = Instance.new("TextButton")
		tb.Size = UDim2.new(0, 84, 0, 26)
		tb.Position = UDim2.new(0, 8 + (tIdx - 1) * 88, 0, 8)
		tb.BackgroundColor3 = PALETTE.bgCard
		tb.BorderSizePixel = 1
		tb.BorderColor3 = bDef.col
		tb.Font = Enum.Font.Arcade
		tb.TextSize = 10
		tb.TextColor3 = bDef.col
		tb.Text = (bDef.key == "crimson") and "CRIMSON" or bDef.title
		tb.ZIndex = 63
		tb.Parent = previewPanel
		tabBtns[bDef.key] = tb
	end

	-- Atmospheric Medieval Stone & Castle Stage
	local stageFrame = Instance.new("Frame")
	stageFrame.Size = UDim2.new(0, 256, 0, 150)
	stageFrame.Position = UDim2.new(0, 10, 0, 40)
	stageFrame.BackgroundColor3 = Color3.fromRGB(12, 15, 24)
	stageFrame.BorderSizePixel = 1
	stageFrame.BorderColor3 = PALETTE.borderDim
	stageFrame.ClipsDescendants = true
	stageFrame.ZIndex = 63
	stageFrame.Parent = previewPanel

	local stageBg = Instance.new("ImageLabel")
	stageBg.Size = UDim2.new(1, 0, 1, 0)
	stageBg.BackgroundTransparency = 1
	stageBg.Image = "rbxassetid://123584095711071"
	stageBg.ImageTransparency = 0.68
	stageBg.ScaleType = Enum.ScaleType.Crop
	stageBg.ZIndex = 63
	stageBg.Parent = stageFrame

	local stageFloor = Instance.new("Frame")
	stageFloor.Size = UDim2.new(1, 0, 0, 22)
	stageFloor.Position = UDim2.new(0, 0, 1, -22)
	stageFloor.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
	stageFloor.BorderSizePixel = 0
	stageFloor.ZIndex = 64
	stageFloor.Parent = stageFrame

	local stageFloorLine = Instance.new("Frame")
	stageFloorLine.Size = UDim2.new(1, 0, 0, 1)
	stageFloorLine.BackgroundColor3 = PALETTE.gold
	stageFloorLine.BackgroundTransparency = 0.55
	stageFloorLine.BorderSizePixel = 0
	stageFloorLine.ZIndex = 64
	stageFloorLine.Parent = stageFloor

	local prevSprite = Instance.new("ImageLabel")
	prevSprite.Size = UDim2.new(0, 96, 0, 82)
	prevSprite.Position = UDim2.new(0.5, -48, 1, -104)
	prevSprite.BackgroundTransparency = 1
	prevSprite.ResampleMode = Enum.ResamplerMode.Pixelated
	prevSprite.ScaleType = Enum.ScaleType.Fit
	prevSprite.ZIndex = 65
	prevSprite.Parent = stageFrame

	local modeBtn = Instance.new("TextButton")
	modeBtn.Size = UDim2.new(0, 92, 0, 20)
	modeBtn.Position = UDim2.new(1, -98, 0, 6)
	modeBtn.BackgroundColor3 = PALETTE.bgHeader
	modeBtn.BorderSizePixel = 1
	modeBtn.BorderColor3 = PALETTE.gold
	modeBtn.Font = Enum.Font.Arcade
	modeBtn.TextSize = 10
	modeBtn.TextColor3 = PALETTE.ivory
	modeBtn.Text = "ANIM: COMBO"
	modeBtn.ZIndex = 69
	modeBtn.Parent = stageFrame
	modeBtn.MouseButton1Click:Connect(function()
		previewAnimMode = (previewAnimMode == "combo") and "idle" or "combo"
		modeBtn.Text = (previewAnimMode == "combo") and "ANIM: COMBO" or "ANIM: IDLE"
	end)

	local evoNameLbl = Instance.new("TextLabel")
	evoNameLbl.Size = UDim2.new(1, -20, 0, 22)
	evoNameLbl.Position = UDim2.new(0, 10, 0, 198)
	evoNameLbl.BackgroundTransparency = 1
	evoNameLbl.Font = Enum.Font.Arcade
	evoNameLbl.TextSize = 14
	evoNameLbl.TextXAlignment = Enum.TextXAlignment.Left
	evoNameLbl.TextColor3 = PALETTE.gold
	evoNameLbl.ZIndex = 63
	evoNameLbl.Parent = previewPanel

	local evoWeaponLbl = Instance.new("TextLabel")
	evoWeaponLbl.Size = UDim2.new(1, -20, 0, 18)
	evoWeaponLbl.Position = UDim2.new(0, 10, 0, 220)
	evoWeaponLbl.BackgroundTransparency = 1
	evoWeaponLbl.Font = Enum.Font.SourceSansBold
	evoWeaponLbl.TextSize = 13
	evoWeaponLbl.TextXAlignment = Enum.TextXAlignment.Left
	evoWeaponLbl.TextColor3 = PALETTE.ivory
	evoWeaponLbl.ZIndex = 63
	evoWeaponLbl.Parent = previewPanel

	local swatchLbl = Instance.new("TextLabel")
	swatchLbl.Size = UDim2.new(0, 108, 0, 18)
	swatchLbl.Position = UDim2.new(0, 10, 0, 244)
	swatchLbl.BackgroundTransparency = 1
	swatchLbl.Font = Enum.Font.Arcade
	swatchLbl.TextSize = 10
	swatchLbl.TextXAlignment = Enum.TextXAlignment.Left
	swatchLbl.TextColor3 = PALETTE.textMuted
	swatchLbl.Text = "COLOR PALETTE:"
	swatchLbl.ZIndex = 63
	swatchLbl.Parent = previewPanel

	local swatches = {}
	for sIdx = 1, 4 do
		local sw = Instance.new("Frame")
		sw.Size = UDim2.new(0, 16, 0, 16)
		sw.Position = UDim2.new(0, 122 + (sIdx - 1) * 22, 0, 245)
		sw.BorderSizePixel = 1
		sw.BorderColor3 = PALETTE.borderDim
		sw.ZIndex = 63
		sw.Parent = previewPanel
		table.insert(swatches, sw)
	end

	local detailBox = Instance.new("Frame")
	detailBox.Size = UDim2.new(0, 256, 0, 122)
	detailBox.Position = UDim2.new(0, 10, 0, 272)
	detailBox.BackgroundColor3 = PALETTE.bgMain
	detailBox.BorderSizePixel = 1
	detailBox.BorderColor3 = PALETTE.borderDim
	detailBox.ZIndex = 63
	detailBox.Parent = previewPanel

	local detailTitle = Instance.new("TextLabel")
	detailTitle.Size = UDim2.new(1, -16, 0, 22)
	detailTitle.Position = UDim2.new(0, 8, 0, 8)
	detailTitle.BackgroundTransparency = 1
	detailTitle.Font = Enum.Font.Arcade
	detailTitle.TextSize = 13
	detailTitle.TextXAlignment = Enum.TextXAlignment.Left
	detailTitle.TextColor3 = PALETTE.gold
	detailTitle.ZIndex = 64
	detailTitle.Parent = detailBox

	local detailDesc = Instance.new("TextLabel")
	detailDesc.Size = UDim2.new(1, -16, 0, 82)
	detailDesc.Position = UDim2.new(0, 8, 0, 32)
	detailDesc.BackgroundTransparency = 1
	detailDesc.Font = Enum.Font.SourceSansBold
	detailDesc.TextSize = 13
	detailDesc.TextWrapped = true
	detailDesc.TextXAlignment = Enum.TextXAlignment.Left
	detailDesc.TextYAlignment = Enum.TextYAlignment.Top
	detailDesc.TextColor3 = PALETTE.textMuted
	detailDesc.ZIndex = 64
	detailDesc.Parent = detailBox

	local nodeRefs = {}

	local function updatePreviewInspector(bKey: string, nDef: any?)
		previewBranchKey = bKey
		local bDef = branchDefs[1]
		for _, bd in ipairs(branchDefs) do
			if bd.key == bKey then bDef = bd break end
		end
		if nDef then previewSelectedNode = nDef end
		previewPanel.BorderColor3 = bDef.col
		for k, tb in pairs(tabBtns) do
			tb.BackgroundColor3 = (k == bKey) and PALETTE.bgHeader or PALETTE.bgMain
		end
		local slot = (ctx.evolutionSlots :: any)[bDef.evoId] or ctx.evolutionSlots.Knight
		evoNameLbl.Text = "LINEAGE: " .. string.upper(slot.title)
		evoNameLbl.TextColor3 = bDef.col
		evoWeaponLbl.Text = bDef.weaponDesc
		swatches[1].BackgroundColor3 = slot.W
		swatches[2].BackgroundColor3 = slot.S
		swatches[3].BackgroundColor3 = slot.C
		swatches[4].BackgroundColor3 = slot.V

		if previewSelectedNode then
			detailTitle.Text = previewSelectedNode.name
			detailDesc.Text = previewSelectedNode.desc
		end
		if refreshFn then refreshFn() end
	end

	for _, bDef in ipairs(branchDefs) do
		tabBtns[bDef.key].MouseButton1Click:Connect(function()
			updatePreviewInspector(bDef.key, bDef.nodes[1])
		end)
	end

	-- Live Preview Animation Loop (Idle & 4-Hit Combo)
	task.spawn(function()
		local step = 0
		while overlay and overlay.Parent do
			if overlay.Visible then
				step += 1
				local curEvoId = (previewBranchKey == "templar") and "GrandTemplar" or ((previewBranchKey == "crimson") and "CrimsonLord" or "AstralVanguard")
				local evoAst = (ctx.evolutionAssets :: any)[curEvoId]
				local idx4 = ((step - 1) % 4) + 1
				if previewAnimMode == "idle" then
					prevSprite.Size = UDim2.new(0, 96, 0, 82)
					prevSprite.Position = UDim2.new(0.5, -48, 1, -104)
					prevSprite.Image = (evoAst and evoAst.idleR[idx4]) or (ctx.idleRight[idx4] and ctx.idleRight[idx4].Image or "")
					task.wait(0.16)
				else
					local cNum = math.floor((step - 1) / 4) % 4 + 1
					local cKey = "combo" .. cNum .. "R"
					local cArr = evoAst and evoAst[cKey] or nil
					prevSprite.Size = (curEvoId == "GrandTemplar" and cNum < 4) and UDim2.new(0, 84, 0, 72) or UDim2.new(0, 98, 0, 84)
					prevSprite.Position = UDim2.new(0.5, -prevSprite.Size.X.Offset / 2, 1, -22 - prevSprite.Size.Y.Offset)
					prevSprite.Image = (cArr and cArr[idx4]) or (evoAst and evoAst.atkR[idx4] or "")
					task.wait((previewBranchKey == "vanguard") and 0.085 or ((previewBranchKey == "crimson") and 0.12 or 0.10))
				end
			else
				task.wait(0.25)
			end
		end
	end)

	for bIdx, bDef in ipairs(branchDefs) do
		local colFrame = Instance.new("Frame")
		colFrame.Size = UDim2.new(0, 202, 0, 404)
		colFrame.Position = UDim2.new(0, 16 + (bIdx - 1) * 210, 0, 76)
		colFrame.BackgroundColor3 = PALETTE.bgPanel
		colFrame.BorderSizePixel = 1
		colFrame.BorderColor3 = bDef.col
		colFrame.ZIndex = 62
		colFrame.Parent = panel

		local bIconBox = Instance.new("Frame")
		bIconBox.Size = UDim2.new(0, 28, 0, 28)
		bIconBox.Position = UDim2.new(0, 10, 0, 10)
		bIconBox.BackgroundColor3 = PALETTE.bgMain
		bIconBox.BorderSizePixel = 1
		bIconBox.BorderColor3 = bDef.col
		bIconBox.ZIndex = 63
		bIconBox.Parent = colFrame

		local bIcon = Instance.new("ImageLabel")
		bIcon.Size = UDim2.new(0, 22, 0, 22)
		bIcon.Position = UDim2.new(0, 3, 0, 3)
		bIcon.BackgroundTransparency = 1
		bIcon.Image = bDef.icon
		bIcon.ResampleMode = Enum.ResamplerMode.Pixelated
		bIcon.ScaleType = Enum.ScaleType.Fit
		bIcon.ZIndex = 64
		bIcon.Parent = bIconBox

		local bTitle = Instance.new("TextLabel")
		bTitle.Size = UDim2.new(1, -46, 0, 18)
		bTitle.Position = UDim2.new(0, 44, 0, 8)
		bTitle.BackgroundTransparency = 1
		bTitle.Font = Enum.Font.Arcade
		bTitle.TextSize = 13
		bTitle.TextXAlignment = Enum.TextXAlignment.Left
		bTitle.TextColor3 = bDef.col
		bTitle.Text = bDef.title
		bTitle.ZIndex = 63
		bTitle.Parent = colFrame

		local bSub = Instance.new("TextLabel")
		bSub.Size = UDim2.new(1, -46, 0, 14)
		bSub.Position = UDim2.new(0, 44, 0, 27)
		bSub.BackgroundTransparency = 1
		bSub.Font = Enum.Font.Arcade
		bSub.TextSize = 10
		bSub.TextXAlignment = Enum.TextXAlignment.Left
		bSub.TextColor3 = PALETTE.textMuted
		bSub.Text = bDef.sub
		bSub.ZIndex = 63
		bSub.Parent = colFrame

		for nIdx, nDef in ipairs(bDef.nodes) do
			if nIdx > 1 then
				local conn = Instance.new("Frame")
				conn.Size = UDim2.new(0, 2, 0, 14)
				conn.Position = UDim2.new(0.5, -1, 0, 56 + (nIdx - 1) * 114 - 14)
				conn.BackgroundColor3 = PALETTE.gold
				conn.BackgroundTransparency = 0.3
				conn.BorderSizePixel = 0
				conn.ZIndex = 62
				conn.Parent = colFrame
			end

			local card = Instance.new("TextButton")
			card.Size = UDim2.new(0, 182, 0, 100)
			card.Position = UDim2.new(0, 10, 0, 56 + (nIdx - 1) * 114)
			card.BackgroundColor3 = PALETTE.bgCard
			card.BorderSizePixel = 1
			card.BorderColor3 = PALETTE.borderDim
			card.ClipsDescendants = true
			card.Text = ""
			card.ZIndex = 63
			card.Parent = colFrame

			local nIconBox = Instance.new("Frame")
			nIconBox.Size = UDim2.new(0, 28, 0, 28)
			nIconBox.Position = UDim2.new(0, 8, 0, 8)
			nIconBox.BackgroundColor3 = PALETTE.bgMain
			nIconBox.BorderSizePixel = 1
			nIconBox.BorderColor3 = bDef.col
			nIconBox.ZIndex = 64
			nIconBox.Parent = card

			local nIcon = Instance.new("ImageLabel")
			nIcon.Size = UDim2.new(0, 22, 0, 22)
			nIcon.Position = UDim2.new(0, 3, 0, 3)
			nIcon.BackgroundTransparency = 1
			nIcon.Image = bDef.icon
			nIcon.ResampleMode = Enum.ResamplerMode.Pixelated
			nIcon.ScaleType = Enum.ScaleType.Fit
			nIcon.ZIndex = 65
			nIcon.Parent = nIconBox

			local nTitle = Instance.new("TextLabel")
			nTitle.Size = UDim2.new(1, -46, 0, 18)
			nTitle.Position = UDim2.new(0, 42, 0, 8)
			nTitle.BackgroundTransparency = 1
			nTitle.Font = Enum.Font.Arcade
			nTitle.TextSize = 11
			nTitle.TextColor3 = PALETTE.ivory
			nTitle.TextXAlignment = Enum.TextXAlignment.Left
			nTitle.Text = nDef.name
			nTitle.ZIndex = 64
			nTitle.Parent = card

			local nDesc = Instance.new("TextLabel")
			nDesc.Size = UDim2.new(1, -48, 0, 32)
			nDesc.Position = UDim2.new(0, 42, 0, 28)
			nDesc.BackgroundTransparency = 1
			nDesc.Font = Enum.Font.SourceSansBold
			nDesc.TextSize = 12
			nDesc.TextWrapped = true
			nDesc.TextColor3 = PALETTE.textMuted
			nDesc.TextXAlignment = Enum.TextXAlignment.Left
			nDesc.TextYAlignment = Enum.TextYAlignment.Top
			nDesc.Text = nDef.short
			nDesc.ZIndex = 64
			nDesc.Parent = card

			local nRank = Instance.new("TextLabel")
			nRank.Size = UDim2.new(1, -16, 0, 18)
			nRank.Position = UDim2.new(0, 8, 1, -22)
			nRank.BackgroundTransparency = 1
			nRank.Font = Enum.Font.Arcade
			nRank.TextSize = 10
			nRank.TextXAlignment = Enum.TextXAlignment.Left
			nRank.ZIndex = 64
			nRank.Parent = card

			local maxPip = Instance.new("Frame")
			maxPip.Size = UDim2.new(0, 7, 0, 7)
			maxPip.Position = UDim2.new(1, -13, 0, 7)
			maxPip.BackgroundColor3 = PALETTE.gold
			maxPip.BorderSizePixel = 0
			maxPip.Visible = false
			maxPip.ZIndex = 66
			maxPip.Parent = card

			local lockIcon = makePixelPadlock(card)
			lockIcon.Visible = false

			card.MouseEnter:Connect(function()
				updatePreviewInspector(bDef.key, nDef)
			end)

			card.MouseButton1Click:Connect(function()
				updatePreviewInspector(bDef.key, nDef)
				if ctx.p.sp <= 0 then return end
				if ctx.getOtherBranchPoints(bDef.key) > 0 then return end
				local bTbl = (ctx.skills :: any)[bDef.key]
				local cur = bTbl[nDef.tier]
				if cur >= nDef.maxRank then return end
				if nDef.tier == "t2" and bTbl.t1 < 1 then return end
				if nDef.tier == "t3" and ctx.getBranchPoints(bDef.key) < 4 then return end
				bTbl[nDef.tier] += 1
				ctx.p.sp -= 1
				if ctx.p.classId ~= bDef.evoId then
					ctx.applyEvolutionSprite(bDef.evoId)
				end
				ctx.applySkillStats()
				if refreshFn then refreshFn() end
			end)

			table.insert(nodeRefs, {
				branch = bDef.key,
				col = bDef.col,
				nodeDef = nDef,
				tier = nDef.tier,
				maxRank = nDef.maxRank,
				card = card,
				iconBox = nIconBox,
				icon = nIcon,
				rankLbl = nRank,
				lockIcon = lockIcon,
				maxPip = maxPip,
			})
		end
	end

	refreshFn = function()
		spHeader.Text = string.format("LEVEL %d / %d   |   SKILL POINTS (SP): %d", ctx.p.level, ctx.p.maxLevel, ctx.p.sp)
		if ctx.p.classId ~= "Knight" then
			evoBtn.Text = "EVOLVED: " .. string.upper(ctx.p.className)
		end
		for _, nr in ipairs(nodeRefs) do
			local bTbl = (ctx.skills :: any)[nr.branch]
			local cur = bTbl[nr.tier]
			local bPts = ctx.getBranchPoints(nr.branch)
			local otherPts = ctx.getOtherBranchPoints(nr.branch)
			local isLockedByOther = (otherPts > 0)
			local isPrereqMet = true
			if nr.tier == "t2" and bTbl.t1 < 1 then isPrereqMet = false end
			if nr.tier == "t3" and bPts < 4 then isPrereqMet = false end
			local isSelected = (previewSelectedNode == nr.nodeDef)

			nr.lockIcon.Visible = isLockedByOther
			nr.maxPip.Visible = (cur >= nr.maxRank)

			if cur >= nr.maxRank then
				nr.card.BackgroundColor3 = PALETTE.bgCardActive
				nr.card.BorderColor3 = isSelected and PALETTE.gold or nr.col
				nr.card.BorderSizePixel = isSelected and 2 or 1
				nr.iconBox.BorderColor3 = PALETTE.gold
				nr.icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
				nr.rankLbl.TextColor3 = PALETTE.gold
				nr.rankLbl.Text = string.format("MAXED [%d/%d]", cur, nr.maxRank)
			elseif isLockedByOther then
				nr.card.BackgroundColor3 = PALETTE.bgCardBlocked
				nr.card.BorderColor3 = isSelected and PALETTE.gold or PALETTE.crimson
				nr.card.BorderSizePixel = isSelected and 2 or 1
				nr.iconBox.BorderColor3 = PALETTE.borderLocked
				nr.icon.ImageColor3 = Color3.fromRGB(95, 98, 108)
				nr.rankLbl.TextColor3 = PALETTE.crimson
				nr.rankLbl.Text = "LOCKED (OTHER BRANCH)"
			elseif not isPrereqMet then
				nr.card.BackgroundColor3 = PALETTE.bgCardLocked
				nr.card.BorderColor3 = isSelected and PALETTE.gold or PALETTE.borderLocked
				nr.card.BorderSizePixel = isSelected and 2 or 1
				nr.iconBox.BorderColor3 = PALETTE.borderLocked
				nr.icon.ImageColor3 = Color3.fromRGB(95, 98, 108)
				nr.rankLbl.TextColor3 = PALETTE.textMuted
				nr.rankLbl.Text = (nr.tier == "t3") and string.format("NEEDS 4 PTS (%d/4)", bPts) or "NEEDS TIER 1"
			elseif ctx.p.sp > 0 then
				nr.card.BackgroundColor3 = PALETTE.bgCard
				nr.card.BorderColor3 = isSelected and PALETTE.gold or nr.col
				nr.card.BorderSizePixel = isSelected and 2 or 1
				nr.iconBox.BorderColor3 = nr.col
				nr.icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
				nr.rankLbl.TextColor3 = PALETTE.gold
				nr.rankLbl.Text = string.format("UPGRADE [%d/%d] (+1 SP)", cur, nr.maxRank)
			else
				nr.card.BackgroundColor3 = PALETTE.bgCard
				nr.card.BorderColor3 = isSelected and PALETTE.gold or PALETTE.borderDim
				nr.card.BorderSizePixel = isSelected and 2 or 1
				nr.iconBox.BorderColor3 = nr.col
				nr.icon.ImageColor3 = Color3.fromRGB(220, 220, 225)
				nr.rankLbl.TextColor3 = PALETTE.textMuted
				nr.rankLbl.Text = string.format("RANK [%d/%d] (NEEDS SP)", cur, nr.maxRank)
			end
		end
	end

	updatePreviewInspector("vanguard", branchDefs[1].nodes[1])

	return overlay, refreshFn
end

return SkillTreeUI
