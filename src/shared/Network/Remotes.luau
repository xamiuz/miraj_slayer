local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}
local remotesFolder: Folder

local function getFolder(): Folder
	if remotesFolder then return remotesFolder end

	remotesFolder = ReplicatedStorage:FindFirstChild("CombatRemotes") :: Folder
	if not remotesFolder then
		if RunService:IsServer() then
			remotesFolder = Instance.new("Folder")
			remotesFolder.Name = "CombatRemotes"
			remotesFolder.Parent = ReplicatedStorage
		else
			remotesFolder = ReplicatedStorage:WaitForChild("CombatRemotes", 5) :: Folder
		end
	end
	return remotesFolder
end

function Remotes.GetRemoteEvent(name: string): RemoteEvent
	local folder = getFolder()
	if not folder then
		-- Fallback if folder missing
		local existing = ReplicatedStorage:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then return existing end
		local re = Instance.new("RemoteEvent")
		re.Name = name
		re.Parent = ReplicatedStorage
		return re
	end

	local remote = folder:FindFirstChild(name) :: RemoteEvent
	if not remote then
		if RunService:IsServer() then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		else
			remote = folder:WaitForChild(name, 5) :: RemoteEvent
			if not remote then
				-- Fallback creation
				remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
	return remote
end

function Remotes.GetRemoteFunction(name: string): RemoteFunction
	local folder = getFolder()
	if not folder then
		local rf = Instance.new("RemoteFunction")
		rf.Name = name
		rf.Parent = ReplicatedStorage
		return rf
	end

	local rf = folder:FindFirstChild(name) :: RemoteFunction
	if not rf then
		if RunService:IsServer() then
			rf = Instance.new("RemoteFunction")
			rf.Name = name
			rf.Parent = folder
		else
			rf = folder:WaitForChild(name, 5) :: RemoteFunction
		end
	end
	return rf
end

return Remotes
