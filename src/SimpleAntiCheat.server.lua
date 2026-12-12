-- SimpleAntiCheat (Script) - ServerScriptService/SimpleAntiCheat
-- A small, server-side starter anti-cheat for Roblox.
-- Checks: walk speed, flying, teleporting, and RemoteEvent spam.
-- Everything runs on the server, so exploiters can't simply delete it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(script:WaitForChild("Config"))

-- state[player] = { LastPos, LastSafePos, AirTime, Flags, LastCheck }
local state = {}

local function log(player, reason)
	if Config.Debug then
		print(("[SimpleAntiCheat] %s flagged: %s"):format(player.Name, reason))
	end
end

local function getParts(player)
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil
	end
	return character, humanoid, root
end

local function isOnGround(character, root)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = Workspace:Raycast(root.Position, Vector3.new(0, -Config.GroundCheckDistance, 0), params)
	return result ~= nil
end

local function punish(player, data, root)
	if Config.Punishment == "Kick" then
		player:Kick(Config.KickMessage)
		return
	end
	-- Rubberband: put them back where they last were legitimately
	if data.LastSafePos then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(data.LastSafePos)
		data.LastPos = data.LastSafePos
	end
	data.Flags = 0
end

local function addFlag(player, data, root, reason)
	data.Flags += 1
	log(player, reason)
	if data.Flags >= Config.FlagsToPunish then
		punish(player, data, root)
	end
end

local function resetState(player)
	local _, _, root = getParts(player)
	state[player] = {
		LastPos = root and root.Position,
		LastSafePos = root and root.Position,
		AirTime = 0,
		Flags = 0,
		LastCheck = os.clock(),
	}
end

local function checkPlayer(player)
	local data = state[player]
	local character, humanoid, root = getParts(player)
	if not data or not character then
		return
	end

	local now = os.clock()
	local dt = now - data.LastCheck
	data.LastCheck = now
	if dt <= 0 or not data.LastPos then
		data.LastPos = root.Position
		return
	end

	-- Seated players (cars, chairs) move however the seat moves them
	if humanoid.SeatPart then
		data.LastPos = root.Position
		data.LastSafePos = root.Position
		data.AirTime = 0
		return
	end

	local offset = root.Position - data.LastPos
	local horizontal = Vector3.new(offset.X, 0, offset.Z).Magnitude
	local flagged = false

	-- 1) Teleport: one huge jump between checks
	if offset.Magnitude > Config.MaxSingleMove then
		addFlag(player, data, root, ("teleport (%.0f studs)"):format(offset.Magnitude))
		flagged = true
	else
		-- 2) Speed: horizontal distance compared with what WalkSpeed allows
		local allowed = (humanoid.WalkSpeed * Config.SpeedTolerance + Config.SpeedBuffer) * dt
		if horizontal > allowed then
			addFlag(player, data, root, ("speed (%.1f > %.1f)"):format(horizontal, allowed))
			flagged = true
		end
	end

	-- 3) Fly: airborne for too long while not falling
	if isOnGround(character, root) then
		data.AirTime = 0
	else
		local falling = root.AssemblyLinearVelocity.Y < -5
		if not falling then
			data.AirTime += dt
			if data.AirTime > Config.MaxAirTime then
				addFlag(player, data, root, ("fly (%.1fs in air)"):format(data.AirTime))
				data.AirTime = 0
				flagged = true
			end
		end
	end

	if not flagged then
		data.Flags = math.max(0, data.Flags - Config.FlagDecayPerCheck)
		if data.AirTime == 0 then
			data.LastSafePos = root.Position
		end
	end
	data.LastPos = root.Position
end

-- Remote spam protection -------------------------------------------------------

local remoteCalls = {} -- remoteCalls[player][remote] = { Count, WindowStart }

local function allowRemote(player, remote)
	local now = os.clock()
	remoteCalls[player] = remoteCalls[player] or {}
	local entry = remoteCalls[player][remote]
	if not entry or now - entry.WindowStart >= 1 then
		remoteCalls[player][remote] = { Count = 1, WindowStart = now }
		return true
	end
	entry.Count += 1
	if entry.Count > Config.MaxRemoteCallsPerSecond then
		log(player, ("remote spam on %s (%d/s)"):format(remote.Name, entry.Count))
		return false
	end
	return true
end

-- Use this from your own server scripts before handling a remote:
--   local AllowRemote = game.ServerScriptService.SimpleAntiCheat.AllowRemote
--   remote.OnServerEvent:Connect(function(player, ...)
--       if not AllowRemote:Invoke(player, remote) then return end
--       -- handle the event normally
--   end)
local Guard = Instance.new("BindableFunction")
Guard.Name = "AllowRemote"
Guard.OnInvoke = allowRemote
Guard.Parent = script

-- Player lifecycle -------------------------------------------------------------

local function onCharacterAdded(player)
	-- Give the character a moment to load before tracking it
	task.wait(1)
	resetState(player)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		onCharacterAdded(player)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		task.spawn(onCharacterAdded, player)
	end
	player.CharacterAdded:Connect(function()
		onCharacterAdded(player)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	state[player] = nil
	remoteCalls[player] = nil
end)

-- Main loop ------------------------------------------------------------------

while true do
	task.wait(Config.CheckInterval)
	for _, player in ipairs(Players:GetPlayers()) do
		local ok, err = pcall(checkPlayer, player)
		if not ok then
			warn("[SimpleAntiCheat] check failed for " .. player.Name .. ": " .. tostring(err))
		end
	end
end
