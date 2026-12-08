-- LiftOffServer (Script) -> ServerScriptService
-- Lift-offs: press E on a rival pad (tag "Rival", attribute RivalName), then reach the
-- rival's target before time runs out. Each click is worth Config.liftPower(Strength).
-- The server keeps the score; the client only reports clicks.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local clickEvent = remotes:WaitForChild("LiftOffClick")
local stateEvent = remotes:WaitForChild("LiftOffState") -- server -> client: started / ended / cooldown

local RIVAL_TAG = "Rival"

local sessions = {} -- [player] = { rivalName, target, reward, score, lastClick }
local readyAt = {} -- [player] = { [rivalName] = os.clock() when they can challenge again }

local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function finish(player, won)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil

	if won then
		PlayerData.Increment(player, "Cash", session.reward)
	end
	readyAt[player] = readyAt[player] or {}
	readyAt[player][session.rivalName] = os.clock()
		+ (won and Config.LIFTOFF_WIN_COOLDOWN or Config.LIFTOFF_LOSE_COOLDOWN)

	player:SetAttribute("InLiftOff", false)
	local root = getRoot(player)
	if root then
		root.Anchored = false
	end

	stateEvent:FireClient(player, {
		status = "ended",
		won = won,
		reward = won and session.reward or 0,
		rival = session.rivalName,
	})
end

local function start(player, pad)
	if sessions[player] or player:GetAttribute("Benching") or not PlayerData.Get(player) then
		return
	end
	local rivalName = pad:GetAttribute("RivalName")
	local rival = Config.RIVALS[rivalName]
	local root = getRoot(player)
	if not rival or not root then
		return
	end

	local now = os.clock()
	local ready = readyAt[player] and readyAt[player][rivalName]
	if ready and now < ready then
		stateEvent:FireClient(player, { status = "cooldown", rival = rivalName, seconds = math.ceil(ready - now) })
		return
	end

	local session = { rivalName = rivalName, target = rival.target, reward = rival.reward, score = 0, lastClick = 0 }
	sessions[player] = session
	player:SetAttribute("InLiftOff", true)
	player:SetAttribute("LiftOffScore", 0)

	-- Stand the player in front of the rival's pad, facing it
	local facing = pad.Position + Vector3.new(0, 3, 0)
	root.Anchored = true
	root.CFrame = CFrame.lookAt(facing - Vector3.new(7, 0, 0), facing)

	stateEvent:FireClient(player, {
		status = "started",
		rival = rivalName,
		target = rival.target,
		reward = rival.reward,
		endsAt = workspace:GetServerTimeNow() + Config.LIFTOFF_DURATION,
	})

	task.delay(Config.LIFTOFF_DURATION, function()
		if sessions[player] == session then
			finish(player, false)
		end
	end)
end

clickEvent.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session then
		return
	end
	local now = os.clock()
	if now - session.lastClick < Config.LIFTOFF_CLICK_COOLDOWN then
		return
	end
	session.lastClick = now

	local data = PlayerData.Get(player)
	session.score += Config.liftPower(data and data.Strength or 0)
	player:SetAttribute("LiftOffScore", session.score)

	if session.score >= session.target then
		finish(player, true)
	end
end)

---------------------------------------------------------------------
-- Rival pads
---------------------------------------------------------------------
local function addPad(pad)
	local rivalName = pad:GetAttribute("RivalName")
	local rival = Config.RIVALS[rivalName]
	if not pad:IsA("BasePart") or not rival then
		warn(`[LiftOffServer] {pad:GetFullName()} needs to be a Part with a RivalName from Config.RIVALS`)
		return
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Challenge"
	local needed = Config.recommendedStrength(rivalName)
	prompt.ObjectText = if needed > 0
		then `{rivalName} · ${rival.reward} · needs 💪{needed}`
		else `{rivalName} · ${rival.reward}`
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad
	prompt.Triggered:Connect(function(player)
		start(player, pad)
	end)
end

CollectionService:GetInstanceAddedSignal(RIVAL_TAG):Connect(addPad)
for _, pad in CollectionService:GetTagged(RIVAL_TAG) do
	addPad(pad)
end
print(`[LiftOffServer] {#CollectionService:GetTagged(RIVAL_TAG)} rival(s) ready`)

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------
local function setupPlayer(player)
	player:SetAttribute("InLiftOff", false)
	player.CharacterRemoving:Connect(function()
		finish(player, false)
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in Players:GetPlayers() do
	setupPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
	readyAt[player] = nil
end)
