-- Config (ModuleScript) -> ReplicatedStorage
-- Shared tuning values. Server, client and MapBuilder all read these.

-- NPC looks (greybox R15 rigs; swapped for real characters in the art pass).
-- height/width are body scales (1 = normal); shirt/pants color the torso and legs.
local rgb = Color3.fromRGB
local SKIN = { rgb(255, 224, 189), rgb(234, 184, 146), rgb(198, 134, 66), rgb(141, 85, 36), rgb(90, 56, 37) }
local function look(height, width, skin, shirt, pants)
	return { height = height, width = width, skin = SKIN[skin], shirt = shirt, pants = pants }
end

local Config = {
	REP_COOLDOWN = 0.35,      -- seconds between reps (anti auto-clicker)
	MAX_LIFT_DISTANCE = 12,   -- studs; server rejects reps if player isn't at their equipment

	-- Equipment types (attribute "Equipment" on models tagged "Lift"). Better gear = more
	-- Strength per rep, unlocked by reaching a Strength threshold. Each has a coach NPC.
	EQUIPMENT = {
		Dumbbells = {
			name = "Dumbbells", strengthPerRep = 1, requires = 0,
			coach = { name = "Coach Carl", tip = "Start here! Every rep makes you stronger.", look = look(1, 1.1, 2, rgb(40, 110, 220), rgb(30, 30, 40)) },
		},
		Bench = {
			name = "Bench Press", strengthPerRep = 2, requires = 25,
			coach = { name = "Coach Bree", tip = "Double the gains. Hit 25 Strength to use these.", look = look(1.05, 1, 4, rgb(230, 60, 140), rgb(40, 40, 50)) },
		},
		TireFlip = {
			name = "Tire Flip", strengthPerRep = 4, requires = 150,
			coach = { name = "Coach Tank", tip = "Big tires, big gains. Come back at 150 Strength.", look = look(1.2, 1.5, 3, rgb(60, 120, 50), rgb(80, 70, 50)) },
		},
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
		{ name = "Big Rick", target = 40, reward = 25, look = look(0.9, 1.35, 1, rgb(200, 40, 40), rgb(60, 60, 140)) },              -- 💪0
		{ name = "Pigeon Pete", target = 84, reward = 50, look = look(0.85, 0.75, 2, rgb(150, 150, 160), rgb(90, 90, 100)) },        -- 💪10
		{ name = "Jogging Janet", target = 120, reward = 75, look = look(1.05, 0.85, 3, rgb(255, 120, 180), rgb(40, 40, 50)) },      -- 💪25
		{ name = "Protein Paul", target = 180, reward = 100, look = look(1, 1.2, 4, rgb(70, 200, 90), rgb(30, 30, 30)) },           -- 💪50
		{ name = "Mountain Mike", target = 276, reward = 150, look = look(1.3, 1.35, 2, rgb(120, 80, 50), rgb(60, 90, 60)) },       -- 💪90
		{ name = "Gym Bro Greg", target = 420, reward = 200, look = look(1.1, 1.4, 1, rgb(40, 140, 255), rgb(220, 220, 220)) },     -- 💪150
		{ name = "Lightning Legs", target = 588, reward = 300, look = look(1.2, 0.95, 5, rgb(255, 220, 0), rgb(255, 220, 0)) },     -- 💪220
		{ name = "Iron Ivan", target = 828, reward = 400, look = look(1.3, 1.5, 1, rgb(70, 70, 75), rgb(30, 30, 35)) },            -- 💪320
		{ name = "The Forklift", target = 1140, reward = 700, look = look(1.7, 1.7, 3, rgb(255, 160, 0), rgb(40, 40, 45)) },       -- 💪450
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
