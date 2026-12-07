local Lighting = game:GetService("Lighting")

local EnvironmentManager = {}

function EnvironmentManager.Init()
	print("[EnvironmentManager] Activating Flat 2D Pixel Lighting (Unlit)...")

	-- Pure unlit retro flat shading: Eliminates all 3D specular shine and PBR reflections!
	Lighting.Technology = Enum.Technology.Compatibility
	Lighting.Ambient = Color3.fromRGB(220, 220, 225)
	Lighting.OutdoorAmbient = Color3.fromRGB(220, 220, 225)
	Lighting.Brightness = 1.0
	Lighting.ClockTime = 14
	Lighting.GlobalShadows = false
	Lighting.ShadowSoftness = 0

	-- Clear all 3D post effects
	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
			child:Destroy()
		end
	end

	print("[EnvironmentManager] 2D Flat Pixel Lighting Ready!")
end

return EnvironmentManager
