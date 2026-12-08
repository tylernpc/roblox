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
	LIFTOFF_STRENGTH_PER_BONUS = 50, -- every 50 Strength adds +1 to each click

	-- Keyed by the pad's RivalName attribute
	RIVALS = {
		["Big Rick"] = { target = 40, reward = 150 },
		["Mountain Mike"] = { target = 150, reward = 400 },
		["The Forklift"] = { target = 400, reward = 900 },
	},
}

-- Points one lift-off click is worth
function Config.liftOffBurst(strength)
	return 1 + math.floor(strength / Config.LIFTOFF_STRENGTH_PER_BONUS)
end

return Config
