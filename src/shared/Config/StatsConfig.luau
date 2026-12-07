local StatsConfig = {}

-- Base Toram Stats
StatsConfig.BASE_HP = 500
StatsConfig.BASE_MP = 1000
StatsConfig.BASE_AMPR = 15 -- Attack MP Recovery on normal attack
StatsConfig.BASE_ASPD = 1.2 -- Attacks per second (interval = 1 / ASPD)
StatsConfig.ATTACK_RANGE = 9 -- Studs range for melee attack

-- Formulas
function StatsConfig.CalculateMaxHP(level: number, vit: number): number
	return StatsConfig.BASE_HP + (level * 25) + (vit * 30)
end

function StatsConfig.CalculateMaxMP(level: number, int: number): number
	return StatsConfig.BASE_MP + math.floor(int * 2)
end

function StatsConfig.CalculateATK(level: number, str: number, dex: number): number
	return (level * 2) + (str * 3) + math.floor(dex * 1.5)
end

function StatsConfig.CalculateDEF(level: number, vit: number): number
	return math.floor(level * 1.2) + math.floor(vit * 1.5)
end

function StatsConfig.CalculateExpRequired(level: number): number
	return math.floor(50 * (level ^ 1.8))
end

-- Skills definition (Toram Style)
StatsConfig.Skills = {
	["HardHit"] = {
		Name = "Hard Hit",
		WeaponType = "Sword",
		MpCost = 100,
		Cooldown = 3,
		DamageMultiplier = 2.4,
		Range = 9,
		CastTime = 0.2,
		Description = "A powerful slash that can stagger enemies.",
	},
	["Astute"] = {
		Name = "Astute",
		WeaponType = "Sword",
		MpCost = 100,
		Cooldown = 4,
		DamageMultiplier = 2.8,
		Range = 10,
		CastTime = 0.3,
		Description = "A precision strike that increases Critical Rate.",
	},
	["SonicWave"] = {
		Name = "Sonic Wave",
		WeaponType = "Sword",
		MpCost = 200,
		Cooldown = 6,
		DamageMultiplier = 3.5,
		Range = 25,
		CastTime = 0.4,
		Description = "A ranged wind-wave slash that triggers tumble.",
	}
}

return StatsConfig
