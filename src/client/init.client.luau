local Players = game:GetService("Players")
local player = Players.LocalPlayer

print("[Client] Starting Dungeon Slasher Pure 2D Canvas Client for: " .. player.Name)

local Engine2D = require(script.Controllers.Engine2D)
pcall(Engine2D.Init)

print("[Client] Dungeon Slasher Pure 2D Canvas Ready!")
