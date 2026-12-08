-- Config (ModuleScript) -> ReplicatedStorage
-- Shared tuning values. Both server and client read these.

local Config = {
	STRENGTH_PER_REP = 1,     -- Strength gained per rep
	REP_COOLDOWN = 0.35,      -- seconds between reps (anti auto-clicker)
	MAX_BENCH_DISTANCE = 12,  -- studs; server rejects reps if player isn't at the bench
}

return Config
