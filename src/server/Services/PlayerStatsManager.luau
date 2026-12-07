local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatsConfig = require(Shared.Config.StatsConfig)
local Remotes = require(Shared.Network.Remotes)

local PlayerStatsManager = {}
local playerData = {}

local statsUpdatedRemote: RemoteEvent
local distributeStatRemote: RemoteEvent

function PlayerStatsManager.Init()
	statsUpdatedRemote = Remotes.GetRemoteEvent("StatsUpdated")
	distributeStatRemote = Remotes.GetRemoteEvent("DistributeStat")

	Players.PlayerAdded:Connect(PlayerStatsManager.OnPlayerAdded)
	Players.PlayerRemoving:Connect(PlayerStatsManager.OnPlayerRemoving)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(PlayerStatsManager.OnPlayerAdded, player)
	end

	distributeStatRemote.OnServerEvent:Connect(function(player, statName: string)
		PlayerStatsManager.AllocateStat(player, statName)
	end)

	-- Natural regeneration (HP & MP)
	task.spawn(function()
		while true do
			task.wait(3)
			for player, data in pairs(playerData) do
				if player.Parent and data.CurrentHP > 0 then
					-- Regen 2% MaxHP and 10 MP every 3 seconds outside combat
					local hpRegen = math.floor(data.MaxHP * 0.02)
					local mpRegen = 15
					data.CurrentHP = math.clamp(data.CurrentHP + hpRegen, 0, data.MaxHP)
					data.CurrentMP = math.clamp(data.CurrentMP + mpRegen, 0, data.MaxMP)
					PlayerStatsManager.SyncStats(player)
				end
			end
		end
	end)
end

function PlayerStatsManager.OnPlayerAdded(player: Player)
	local data = {
		Level = 1,
		Exp = 0,
		ExpMax = StatsConfig.CalculateExpRequired(1),
		StatPoints = 5,
		STR = 5,
		DEX = 5,
		INT = 5,
		AGI = 5,
		VIT = 5,
		CurrentHP = 500,
		MaxHP = 500,
		CurrentMP = 1000,
		MaxMP = 1000,
	}

	data.MaxHP = StatsConfig.CalculateMaxHP(data.Level, data.VIT)
	data.MaxMP = StatsConfig.CalculateMaxMP(data.Level, data.INT)
	data.CurrentHP = data.MaxHP
	data.CurrentMP = data.MaxMP

	playerData[player] = data

	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid") :: Humanoid
		hum.MaxHealth = data.MaxHP
		hum.Health = data.CurrentHP
		PlayerStatsManager.SyncStats(player)
	end)

	PlayerStatsManager.SyncStats(player)
end

function PlayerStatsManager.OnPlayerRemoving(player: Player)
	playerData[player] = nil
end

function PlayerStatsManager.GetData(player: Player)
	return playerData[player]
end

function PlayerStatsManager.SyncStats(player: Player)
	local data = playerData[player]
	if not data then return end
	statsUpdatedRemote:FireClient(player, data)
end

function PlayerStatsManager.AddExp(player: Player, amount: number)
	local data = playerData[player]
	if not data then return end

	data.Exp += amount
	while data.Exp >= data.ExpMax do
		data.Exp -= data.ExpMax
		data.Level += 1
		data.StatPoints += 3
		data.ExpMax = StatsConfig.CalculateExpRequired(data.Level)

		-- Recalculate max vit/int
		data.MaxHP = StatsConfig.CalculateMaxHP(data.Level, data.VIT)
		data.MaxMP = StatsConfig.CalculateMaxMP(data.Level, data.INT)
		data.CurrentHP = data.MaxHP
		data.CurrentMP = data.MaxMP

		-- Visual Level Up effect
		local char = player.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			local hrp = char.HumanoidRootPart
			local highlight = Instance.new("Highlight")
			highlight.FillColor = Color3.fromRGB(255, 230, 100)
			highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
			highlight.Parent = char
			task.delay(1.2, function()
				highlight:Destroy()
			end)
		end
	end

	PlayerStatsManager.SyncStats(player)
end

function PlayerStatsManager.AllocateStat(player: Player, statName: string)
	local data = playerData[player]
	if not data or data.StatPoints <= 0 then return end

	if data[statName] ~= nil and statName ~= "Level" and statName ~= "Exp" then
		data[statName] += 1
		data.StatPoints -= 1

		data.MaxHP = StatsConfig.CalculateMaxHP(data.Level, data.VIT)
		data.MaxMP = StatsConfig.CalculateMaxMP(data.Level, data.INT)

		PlayerStatsManager.SyncStats(player)
	end
end

function PlayerStatsManager.AddMP(player: Player, amount: number)
	local data = playerData[player]
	if not data then return end

	data.CurrentMP = math.clamp(data.CurrentMP + amount, 0, data.MaxMP)
	PlayerStatsManager.SyncStats(player)
end

function PlayerStatsManager.ConsumeMP(player: Player, amount: number): boolean
	local data = playerData[player]
	if not data or data.CurrentMP < amount then return false end

	data.CurrentMP -= amount
	PlayerStatsManager.SyncStats(player)
	return true
end

return PlayerStatsManager
