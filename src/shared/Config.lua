-- Config (ModuleScript) -> ReplicatedStorage
-- Shared tuning values. Server, client and MapBuilder all read these.

local Config = {
	REP_COOLDOWN = 0.35,      -- seconds between reps (anti auto-clicker)
	MAX_LIFT_DISTANCE = 12,   -- studs; server rejects reps if player isn't at their equipment

	-- Equipment types (attribute "Equipment" on models tagged "Lift"). Better gear = more
	-- Strength per rep, unlocked by reaching a Strength threshold.
	EQUIPMENT = {
		Dumbbells = { name = "Dumbbells", strengthPerRep = 1, requires = 0 },
		Bench = { name = "Bench Press", strengthPerRep = 2, requires = 25 },
		TireFlip = { name = "Tire Flip", strengthPerRep = 4, requires = 150 },
	},
	EQUIPMENT_ORDER = { "Dumbbells", "Bench", "TireFlip" }, -- weakest first

	-- Lift-offs: reach the rival's target within the time limit to win Cash
	LIFTOFF_DURATION = 10,           -- seconds
	LIFTOFF_CLICK_COOLDOWN = 0.08,   -- max ~12 counted clicks/sec (anti auto-clicker)
	LIFTOFF_WIN_COOLDOWN = 30,       -- seconds before the same rival can be beaten again
	LIFTOFF_LOSE_COOLDOWN = 3,
	LIFTOFF_STRENGTH_PER_POWER = 25, -- each 25 Strength adds +1 Lift Power (smooth, every rep counts)
	LIFTOFF_EXPECTED_CLICKS = 60,    -- a typical player's clicks per match (~6/sec); sets "recommended" Strength

	-- Public Park rivals, easiest first. Rewards sum to $2,000 = the Strip Mall gate, so beating
	-- each once opens the next gym. Target = 60 clicks at the Strength in the comment.
	RIVALS = {
		{ name = "Big Rick", target = 40, reward = 25 },         -- 💪0
		{ name = "Pigeon Pete", target = 84, reward = 50 },      -- 💪10
		{ name = "Jogging Janet", target = 120, reward = 75 },   -- 💪25
		{ name = "Protein Paul", target = 180, reward = 100 },   -- 💪50
		{ name = "Mountain Mike", target = 276, reward = 150 },  -- 💪90
		{ name = "Gym Bro Greg", target = 420, reward = 200 },   -- 💪150
		{ name = "Lightning Legs", target = 588, reward = 300 }, -- 💪220
		{ name = "Iron Ivan", target = 828, reward = 400 },      -- 💪320
		{ name = "The Forklift", target = 1140, reward = 700 },  -- 💪450
	},
}

-- Rival entry by name (the pad's RivalName attribute), or nil
function Config.getRival(name)
	for _, rival in Config.RIVALS do
		if rival.name == name then
			return rival
		end
	end
	return nil
end

-- Lift Power: points one lift-off click is worth (fractional)
function Config.liftPower(strength)
	return 1 + strength / Config.LIFTOFF_STRENGTH_PER_POWER
end

-- Strength a typical clicker needs to beat a rival
function Config.recommendedStrength(rival)
	local powerNeeded = rival.target / Config.LIFTOFF_EXPECTED_CLICKS
	return math.max(0, math.ceil((powerNeeded - 1) * Config.LIFTOFF_STRENGTH_PER_POWER))
end

return Config
