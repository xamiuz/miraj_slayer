local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatsConfig = require(Shared.Config.StatsConfig)
local Remotes = require(Shared.Network.Remotes)

local PlayerStatsManager = require(script.Parent.PlayerStatsManager)
local MobManager = require(script.Parent.MobManager)

local CombatServer = {}
local lastAttackTime = {}
local lastSkillTime = {}

local attackRemote: RemoteEvent
local skillRemote: RemoteEvent
local damageDealtRemote: RemoteEvent

function CombatServer.Init()
	attackRemote = Remotes.GetRemoteEvent("AttackRequest")
	skillRemote = Remotes.GetRemoteEvent("SkillRequest")
	damageDealtRemote = Remotes.GetRemoteEvent("DamageDealt")

	attackRemote.OnServerEvent:Connect(CombatServer.OnAttackRequest)
	skillRemote.OnServerEvent:Connect(CombatServer.OnSkillRequest)
end

function CombatServer.OnAttackRequest(player: Player, targetModel: Model)
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	local mobData = MobManager.GetMobData(targetModel)
	if not mobData or not mobData.IsAlive then return end

	-- Attack rate limit (Toram ASPD)
	local now = tick()
	local lastTime = lastAttackTime[player] or 0
	local cooldown = 1 / StatsConfig.BASE_ASPD
	if now - lastTime < cooldown then return end
	lastAttackTime[player] = now

	-- Range check
	local hrp = char.HumanoidRootPart
	local targetPart = targetModel.PrimaryPart
	if not targetPart then return end

	local distance = (hrp.Position - targetPart.Position).Magnitude
	if distance > StatsConfig.ATTACK_RANGE + 4 then return end

	-- Player stats calculation
	local pData = PlayerStatsManager.GetData(player)
	if not pData then return end

	local atk = StatsConfig.CalculateATK(pData.Level, pData.STR, pData.DEX)
	local def = mobData.Preset.DEF

	-- Random variance
	local variance = math.random(90, 110) / 100
	local rawDamage = math.max(1, (atk * variance) - def)

	-- Critical chance
	local critRate = 0.25 + (pData.DEX * 0.005)
	local isCrit = math.random() < critRate
	if isCrit then
		rawDamage = math.floor(rawDamage * 1.5)
	else
		rawDamage = math.floor(rawDamage)
	end

	-- AMPR (Attack MP Recovery - Core Toram feature!)
	PlayerStatsManager.AddMP(player, StatsConfig.BASE_AMPR)

	-- Apply damage to mob
	MobManager.DamageMob(targetModel, rawDamage, player)

	-- Notify clients for floating damage text
	damageDealtRemote:FireAllClients({
		TargetPart = targetPart,
		Damage = rawDamage,
		IsCrit = isCrit,
		Attacker = player,
		Type = "Normal"
	})
end

function CombatServer.OnSkillRequest(player: Player, skillId: string, targetModel: Model)
	local skillConfig = StatsConfig.Skills[skillId]
	if not skillConfig then return end

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	local mobData = MobManager.GetMobData(targetModel)
	if not mobData or not mobData.IsAlive then return end

	-- Skill cooldown check
	local key = player.UserId .. "_" .. skillId
	local now = tick()
	local lastTime = lastSkillTime[key] or 0
	if now - lastTime < skillConfig.Cooldown then return end

	-- Range check
	local hrp = char.HumanoidRootPart
	local targetPart = targetModel.PrimaryPart
	if not targetPart then return end

	local distance = (hrp.Position - targetPart.Position).Magnitude
	if distance > skillConfig.Range + 4 then return end

	-- Consume MP
	local success = PlayerStatsManager.ConsumeMP(player, skillConfig.MpCost)
	if not success then return end

	lastSkillTime[key] = now

	-- Calculate Skill Damage
	local pData = PlayerStatsManager.GetData(player)
	if not pData then return end

	local atk = StatsConfig.CalculateATK(pData.Level, pData.STR, pData.DEX)
	local def = mobData.Preset.DEF
	local baseDamage = math.max(1, atk - (def * 0.5))
	local skillDamage = math.floor(baseDamage * skillConfig.DamageMultiplier * (math.random(95, 105) / 100))

	local isCrit = math.random() < 0.35
	if isCrit then
		skillDamage = math.floor(skillDamage * 1.6)
	end

	-- Apply damage
	MobManager.DamageMob(targetModel, skillDamage, player)

	-- Fire visual effect and floating damage
	damageDealtRemote:FireAllClients({
		TargetPart = targetPart,
		Damage = skillDamage,
		IsCrit = isCrit,
		Attacker = player,
		Type = skillConfig.Name
	})
end

return CombatServer
