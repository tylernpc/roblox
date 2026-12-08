-- Config (ModuleScript) -> ReplicatedStorage
-- Shared tuning values. Both server and client read these.

local Config = {
	STRENGTH_PER_REP = 1,     -- Strength gained per rep
	REP_COOLDOWN = 0.35,      -- seconds between reps (anti auto-clicker)
	MAX_BENCH_DISTANCE = 12,  -- studs; server rejects reps if player isn't at the bench

	-- Lift-offs: reach the rival's target within the time limit to win Cash
	LIFTOFF_DURATION = 10,           -- seconds
	LIFTOFF_CLICK_COOLDOWN = 0.08,   -- max ~12 counted clicks/sec (anti auto-clicker)
	LIFTOFF_WIN_COOLDOWN = 30,       -- seconds before the same rival can be beaten again
	LIFTOFF_LOSE_COOLDOWN = 3,
	LIFTOFF_STRENGTH_PER_POWER = 25, -- each 25 Strength adds +1 Lift Power (smooth, every rep counts)
	LIFTOFF_EXPECTED_CLICKS = 60,    -- a typical player's clicks per match (~6/sec); sets "recommended" Strength

	-- Keyed by the pad's RivalName attribute.
	-- Big Rick beatable at 0 Strength, Mike at ~100 (~40s benching), Forklift at ~300 (~2 min).
	RIVALS = {
		["Big Rick"] = { target = 40, reward = 150 },
		["Mountain Mike"] = { target = 300, reward = 400 },
		["The Forklift"] = { target = 800, reward = 900 },
	},
	RIVAL_ORDER = { "Big Rick", "Mountain Mike", "The Forklift" }, -- easiest first
}

-- Lift Power: points one lift-off click is worth (fractional)
function Config.liftPower(strength)
	return 1 + strength / Config.LIFTOFF_STRENGTH_PER_POWER
end

-- Strength a typical clicker needs to beat a rival
function Config.recommendedStrength(rivalName)
	local powerNeeded = Config.RIVALS[rivalName].target / Config.LIFTOFF_EXPECTED_CLICKS
	return math.max(0, math.ceil((powerNeeded - 1) * Config.LIFTOFF_STRENGTH_PER_POWER))
end

return Config
