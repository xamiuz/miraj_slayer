local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local CombatTactics = {}

export type TacticDef = {
	id: string,
	name: string,
	tag: string,
	color: Color3,
	desc: string,
}

CombatTactics.ICONS = {
	BOOK = "rbxassetid://85271712728671",
	SHADOW = "rbxassetid://99954827549581",
	THUNDER = "rbxassetid://125207957707421",
	ICE = "rbxassetid://121273115733853",
	FIRE = "rbxassetid://140719604552450",
	BLADE = "rbxassetid://95342071882610",
	ENERGY = "rbxassetid://125207957707421",
}

CombatTactics.SYNERGIES = {
	SHADOW = { name = "Umbral Resonance", req = 2, color = Color3.fromRGB(168, 85, 247), desc = "SHADOW Focus (2+): Shadow active on Combo 2 & 3, +35% Shadow DMG." },
	THUNDER = { name = "Storm Overload", req = 2, color = Color3.fromRGB(56, 189, 248), desc = "THUNDER Focus (2+): Lightning strikes ALL nearby enemies + bonus Crit DMG." },
	ICE = { name = "Absolute Zero", req = 2, color = Color3.fromRGB(103, 232, 249), desc = "ICE Focus (2+): Frozen enemies take +35% DMG & shatter on death." },
	FIRE = { name = "Inferno Core", req = 2, color = Color3.fromRGB(249, 115, 22), desc = "FIRE Focus (2+): Burn ticks 2x faster & triggers fiery blast on burn." },
	BLADE = { name = "Sword Saint", req = 2, color = Color3.fromRGB(250, 204, 21), desc = "BLADE Focus (2+): +18% Attack Speed & Combo Rank never drops below B." },
	ENERGY = { name = "Infinite Flux", req = 2, color = Color3.fromRGB(52, 211, 153), desc = "Fokus ENERGY (2+): Perfect Evade pulihkan +15 HP & reset 1 Stamina Dash." },
}

CombatTactics.CATALOG = {
	{ id = "shadow_echo", name = "Umbral Echo", tag = "SHADOW", color = Color3.fromRGB(168, 85, 247), desc = "3rd Combo summons an afterimage follow-up slash (+65% DMG)." },
	{ id = "shadow_dash", name = "Phantom Step", tag = "SHADOW", color = Color3.fromRGB(168, 85, 247), desc = "Dash leaves a shadow burst that slashes enemies behind you." },
	{ id = "volt_chain", name = "Volt Chain", tag = "THUNDER", color = Color3.fromRGB(56, 189, 248), desc = "Combo 2+ & Crits trigger chain lightning to nearby enemies." },
	{ id = "volt_strike", name = "Thunderfall", tag = "THUNDER", color = Color3.fromRGB(56, 189, 248), desc = "3rd Combo drops a vertical lightning strike onto the target area." },
	{ id = "frost_burst", name = "Glacial Burst", tag = "ICE", color = Color3.fromRGB(103, 232, 249), desc = "Dash & Parry unleash a frost nova, slowing enemies by 55% for 2.5s." },
	{ id = "frost_lance", name = "Ice Spikes", tag = "ICE", color = Color3.fromRGB(103, 232, 249), desc = "2nd Combo erupts ice spikes ahead that pierce enemies." },
	{ id = "burn_blaze", name = "Crimson Blaze", tag = "FIRE", color = Color3.fromRGB(249, 115, 22), desc = "3rd Combo & Ultimate ignite enemies (DMG every 0.4s)." },
	{ id = "burn_nova", name = "Ember Ring", tag = "FIRE", color = Color3.fromRGB(249, 115, 22), desc = "Parry or Dash near enemies triggers an AoE fire ring blast." },
	{ id = "blade_momentum", name = "Entropy Edge", tag = "BLADE", color = Color3.fromRGB(250, 204, 21), desc = "+6% Attack Speed per Combo Rank tier (C -> SSS)." },
	{ id = "blade_execute", name = "Executioner", tag = "BLADE", color = Color3.fromRGB(250, 204, 21), desc = "+45% DMG against enemies below 45% HP." },
	{ id = "surge_overdrive", name = "Mana Overdrive", tag = "ENERGY", color = Color3.fromRGB(52, 211, 153), desc = "+50% MP gain & AoE energy burst when MP reaches 100." },
	{ id = "surge_siphon", name = "Entropy Siphon", tag = "ENERGY", color = Color3.fromRGB(52, 211, 153), desc = "Every kill restores +15 MP & +8 HP." },
}

local activeTactics: { [string]: number } = {}
local mp = 40
local maxMp = 100
local comboHits = 0
local comboExpireAt = 0

local mpFill: Frame? = nil
local mpLabel: TextLabel? = nil
local comboPanel: Frame? = nil
local comboCountLbl: TextLabel? = nil
local comboRankLbl: TextLabel? = nil
local tacticOverlay: Frame? = nil
local bookOverlay: Frame? = nil
local leftPageScroll: ScrollingFrame? = nil
local rightPageScroll: ScrollingFrame? = nil
local bookBadgeLbl: TextLabel? = nil
local isDraftOpen = false
local draftPickCallbacks: { () -> () } = {}

function CombatTactics.ResetRun()
	table.clear(activeTactics)
	mp = 40
	comboHits = 0
	comboExpireAt = 0
	CombatTactics.RefreshHUD()
end

function CombatTactics.Has(id: string): number
	return activeTactics[id] or 0
end

function CombatTactics.GetElementLevel(tag: string): number
	local total = 0
	for _, tac in ipairs(CombatTactics.CATALOG) do
		if tac.tag == tag then
			total += (activeTactics[tac.id] or 0)
		end
	end
	return total
end

function CombatTactics.HasSynergy(tag: string): boolean
	local syn = (CombatTactics.SYNERGIES :: any)[tag]
	return syn ~= nil and CombatTactics.GetElementLevel(tag) >= syn.req
end

function CombatTactics.GetMP(): number
	return mp
end

function CombatTactics.AddMP(amount: number, world: Frame?, px: number?, py: number?, onOverdrive: ((number) -> ())?)
	local mult = (CombatTactics.Has("surge_overdrive") > 0) and 1.5 or 1.0
	mp = math.min(maxMp, mp + math.floor(amount * mult))
	if mp >= maxMp and CombatTactics.Has("surge_overdrive") > 0 and world and px and py then
		mp = 30
		CombatTactics.SpawnBurstRing(world, px + 48, py + 46, Color3.fromRGB(52, 211, 153), 190)
		if onOverdrive then
			onOverdrive(18000 * CombatTactics.Has("surge_overdrive"))
		end
	end
	CombatTactics.RefreshHUD()
end

function CombatTactics.GetComboRank(): (string, Color3, number)
	if comboHits >= 35 then return "SSS", Color3.fromRGB(250, 204, 21), 5
	elseif comboHits >= 24 then return "SS", Color3.fromRGB(249, 115, 22), 4
	elseif comboHits >= 15 then return "S", Color3.fromRGB(239, 68, 68), 3
	elseif comboHits >= 9 then return "A", Color3.fromRGB(168, 85, 247), 2
	elseif comboHits >= 4 or CombatTactics.HasSynergy("BLADE") then return "B", Color3.fromRGB(56, 189, 248), 1
	else return "C", Color3.fromRGB(186, 230, 253), 0
	end
end

function CombatTactics.RegisterHit()
	comboHits += 1
	comboExpireAt = tick() + 2.8
	CombatTactics.RefreshHUD()
end

function CombatTactics.Tick(now: number)
	if comboHits > 0 and now > comboExpireAt then
		comboHits = 0
		CombatTactics.RefreshHUD()
	end
end

function CombatTactics.TryPickDraftKey(idx: number): boolean
	if not isDraftOpen then return false end
	local fn = draftPickCallbacks[idx]
	if fn then
		fn()
		return true
	end
	return false
end

local function makeIcon(parent: Instance, assetId: string, sz: number, pos: UDim2, z: number)
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(0, sz, 0, sz)
	img.Position = pos
	img.BackgroundTransparency = 1
	img.Image = assetId
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ScaleType = Enum.ScaleType.Fit
	img.ZIndex = z
	img.Parent = parent
	return img
end

local function refreshBookPages()
	if not leftPageScroll or not rightPageScroll then return end
	for _, ch in ipairs(leftPageScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end
	for _, ch in ipairs(rightPageScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	-- LEFT PAGE: 6 Element Synergies with real Pixel Icons
	local ly = 4
	for _, tag in ipairs({ "SHADOW", "THUNDER", "ICE", "FIRE", "BLADE", "ENERGY" }) do
		local syn = (CombatTactics.SYNERGIES :: any)[tag]
		local lv = CombatTactics.GetElementLevel(tag)
		local unlocked = lv >= syn.req

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 58)
		row.Position = UDim2.new(0, 4, 0, ly)
		row.BackgroundColor3 = unlocked and Color3.fromRGB(30, 24, 42) or Color3.fromRGB(20, 17, 26)
		row.BorderSizePixel = 1
		row.BorderColor3 = unlocked and syn.color or Color3.fromRGB(68, 56, 46)
		row.ZIndex = 77
		row.Parent = leftPageScroll

		makeIcon(row, (CombatTactics.ICONS :: any)[tag] or CombatTactics.ICONS.BLADE, 32, UDim2.new(0, 6, 0, 13), 78)

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -48, 0, 18)
		tLbl.Position = UDim2.new(0, 44, 0, 4)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Arcade
		tLbl.TextSize = 11
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.TextColor3 = unlocked and syn.color or Color3.fromRGB(185, 170, 150)
		tLbl.Text = string.format("%s [%d/%d] %s", tag, lv, syn.req, unlocked and "AKTIF" or "")
		tLbl.ZIndex = 78
		tLbl.Parent = row

		local dLbl = Instance.new("TextLabel")
		dLbl.Size = UDim2.new(1, -48, 0, 32)
		dLbl.Position = UDim2.new(0, 44, 0, 22)
		dLbl.BackgroundTransparency = 1
		dLbl.Font = Enum.Font.SourceSansBold
		dLbl.TextSize = 12
		dLbl.TextWrapped = true
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.TextYAlignment = Enum.TextYAlignment.Top
		dLbl.TextColor3 = unlocked and Color3.fromRGB(245, 240, 230) or Color3.fromRGB(150, 140, 128)
		dLbl.Text = syn.desc
		dLbl.ZIndex = 78
		dLbl.Parent = row
		ly += 64
	end
	leftPageScroll.CanvasSize = UDim2.new(0, 0, 0, ly + 8)

	-- RIGHT PAGE: 12 Tactic Cards with real Pixel Icons
	local ry = 4
	for _, tac in ipairs(CombatTactics.CATALOG) do
		local lv = CombatTactics.Has(tac.id)
		local owned = lv > 0

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 50)
		row.Position = UDim2.new(0, 4, 0, ry)
		row.BackgroundColor3 = owned and Color3.fromRGB(28, 24, 42) or Color3.fromRGB(19, 16, 25)
		row.BorderSizePixel = 1
		row.BorderColor3 = owned and tac.color or Color3.fromRGB(62, 52, 44)
		row.ZIndex = 77
		row.Parent = rightPageScroll

		makeIcon(row, (CombatTactics.ICONS :: any)[tac.tag] or CombatTactics.ICONS.BLADE, 28, UDim2.new(0, 6, 0, 11), 78)

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -44, 0, 16)
		tLbl.Position = UDim2.new(0, 40, 0, 4)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Arcade
		tLbl.TextSize = 11
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.TextColor3 = owned and tac.color or Color3.fromRGB(175, 162, 145)
		tLbl.Text = string.format("%s %s", tac.name, owned and ("(LV " .. lv .. ")") or "")
		tLbl.ZIndex = 78
		tLbl.Parent = row

		local dLbl = Instance.new("TextLabel")
		dLbl.Size = UDim2.new(1, -44, 0, 26)
		dLbl.Position = UDim2.new(0, 40, 0, 21)
		dLbl.BackgroundTransparency = 1
		dLbl.Font = Enum.Font.SourceSansBold
		dLbl.TextSize = 12
		dLbl.TextWrapped = true
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.TextYAlignment = Enum.TextYAlignment.Top
		dLbl.TextColor3 = owned and Color3.fromRGB(240, 236, 225) or Color3.fromRGB(142, 132, 122)
		dLbl.Text = tac.desc
		dLbl.ZIndex = 78
		dLbl.Parent = row
		ry += 55
	end
	rightPageScroll.CanvasSize = UDim2.new(0, 0, 0, ry + 8)
end

function CombatTactics.TogglePowerMenu()
	if not bookOverlay then return end
	if bookOverlay.Visible then
		bookOverlay.Visible = false
	else
		refreshBookPages()
		bookOverlay.Visible = true
	end
end

function CombatTactics.BuildHUD(hud: Frame)
	-- Sleek MP Bar aligned cleanly below Stamina pips
	local mpBack = Instance.new("Frame")
	mpBack.Name = "MPBarBack"
	mpBack.Size = UDim2.new(0, 114, 0, 7)
	mpBack.Position = UDim2.new(0, 62, 0, 108)
	mpBack.BackgroundColor3 = Color3.fromRGB(14, 20, 36)
	mpBack.BorderSizePixel = 1
	mpBack.BorderColor3 = Color3.fromRGB(56, 189, 248)
	mpBack.ZIndex = 42
	mpBack.Parent = hud

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(mp / maxMp, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	fill.BorderSizePixel = 0
	fill.ZIndex = 43
	fill.Parent = mpBack
	mpFill = fill

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0, 80, 0, 12)
	lbl.Position = UDim2.new(1, 8, 0, -3)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Arcade
	lbl.TextSize = 10
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(125, 211, 252)
	lbl.TextStrokeTransparency = 0
	lbl.Text = "MP 40/100"
	lbl.ZIndex = 43
	lbl.Parent = mpBack
	mpLabel = lbl

	-- Grimoire / Archive Book Icon Button in the Icon Dock (40x40, 8px spacing)
	local bookBtn = Instance.new("TextButton")
	bookBtn.Name = "ArchiveBookBtn"
	bookBtn.Size = UDim2.new(0, 40, 0, 40)
	bookBtn.Position = UDim2.new(0, 110, 0, 154)
	bookBtn.BackgroundColor3 = Color3.fromRGB(14, 20, 36)
	bookBtn.BackgroundTransparency = 0.15
	bookBtn.BorderSizePixel = 2
	bookBtn.BorderColor3 = Color3.fromRGB(234, 179, 8)
	bookBtn.Text = ""
	bookBtn.AutoButtonColor = true
	bookBtn.ZIndex = 43
	bookBtn.Parent = hud

	makeIcon(bookBtn, CombatTactics.ICONS.BOOK, 32, UDim2.new(0, 4, 0, 4), 44)

	local pTag = Instance.new("TextLabel")
	pTag.Size = UDim2.new(0, 16, 0, 12)
	pTag.Position = UDim2.new(0, 1, 1, -13)
	pTag.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	pTag.BackgroundTransparency = 0.2
	pTag.BorderSizePixel = 0
	pTag.Font = Enum.Font.Arcade
	pTag.TextSize = 9
	pTag.TextColor3 = Color3.fromRGB(254, 243, 199)
	pTag.Text = "P"
	pTag.ZIndex = 45
	pTag.Parent = bookBtn

	local bCount = Instance.new("TextLabel")
	bCount.Size = UDim2.new(0, 18, 0, 14)
	bCount.Position = UDim2.new(1, -14, 0, -4)
	bCount.BackgroundColor3 = Color3.fromRGB(234, 179, 8)
	bCount.BorderSizePixel = 1
	bCount.BorderColor3 = Color3.fromRGB(15, 12, 8)
	bCount.Font = Enum.Font.Arcade
	bCount.TextSize = 10
	bCount.TextColor3 = Color3.fromRGB(18, 12, 5)
	bCount.Text = "0"
	bCount.ZIndex = 45
	bCount.Parent = bookBtn
	bookBadgeLbl = bCount

	bookBtn.MouseButton1Click:Connect(function()
		CombatTactics.TogglePowerMenu()
	end)

	-- Stylish BBEE Combo Rank Counter (Right side, clean transparent look)
	local cp = Instance.new("Frame")
	cp.Name = "BBEEComboPanel"
	cp.Size = UDim2.new(0, 150, 0, 64)
	cp.Position = UDim2.new(1, -172, 0, 126)
	cp.BackgroundTransparency = 1
	cp.Visible = false
	cp.ZIndex = 42
	cp.Parent = hud
	comboPanel = cp

	local rLbl = Instance.new("TextLabel")
	rLbl.Size = UDim2.new(0, 68, 0, 44)
	rLbl.Position = UDim2.new(1, -68, 0, 0)
	rLbl.BackgroundTransparency = 1
	rLbl.Font = Enum.Font.Arcade
	rLbl.TextSize = 36
	rLbl.TextXAlignment = Enum.TextXAlignment.Right
	rLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
	rLbl.TextStrokeColor3 = Color3.fromRGB(10, 14, 26)
	rLbl.TextStrokeTransparency = 0
	rLbl.Text = "S"
	rLbl.ZIndex = 43
	rLbl.Parent = cp
	comboRankLbl = rLbl

	local cLbl = Instance.new("TextLabel")
	cLbl.Size = UDim2.new(0, 144, 0, 18)
	cLbl.Position = UDim2.new(1, -144, 0, 44)
	cLbl.BackgroundTransparency = 1
	cLbl.Font = Enum.Font.Arcade
	cLbl.TextSize = 14
	cLbl.TextXAlignment = Enum.TextXAlignment.Right
	cLbl.TextColor3 = Color3.fromRGB(240, 248, 255)
	cLbl.TextStrokeColor3 = Color3.fromRGB(10, 14, 26)
	cLbl.TextStrokeTransparency = 0
	cLbl.Text = "0 HITS"
	cLbl.ZIndex = 43
	cLbl.Parent = cp
	comboCountLbl = cLbl

	-- 3-Card Tactic Draft Overlay (with real Element Pixel Icons!)
	local ov = Instance.new("Frame")
	ov.Name = "TacticDraftOverlay"
	ov.Size = UDim2.new(1, 0, 1, 0)
	ov.BackgroundColor3 = Color3.fromRGB(6, 10, 18)
	ov.BackgroundTransparency = 0.25
	ov.Visible = false
	ov.ZIndex = 70
	ov.Parent = hud
	tacticOverlay = ov

	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(0, 480, 0, 40)
	hdr.Position = UDim2.new(0.5, -240, 0.11, 0)
	hdr.BackgroundColor3 = Color3.fromRGB(20, 16, 26)
	hdr.BorderSizePixel = 2
	hdr.BorderColor3 = Color3.fromRGB(234, 179, 8)
	hdr.ZIndex = 71
	hdr.Parent = ov

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 1, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Arcade
	title.TextSize = 19
	title.TextColor3 = Color3.fromRGB(254, 243, 199)
	title.TextStrokeTransparency = 0
	title.Text = "CHOOSE TACTIC POWER  [1 / 2 / 3]"
	title.ZIndex = 72
	title.Parent = hdr

	-- OPEN GRIMOIRE / ARCHIVE BOOK OVERLAY ([P] / Book Icon)
	local book = Instance.new("Frame")
	book.Name = "PowerArchiveBook"
	book.Size = UDim2.new(0, 740, 0, 460)
	book.Position = UDim2.new(0.5, -370, 0.5, -215)
	book.BackgroundColor3 = Color3.fromRGB(48, 30, 20) -- Leather book cover
	book.BorderSizePixel = 3
	book.BorderColor3 = Color3.fromRGB(202, 138, 4) -- Gold trim
	book.Visible = false
	book.ZIndex = 75
	book.Parent = hud
	bookOverlay = book

	-- Center Book Spine
	local spine = Instance.new("Frame")
	spine.Size = UDim2.new(0, 12, 1, -16)
	spine.Position = UDim2.new(0.5, -6, 0, 8)
	spine.BackgroundColor3 = Color3.fromRGB(28, 16, 12)
	spine.BorderSizePixel = 1
	spine.BorderColor3 = Color3.fromRGB(161, 98, 7)
	spine.ZIndex = 77
	spine.Parent = book

	-- Left Page (Element Synergies)
	local lPage = Instance.new("Frame")
	lPage.Size = UDim2.new(0.5, -18, 1, -20)
	lPage.Position = UDim2.new(0, 10, 0, 10)
	lPage.BackgroundColor3 = Color3.fromRGB(24, 20, 30)
	lPage.BorderSizePixel = 2
	lPage.BorderColor3 = Color3.fromRGB(115, 86, 54)
	lPage.ZIndex = 76
	lPage.Parent = book

	makeIcon(lPage, CombatTactics.ICONS.BOOK, 22, UDim2.new(0, 10, 0, 7), 78)
	local lHead = Instance.new("TextLabel")
	lHead.Size = UDim2.new(1, -44, 0, 28)
	lHead.Position = UDim2.new(0, 38, 0, 4)
	lHead.BackgroundTransparency = 1
	lHead.Font = Enum.Font.Arcade
	lHead.TextSize = 14
	lHead.TextXAlignment = Enum.TextXAlignment.Left
	lHead.TextColor3 = Color3.fromRGB(253, 224, 71)
	lHead.Text = "ARSIP SINERGI ELEMEN"
	lHead.ZIndex = 77
	lHead.Parent = lPage

	local lSc = Instance.new("ScrollingFrame")
	lSc.Size = UDim2.new(1, -12, 1, -42)
	lSc.Position = UDim2.new(0, 6, 0, 36)
	lSc.BackgroundTransparency = 1
	lSc.ScrollBarThickness = 5
	lSc.ZIndex = 77
	lSc.Parent = lPage
	leftPageScroll = lSc

	-- Right Page (12 Tactic Powers)
	local rPage = Instance.new("Frame")
	rPage.Size = UDim2.new(0.5, -18, 1, -20)
	rPage.Position = UDim2.new(0.5, 8, 0, 10)
	rPage.BackgroundColor3 = Color3.fromRGB(24, 20, 30)
	rPage.BorderSizePixel = 2
	rPage.BorderColor3 = Color3.fromRGB(115, 86, 54)
	rPage.ZIndex = 76
	rPage.Parent = book

	local rHead = Instance.new("TextLabel")
	rHead.Size = UDim2.new(1, -48, 0, 28)
	rHead.Position = UDim2.new(0, 12, 0, 4)
	rHead.BackgroundTransparency = 1
	rHead.Font = Enum.Font.Arcade
	rHead.TextSize = 14
	rHead.TextXAlignment = Enum.TextXAlignment.Left
	rHead.TextColor3 = Color3.fromRGB(125, 211, 252)
	rHead.Text = "DAFTAR POWER (12)"
	rHead.ZIndex = 77
	rHead.Parent = rPage

	local pClose = Instance.new("TextButton")
	pClose.Size = UDim2.new(0, 26, 0, 24)
	pClose.Position = UDim2.new(1, -32, 0, 6)
	pClose.BackgroundColor3 = Color3.fromRGB(175, 42, 52)
	pClose.BorderSizePixel = 1
	pClose.BorderColor3 = Color3.fromRGB(255, 210, 210)
	pClose.Font = Enum.Font.Arcade
	pClose.TextSize = 13
	pClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	pClose.Text = "X"
	pClose.ZIndex = 78
	pClose.Parent = rPage
	pClose.MouseButton1Click:Connect(function()
		book.Visible = false
	end)

	local rSc = Instance.new("ScrollingFrame")
	rSc.Size = UDim2.new(1, -12, 1, -42)
	rSc.Position = UDim2.new(0, 6, 0, 36)
	rSc.BackgroundTransparency = 1
	rSc.ScrollBarThickness = 5
	rSc.ZIndex = 77
	rSc.Parent = rPage
	rightPageScroll = rSc

	CombatTactics.RefreshHUD()
end

function CombatTactics.RefreshHUD()
	if mpFill then
		mpFill.Size = UDim2.new(math.clamp(mp / maxMp, 0, 1), 0, 1, 0)
	end
	if mpLabel then
		mpLabel.Text = string.format("MP %d/%d", mp, maxMp)
	end
	if bookBadgeLbl then
		local cnt = 0
		for _, v in pairs(activeTactics) do cnt += v end
		bookBadgeLbl.Text = tostring(cnt)
	end
	if comboPanel and comboCountLbl and comboRankLbl then
		if comboHits <= 0 then
			comboPanel.Visible = false
		else
			local rank, col = CombatTactics.GetComboRank()
			comboPanel.Visible = true
			comboRankLbl.Text = rank
			comboRankLbl.TextColor3 = col
			comboCountLbl.Text = string.format("%d HITS", comboHits)
		end
	end
end

function CombatTactics.IsDraftOpen(): boolean
	return isDraftOpen
end

function CombatTactics.ShowDraft(onPicked: (TacticDef) -> ())
	if not tacticOverlay or isDraftOpen then return end
	isDraftOpen = true
	table.clear(draftPickCallbacks)
	for _, ch in ipairs(tacticOverlay:GetChildren()) do
		if ch.Name == "TacticCard" then ch:Destroy() end
	end

	local pool = table.clone(CombatTactics.CATALOG)
	local picks: { TacticDef } = {}
	for _ = 1, 3 do
		if #pool == 0 then break end
		local idx = math.random(1, #pool)
		table.insert(picks, pool[idx])
		table.remove(pool, idx)
	end

	local startX = -324
	for i, tac in ipairs(picks) do
		local card = Instance.new("TextButton")
		card.Name = "TacticCard"
		card.Size = UDim2.new(0, 204, 0, 300)
		card.Position = UDim2.new(0.5, startX + (i - 1) * 222, 0.22, 0)
		card.BackgroundColor3 = Color3.fromRGB(16, 18, 30)
		card.BorderSizePixel = 2
		card.BorderColor3 = tac.color
		card.Text = ""
		card.AutoButtonColor = true
		card.ZIndex = 72
		card.Parent = tacticOverlay

		local elemLv = CombatTactics.GetElementLevel(tac.tag)
		local tagLbl = Instance.new("TextLabel")
		tagLbl.Size = UDim2.new(1, -12, 0, 22)
		tagLbl.Position = UDim2.new(0, 6, 0, 6)
		tagLbl.BackgroundColor3 = tac.color
		tagLbl.Font = Enum.Font.Arcade
		tagLbl.TextSize = 11
		tagLbl.TextColor3 = Color3.fromRGB(10, 14, 24)
		tagLbl.Text = string.format("[%d] %s (LV %d)", i, tac.tag, elemLv)
		tagLbl.ZIndex = 73
		tagLbl.Parent = card

		makeIcon(card, (CombatTactics.ICONS :: any)[tac.tag] or CombatTactics.ICONS.BLADE, 38, UDim2.new(0.5, -19, 0, 34), 73)

		local nLbl = Instance.new("TextLabel")
		nLbl.Size = UDim2.new(1, -16, 0, 26)
		nLbl.Position = UDim2.new(0, 8, 0, 76)
		nLbl.BackgroundTransparency = 1
		nLbl.Font = Enum.Font.Arcade
		nLbl.TextSize = 14
		nLbl.TextWrapped = true
		nLbl.TextColor3 = Color3.fromRGB(245, 250, 255)
		nLbl.Text = tac.name
		nLbl.ZIndex = 73
		nLbl.Parent = card

		local dLbl = Instance.new("TextLabel")
		dLbl.Size = UDim2.new(1, -18, 0, 76)
		dLbl.Position = UDim2.new(0, 9, 0, 106)
		dLbl.BackgroundTransparency = 1
		dLbl.Font = Enum.Font.SourceSansBold
		dLbl.TextSize = 13
		dLbl.TextWrapped = true
		dLbl.TextYAlignment = Enum.TextYAlignment.Top
		dLbl.TextColor3 = Color3.fromRGB(215, 228, 248)
		dLbl.Text = tac.desc
		dLbl.ZIndex = 73
		dLbl.Parent = card

		local syn = (CombatTactics.SYNERGIES :: any)[tac.tag]
		local sLbl = Instance.new("TextLabel")
		sLbl.Size = UDim2.new(1, -16, 0, 68)
		sLbl.Position = UDim2.new(0, 8, 0, 188)
		sLbl.BackgroundColor3 = Color3.fromRGB(10, 13, 22)
		sLbl.BorderSizePixel = 1
		sLbl.BorderColor3 = (elemLv + 1 >= 2) and tac.color or Color3.fromRGB(45, 58, 84)
		sLbl.Font = Enum.Font.SourceSansBold
		sLbl.TextSize = 12
		sLbl.TextWrapped = true
		sLbl.TextColor3 = (elemLv + 1 >= 2) and tac.color or Color3.fromRGB(160, 175, 200)
		sLbl.Text = syn and syn.desc or ""
		sLbl.ZIndex = 73
		sLbl.Parent = card

		local lv = CombatTactics.Has(tac.id)
		local fLbl = Instance.new("TextLabel")
		fLbl.Size = UDim2.new(1, -16, 0, 20)
		fLbl.Position = UDim2.new(0, 8, 1, -24)
		fLbl.BackgroundTransparency = 1
		fLbl.Font = Enum.Font.Arcade
		fLbl.TextSize = 11
		fLbl.TextColor3 = tac.color
		fLbl.Text = (lv > 0) and string.format("LV %d -> LV %d", lv, lv + 1) or "NEW TACTIC"
		fLbl.ZIndex = 73
		fLbl.Parent = card

		local function pick()
			if not isDraftOpen then return end
			activeTactics[tac.id] = (activeTactics[tac.id] or 0) + 1
			isDraftOpen = false
			if tacticOverlay then tacticOverlay.Visible = false end
			CombatTactics.RefreshHUD()
			onPicked(tac)
		end
		draftPickCallbacks[i] = pick
		card.MouseButton1Click:Connect(pick)
	end
	tacticOverlay.Visible = true
end

function CombatTactics.SpawnBurstRing(world: Frame, cx: number, cy: number, col: Color3, maxSize: number)
	local ring = Instance.new("Frame")
	ring.Size = UDim2.new(0, 28, 0, 28)
	ring.Position = UDim2.new(0, cx - 14, 0, cy - 14)
	ring.BackgroundColor3 = col
	ring.BackgroundTransparency = 0.45
	ring.BorderSizePixel = 2
	ring.BorderColor3 = Color3.fromRGB(255, 255, 255)
	ring.ZIndex = 27
	ring.Parent = world
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = ring
	TweenService:Create(ring, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, maxSize, 0, maxSize),
		Position = UDim2.new(0, cx - maxSize * 0.5, 0, cy - maxSize * 0.5),
		BackgroundTransparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.25)
end

function CombatTactics.SpawnLightningBolt(world: Frame, x1: number, y1: number, x2: number, y2: number)
	local dx, dy = x2 - x1, y2 - y1
	local dist = math.max(8, math.sqrt(dx * dx + dy * dy))
	local ang = math.deg(math.atan2(dy, dx))
	local bolt = Instance.new("Frame")
	bolt.AnchorPoint = Vector2.new(0.5, 0.5)
	bolt.Size = UDim2.new(0, dist, 0, 4)
	bolt.Position = UDim2.new(0, (x1 + x2) * 0.5, 0, (y1 + y2) * 0.5)
	bolt.Rotation = ang
	bolt.BackgroundColor3 = Color3.fromRGB(125, 211, 252)
	bolt.BorderSizePixel = 1
	bolt.BorderColor3 = Color3.fromRGB(255, 255, 255)
	bolt.ZIndex = 29
	bolt.Parent = world
	TweenService:Create(bolt, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, dist, 0, 0),
		BackgroundTransparency = 1,
	}):Play()
	Debris:AddItem(bolt, 0.19)
end

function CombatTactics.SpawnFloatingText(world: Frame, x: number, y: number, text: string, col: Color3)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0, 180, 0, 26)
	lbl.Position = UDim2.new(0, x - 90, 0, y)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Arcade
	lbl.TextSize = 16
	lbl.TextColor3 = col
	lbl.TextStrokeColor3 = Color3.fromRGB(10, 14, 24)
	lbl.TextStrokeTransparency = 0
	lbl.Text = text
	lbl.ZIndex = 32
	lbl.Parent = world
	TweenService:Create(lbl, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, x - 90, 0, y - 38),
		TextTransparency = 1,
	}):Play()
	Debris:AddItem(lbl, 0.56)
end

return CombatTactics
