-- BenchServer (Script) -> ServerScriptService
-- The server is the source of truth: it decides whether a rep counts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))

---------------------------------------------------------------------
-- Remotes (client -> server requests)
---------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"

local liftEvent = Instance.new("RemoteEvent")
liftEvent.Name = "Lift"
liftEvent.Parent = remotes

local stopEvent = Instance.new("RemoteEvent")
stopEvent.Name = "StopBench"
stopEvent.Parent = remotes

remotes.Parent = ReplicatedStorage

---------------------------------------------------------------------
-- Bench setup (Workspace must contain a Part or Model named "Bench")
---------------------------------------------------------------------
local bench = workspace:WaitForChild("Bench")
local benchPart = bench:IsA("BasePart") and bench
	or bench.PrimaryPart
	or bench:FindFirstChildWhichIsA("BasePart", true)
assert(benchPart, "Bench needs at least one Part")

local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Bench"
prompt.ObjectText = "Bench Press"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false
prompt.Parent = benchPart

---------------------------------------------------------------------
-- Bench state (stats/saving live in PlayerData)
---------------------------------------------------------------------
local lastRep = {} -- [player] = os.clock() of last accepted rep

local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function stopBenching(player)
	if not player:GetAttribute("Benching") then
		return
	end
	player:SetAttribute("Benching", false)

	if bench:GetAttribute("Occupant") == player.UserId then
		bench:SetAttribute("Occupant", nil)
		prompt.Enabled = true
	end

	local root = getRoot(player)
	if root then
		root.Anchored = false
	end
end

local function startBenching(player)
	if player:GetAttribute("Benching") then
		return
	end
	if bench:GetAttribute("Occupant") then
		return -- someone is already on this bench
	end

	local root = getRoot(player)
	if not root then
		return
	end

	bench:SetAttribute("Occupant", player.UserId)
	prompt.Enabled = false

	-- Lock the player onto the bench
	root.Anchored = true
	root.CFrame = benchPart.CFrame * CFrame.new(0, benchPart.Size.Y / 2 + 3, 0)

	player:SetAttribute("Benching", true)
end

local function setupPlayer(player)
	player:SetAttribute("Benching", false)

	-- Free the bench if they die or respawn
	player.CharacterAdded:Connect(function(char)
		local humanoid = char:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			stopBenching(player)
		end)
	end)
	player.CharacterRemoving:Connect(function()
		stopBenching(player)
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in Players:GetPlayers() do
	setupPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	stopBenching(player)
	lastRep[player] = nil
end)

---------------------------------------------------------------------
-- Events
---------------------------------------------------------------------
prompt.Triggered:Connect(startBenching)
stopEvent.OnServerEvent:Connect(stopBenching)

liftEvent.OnServerEvent:Connect(function(player)
	-- 1. Must be on the bench
	if not player:GetAttribute("Benching") then
		return
	end

	-- 2. Rate limit (stops auto-clickers / exploit spam)
	local now = os.clock()
	if lastRep[player] and now - lastRep[player] < Config.REP_COOLDOWN then
		return
	end

	-- 3. Must actually be near the bench
	local root = getRoot(player)
	if not root or (root.Position - benchPart.Position).Magnitude > Config.MAX_BENCH_DISTANCE then
		return
	end

	lastRep[player] = now

	-- Saves automatically via PlayerData (ignored if their data hasn't loaded yet)
	PlayerData.Increment(player, "Strength", Config.STRENGTH_PER_REP)
	PlayerData.Increment(player, "Reps", 1)
end)
