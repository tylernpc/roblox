-- LiftServer (Script) -> ServerScriptService
-- The server is the source of truth: it decides whether a rep counts.
-- Every Model tagged "Lift" is usable equipment, one occupant each. Its "Equipment" attribute
-- picks the type in Config.EQUIPMENT (Strength per rep + Strength needed to use it).
-- The player is placed on a child part named "Stand" if there is one, else on top of the PrimaryPart.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))
local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))

local LIFT_TAG = "Lift"

-- Remotes are declared in default.project.json
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local liftEvent = remotes:WaitForChild("Lift")
local stopEvent = remotes:WaitForChild("StopLifting")
local notifyEvent = remotes:WaitForChild("Notify")

---------------------------------------------------------------------
-- State (stats/saving live in PlayerData)
---------------------------------------------------------------------
local stations = {} -- [model] = { part, stand, prompt, equipment }
local stationOf = {} -- [player] = model they're using
local lastRep = {} -- [player] = os.clock() of last accepted rep

local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function stopLifting(player)
	local model = stationOf[player]
	if not model then
		return
	end
	stationOf[player] = nil
	player:SetAttribute("Lifting", nil)

	local station = stations[model]
	if station then
		model:SetAttribute("Occupant", nil)
		station.prompt.Enabled = true
	end

	local root = getRoot(player)
	if root then
		root.Anchored = false
	end
end

local function startLifting(player, model)
	local station = stations[model]
	local root = getRoot(player)
	local data = PlayerData.Get(player)
	if not station or not root or not data then
		return
	end
	if stationOf[player] or model:GetAttribute("Occupant") or player:GetAttribute("InLiftOff") then
		return
	end
	if data.Strength < station.equipment.requires then
		notifyEvent:FireClient(player, `{station.equipment.name} needs 💪{Format.commas(station.equipment.requires)} Strength`)
		return
	end

	stationOf[player] = model
	model:SetAttribute("Occupant", player.UserId)
	station.prompt.Enabled = false

	-- Lock the player onto the equipment
	root.Anchored = true
	if station.stand then
		root.CFrame = station.stand.CFrame * CFrame.new(0, 3, 0)
	else
		root.CFrame = station.part.CFrame * CFrame.new(0, station.part.Size.Y / 2 + 3, 0)
	end

	player:SetAttribute("Lifting", model:GetAttribute("Equipment"))
end

---------------------------------------------------------------------
-- Station registration
---------------------------------------------------------------------
local function addStation(model)
	local equipment = Config.EQUIPMENT[model:GetAttribute("Equipment")]
	local part = model:IsA("BasePart") and model
		or model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart", true)
	if not equipment or not part then
		warn(`[LiftServer] {model:GetFullName()} needs a Part and an Equipment attribute from Config.EQUIPMENT`)
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Lift"
	prompt.ObjectText = if equipment.requires > 0
		then `{equipment.name} · +{equipment.strengthPerRep}/rep · needs 💪{equipment.requires}`
		else `{equipment.name} · +{equipment.strengthPerRep}/rep`
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part

	model:SetAttribute("Occupant", nil)
	stations[model] = {
		part = part,
		stand = model:FindFirstChild("Stand", true),
		prompt = prompt,
		equipment = equipment,
	}

	prompt.Triggered:Connect(function(player)
		startLifting(player, model)
	end)
end

local function removeStation(model)
	local station = stations[model]
	if not station then
		return
	end
	for player, m in stationOf do
		if m == model then
			stopLifting(player)
		end
	end
	station.prompt:Destroy()
	stations[model] = nil
end

CollectionService:GetInstanceAddedSignal(LIFT_TAG):Connect(addStation)
CollectionService:GetInstanceRemovedSignal(LIFT_TAG):Connect(removeStation)
for _, model in CollectionService:GetTagged(LIFT_TAG) do
	addStation(model)
end
print(`[LiftServer] {#CollectionService:GetTagged(LIFT_TAG)} lift station(s) ready`)

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------
local function setupPlayer(player)
	-- Free the station if they die or respawn
	player.CharacterAdded:Connect(function(char)
		local humanoid = char:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			stopLifting(player)
		end)
	end)
	player.CharacterRemoving:Connect(function()
		stopLifting(player)
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in Players:GetPlayers() do
	setupPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	stopLifting(player)
	lastRep[player] = nil
end)

---------------------------------------------------------------------
-- Events
---------------------------------------------------------------------
stopEvent.OnServerEvent:Connect(stopLifting)

liftEvent.OnServerEvent:Connect(function(player)
	-- 1. Must be on equipment
	local model = stationOf[player]
	local station = model and stations[model]
	if not station then
		return
	end

	-- 2. Rate limit (stops auto-clickers / exploit spam)
	local now = os.clock()
	if lastRep[player] and now - lastRep[player] < Config.REP_COOLDOWN then
		return
	end

	-- 3. Must actually be at their equipment
	local root = getRoot(player)
	if not root or (root.Position - station.part.Position).Magnitude > Config.MAX_LIFT_DISTANCE then
		return
	end

	lastRep[player] = now

	-- Saves automatically via PlayerData (ignored if their data hasn't loaded yet)
	PlayerData.Increment(player, "Strength", station.equipment.strengthPerRep)
	PlayerData.Increment(player, "Reps", 1)
end)
