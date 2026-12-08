-- PlayerData (ModuleScript) -> ServerScriptService
-- Loads and saves every player's data with ProfileStore.
-- All other server scripts read/change player data through this module.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService:WaitForChild("ProfileStore"))

-- Changing this name starts everyone fresh (handy for wiping test data)
local STORE_NAME = "PlayerData_v1"

-- Every new player starts with this.
-- Add new fields here later: Reconcile() fills them into existing saves automatically.
local TEMPLATE = {
	Strength = 0,
	Reps = 0,
	Cash = 0,
	Rebirths = 0,
	UnlockedGyms = { PublicPark = true },
	CurrentGym = "PublicPark",
	DailyStreak = 0,
	LastDailyClaim = 0, -- os.time() of last daily reward
}

-- Which fields show in the player list (display only; profile.Data is the source of truth)
local LEADERSTATS = { "Strength", "Cash" }

local PlayerStore = ProfileStore.New(STORE_NAME, TEMPLATE)
local Profiles = {} -- [player] = profile

local PlayerData = {}

---------------------------------------------------------------------
-- Internal
---------------------------------------------------------------------
local function createLeaderstats(player, data)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, key in LEADERSTATS do
		local value = Instance.new("NumberValue")
		value.Name = key
		value.Value = data[key]
		value.Parent = folder
	end
	folder.Parent = player
end

local function syncLeaderstat(player, key)
	local profile = Profiles[player]
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild(key)
	if profile and value then
		value.Value = profile.Data[key]
	end
end

local function onPlayerAdded(player)
	print(`[PlayerData] Loading data for {player.Name}...`)
	local startTime = os.clock()

	local profile = PlayerStore:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players -- stop trying if they leave mid-load
		end,
	})

	if profile == nil then
		warn(`[PlayerData] FAILED to load data for {player.Name}`)
		player:Kick("Couldn't load your data. Please rejoin!")
		return
	end

	profile:AddUserId(player.UserId) -- GDPR compliance
	profile:Reconcile() -- add any new TEMPLATE fields to old saves

	profile.OnSessionEnd:Connect(function()
		Profiles[player] = nil
		player:Kick("Your data was loaded on another server. Please rejoin.")
	end)

	if player.Parent ~= Players then
		profile:EndSession() -- they left before loading finished
		return
	end

	Profiles[player] = profile
	createLeaderstats(player, profile.Data)
	player:SetAttribute("DataLoaded", true)

	print(string.format(
		"[PlayerData] Loaded %s in %.1fs: Strength=%d Reps=%d Cash=%d",
		player.Name, os.clock() - startTime,
		profile.Data.Strength, profile.Data.Reps, profile.Data.Cash
	))
end

---------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------

-- Returns the player's data table, or nil if it hasn't loaded yet
function PlayerData.Get(player)
	local profile = Profiles[player]
	return profile and profile.Data
end

-- Adds `amount` to a number field. Returns false if data isn't loaded.
function PlayerData.Increment(player, key, amount)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	data[key] += amount
	syncLeaderstat(player, key)
	return true
end

-- Sets a field to a value. Returns false if data isn't loaded.
function PlayerData.Set(player, key, value)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	data[key] = value
	syncLeaderstat(player, key)
	return true
end

---------------------------------------------------------------------
-- Hook up players
---------------------------------------------------------------------
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local profile = Profiles[player]
	if profile then
		print(`[PlayerData] Saving {player.Name}: Strength={profile.Data.Strength}`)
		profile:EndSession() -- saves and releases the session
	end
end)

-- ProfileStore also auto-saves every few minutes and saves on server shutdown.

return PlayerData
