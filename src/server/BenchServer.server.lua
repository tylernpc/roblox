-- BenchServer (Script) -> ServerScriptService
-- The server is the source of truth: it decides whether a rep counts.
-- Every Model/Part tagged "Bench" (CollectionService) is a usable bench, one occupant each.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))

local BENCH_TAG = "Bench"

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
-- State (stats/saving live in PlayerData)
---------------------------------------------------------------------
local benches = {} -- [bench] = { part = BasePart, prompt = ProximityPrompt }
local benchOf = {} -- [player] = bench they're on
local lastRep = {} -- [player] = os.clock() of last accepted rep

local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function stopBenching(player)
	local bench = benchOf[player]
	if not bench then
		return
	end
	benchOf[player] = nil
	player:SetAttribute("Benching", false)

	local info = benches[bench]
	if info then
		bench:SetAttribute("Occupant", nil)
		info.prompt.Enabled = true
	end

	local root = getRoot(player)
	if root then
		root.Anchored = false
	end
end

local function startBenching(player, bench)
	if benchOf[player] or bench:GetAttribute("Occupant") then
		return
	end
	local info = benches[bench]
	local root = getRoot(player)
	if not info or not root then
		return
	end

	benchOf[player] = bench
	bench:SetAttribute("Occupant", player.UserId)
	info.prompt.Enabled = false

	-- Lock the player onto the bench
	root.Anchored = true
	root.CFrame = info.part.CFrame * CFrame.new(0, info.part.Size.Y / 2 + 3, 0)

	player:SetAttribute("Benching", true)
end

---------------------------------------------------------------------
-- Bench registration
---------------------------------------------------------------------
local function addBench(bench)
	local part = bench:IsA("BasePart") and bench
		or bench.PrimaryPart
		or bench:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		warn(`[BenchServer] {bench:GetFullName()} is tagged Bench but has no Part`)
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Bench"
	prompt.ObjectText = "Bench Press"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part

	bench:SetAttribute("Occupant", nil)
	benches[bench] = { part = part, prompt = prompt }

	prompt.Triggered:Connect(function(player)
		startBenching(player, bench)
	end)
end

local function removeBench(bench)
	local info = benches[bench]
	if not info then
		return
	end
	for player, b in benchOf do
		if b == bench then
			stopBenching(player)
		end
	end
	info.prompt:Destroy()
	benches[bench] = nil
end

CollectionService:GetInstanceAddedSignal(BENCH_TAG):Connect(addBench)
CollectionService:GetInstanceRemovedSignal(BENCH_TAG):Connect(removeBench)
for _, bench in CollectionService:GetTagged(BENCH_TAG) do
	addBench(bench)
end
print(`[BenchServer] {#CollectionService:GetTagged(BENCH_TAG)} bench(es) ready`)

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------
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
stopEvent.OnServerEvent:Connect(stopBenching)

liftEvent.OnServerEvent:Connect(function(player)
	-- 1. Must be on a bench
	local bench = benchOf[player]
	local info = bench and benches[bench]
	if not info then
		return
	end

	-- 2. Rate limit (stops auto-clickers / exploit spam)
	local now = os.clock()
	if lastRep[player] and now - lastRep[player] < Config.REP_COOLDOWN then
		return
	end

	-- 3. Must actually be near their bench
	local root = getRoot(player)
	if not root or (root.Position - info.part.Position).Magnitude > Config.MAX_BENCH_DISTANCE then
		return
	end

	lastRep[player] = now

	-- Saves automatically via PlayerData (ignored if their data hasn't loaded yet)
	PlayerData.Increment(player, "Strength", Config.STRENGTH_PER_REP)
	PlayerData.Increment(player, "Reps", 1)
end)
