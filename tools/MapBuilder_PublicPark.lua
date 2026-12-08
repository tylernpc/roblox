-- MapBuilder: Public Park (greybox / blockout)
-- HOW TO RUN: In Studio (NOT while playtesting), paste this line into the Command Bar:
--   require(game.ServerStorage.Tools.MapBuilder_PublicPark:Clone())
-- (Rojo syncs tools/ into ServerStorage.Tools; :Clone() skips the require cache so it re-runs.)
-- Safe to re-run: it deletes and rebuilds Workspace.PublicPark. Ctrl+Z undoes it.
--
-- This lays out WHERE things go with simple blocks. Swap the placeholders
-- for Creator Store / AI-generated models later.

local CHS = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local recording = CHS:TryBeginRecording("Build Public Park")

-- Rivals and equipment come from Config (synced by Rojo). Requiring a clone skips the
-- Command Bar's module cache, so edits to Config show up on the next run.
local Config = require(game:GetService("ReplicatedStorage").Config:Clone())

local GROUND_TOP = 1 -- studs; top of the park's grass

local old = workspace:FindFirstChild("PublicPark")
if old then
	old:Destroy()
end

local park = Instance.new("Model")
park.Name = "PublicPark"
park.Parent = workspace

local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = park
	return f
end

local Ground = folder("Ground")
local Paths = folder("Paths")
local Fence = folder("Fence")
local LiftStations = folder("LiftStations")
local RivalSpots = folder("RivalSpots")
local NPCs = folder("NPCs")
local Gate = folder("Gate")
local Decor = folder("Decor")

-- Make an anchored part. `shape` is optional (Enum.PartType)
local function part(name, parent, size, cframe, color, material, shape)
	local p = Instance.new("Part")
	if shape then
		p.Shape = shape -- set before Size so Roblox doesn't resize it
	end
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Flat disc (cylinders in Roblox lie along X, so rotate them)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local function disc(name, parent, diameter, thickness, pos, color, material)
	return part(name, parent, Vector3.new(thickness, diameter, diameter),
		CFrame.new(pos) * UPRIGHT, color, material, Enum.PartType.Cylinder)
end

-- Floating text sign above a part. Sized in studs (scale) so it shrinks with distance
-- like a real object; pixel-sized signs stay huge far away and pile on top of each other.
local function sign(adornee, text, color, height, studsWide, maxDistance)
	local width = studsWide or 12
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(width, width / 4)
	bb.StudsOffset = Vector3.new(0, height or 6, 0)
	bb.MaxDistance = maxDistance or 150
	bb.Adornee = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = bb

	bb.Parent = adornee
	return bb
end

local GRASS = Color3.fromRGB(86, 140, 70)
local CONCRETE = Color3.fromRGB(190, 190, 185)
local RUBBER = Color3.fromRGB(45, 45, 50)
local WOOD = Color3.fromRGB(120, 85, 55)
local LEAVES = Color3.fromRGB(60, 120, 50)

---------------------------------------------------------------------
-- Ground, plaza and paths (park is 240 x 240 studs, centered at 0,0)
---------------------------------------------------------------------
part("Grass", Ground, Vector3.new(240, 1, 240), CFrame.new(0, GROUND_TOP - 0.5, 0), GRASS, Enum.Material.Grass)
disc("Plaza", Paths, 60, 0.2, Vector3.new(0, GROUND_TOP + 0.1, 0), CONCRETE, Enum.Material.Concrete)

local y = GROUND_TOP + 0.1
part("PathSouth", Paths, Vector3.new(14, 0.2, 90), CFrame.new(0, y, 75), CONCRETE, Enum.Material.Concrete)
part("PathNorth", Paths, Vector3.new(14, 0.2, 90), CFrame.new(0, y, -75), CONCRETE, Enum.Material.Concrete)

-- Straight path from the plaza's edge to a zone (it runs under the zone's floor)
local PLAZA_RADIUS = 30
local function pathTo(name, target)
	local flat = Vector3.new(target.X, 0, target.Z)
	local start = flat.Unit * (PLAZA_RADIUS - 1)
	local length = (flat - start).Magnitude
	local mid = (start + flat) / 2
	part(name, Paths, Vector3.new(10, 0.2, length),
		CFrame.lookAt(Vector3.new(mid.X, y, mid.Z), Vector3.new(flat.X, y, flat.Z)), CONCRETE, Enum.Material.Concrete)
end

---------------------------------------------------------------------
-- Spawn (south end). Reuses the existing SpawnLocation if there is one.
---------------------------------------------------------------------
local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(12, 1, 12)
spawn.CFrame = CFrame.new(0, GROUND_TOP + 0.5, 100)
spawn.Parent = workspace

---------------------------------------------------------------------
-- NPCs: plain R15 rigs built from a Config look (greybox; real characters come in the
-- art pass). Tagged "NPC" so NpcServer plays an idle animation.
---------------------------------------------------------------------
local function npc(name, look, feet, faceToward)
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale = look.height
	desc.WidthScale = look.width
	desc.DepthScale = look.width
	desc.HeadColor = look.skin
	desc.LeftArmColor = look.skin
	desc.RightArmColor = look.skin
	desc.TorsoColor = look.shirt
	desc.LeftLegColor = look.pants
	desc.RightLegColor = look.pants

	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	rig.Name = name
	rig.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- we draw our own signs
	rig.HumanoidRootPart.Anchored = true
	rig:PivotTo(CFrame.lookAt(feet, Vector3.new(faceToward.X, feet.Y, faceToward.Z)))

	-- Stand the feet on the ground
	local box, size = rig:GetBoundingBox()
	rig:PivotTo(rig:GetPivot() + Vector3.new(0, feet.Y - (box.Position.Y - size.Y / 2), 0))

	CollectionService:AddTag(rig, "NPC")
	rig.Parent = NPCs
	return rig, size.Y
end

---------------------------------------------------------------------
-- Layout: the park is a loop of six zones. West = equipment (one tier per zone),
-- east = lift-off rings (three rivals each). South zones (near spawn) are the easiest,
-- north zones (near the gate) the hardest.
---------------------------------------------------------------------
local EQUIPMENT_ZONES = {
	Dumbbells = { title = "Dumbbell Corner", center = Vector3.new(-80, 0, 70) },
	Bench = { title = "Bench Zone", center = Vector3.new(-85, 0, 0) },
	TireFlip = { title = "Tire Yard", center = Vector3.new(-80, 0, -70) },
}
local RIVAL_RINGS = {
	{ title = "Rookie Ring", center = Vector3.new(80, 0, 70) },
	{ title = "Contender Ring", center = Vector3.new(85, 0, 0) },
	{ title = "Champion Ring", center = Vector3.new(80, 0, -70) },
}

---------------------------------------------------------------------
-- Equipment zones: 4 stations in a row plus a coach. Each station is a Model tagged "Lift"
-- with an Equipment attribute; LiftServer does the rest.
---------------------------------------------------------------------
local STATION_Z = { -18, -6, 6, 18 }
local TIER_COLOR = {
	Dumbbells = Color3.fromRGB(200, 200, 205),
	Bench = Color3.fromRGB(255, 196, 0),
	TireFlip = Color3.fromRGB(255, 130, 40),
}
local METAL = Color3.fromRGB(90, 90, 95)
local BLACK = Color3.fromRGB(30, 30, 32)

local function newStation(kind, i)
	local model = Instance.new("Model")
	model.Name = kind .. i
	model:SetAttribute("Equipment", kind)
	CollectionService:AddTag(model, "Lift")
	return model
end

-- Invisible spot the player is locked to while lifting
local function stand(model, pos)
	local p = part("Stand", model, Vector3.new(2, 0.2, 2), CFrame.new(pos), BLACK)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	return p
end

local builders = {}

function builders.Dumbbells(model, x, z)
	local mat = part("Mat", model, Vector3.new(5, 0.2, 5), CFrame.new(x, GROUND_TOP + 0.4, z), RUBBER, Enum.Material.Rubber)
	model.PrimaryPart = mat
	part("Rack", model, Vector3.new(1, 2, 3), CFrame.new(x - 2, GROUND_TOP + 1.4, z), METAL, Enum.Material.Metal)
	for _, dz in { -0.8, 0.8 } do
		local y = GROUND_TOP + 2.8
		part("Handle", model, Vector3.new(2, 0.3, 0.3), CFrame.new(x - 2, y, z + dz), METAL, Enum.Material.Metal, Enum.PartType.Cylinder)
		for _, dx in { -0.9, 0.9 } do
			part("Weight", model, Vector3.new(0.5, 1, 1), CFrame.new(x - 2 + dx, y, z + dz), BLACK, nil, Enum.PartType.Cylinder)
		end
	end
	stand(model, Vector3.new(x + 0.5, GROUND_TOP + 0.5, z))
end

function builders.TireFlip(model, x, z)
	local tire = disc("Tire", model, 7, 1.6, Vector3.new(x + 1, GROUND_TOP + 1.1, z), BLACK, Enum.Material.Rubber)
	model.PrimaryPart = tire
	disc("TireHole", model, 3.5, 1.7, Vector3.new(x + 1, GROUND_TOP + 1.1, z), Color3.fromRGB(55, 55, 58), Enum.Material.Rubber)
	stand(model, Vector3.new(x - 4, GROUND_TOP + 0.5, z))
end

-- Benches are clones of ServerStorage.BenchTemplate (the original bench model; the first
-- run moves workspace.Bench there). Turned 90° so the barbell (a scaled mesh, longer than
-- the model's bounds) runs east-west and doesn't overlap the next bench.
local benchTemplate = ServerStorage:FindFirstChild("BenchTemplate")
local original = workspace:FindFirstChild("Bench")
if not benchTemplate and original and original:IsA("Model") then
	original.Name = "BenchTemplate"
	original.Parent = ServerStorage
	benchTemplate = original
elseif original then
	original:Destroy() -- template already exists; drop the stray copy
end

function builders.Bench(model, x, z)
	if not benchTemplate then
		warn("No ServerStorage.BenchTemplate; bench station left empty")
		return
	end
	local boxCFrame, boxSize = benchTemplate:GetBoundingBox()
	local pivot = benchTemplate:GetPivot()
	local turn = CFrame.Angles(0, math.rad(90), 0)
	local pivotOffset = turn:VectorToWorldSpace(pivot.Position - boxCFrame.Position)
	local bench = benchTemplate:Clone()
	bench.Name = "BenchModel"
	local target = Vector3.new(x, GROUND_TOP + 0.3 + boxSize.Y / 2, z) + pivotOffset
	bench:PivotTo(CFrame.new(target) * turn * pivot.Rotation)
	bench.Parent = model
	model.PrimaryPart = bench.PrimaryPart -- the seat; the player sits on top of it
end

for _, kind in Config.EQUIPMENT_ORDER do
	local equipment = Config.EQUIPMENT[kind]
	local zone = EQUIPMENT_ZONES[kind]
	local cx, cz = zone.center.X, zone.center.Z

	local floor = part(kind .. "Floor", Ground, Vector3.new(30, 0.3, 48),
		CFrame.new(cx, GROUND_TOP + 0.15, cz), RUBBER, Enum.Material.Rubber)
	local label = `{zone.title}\n{equipment.name} · +{equipment.strengthPerRep} 💪 per rep`
	if equipment.requires > 0 then
		label ..= ` · needs {equipment.requires}`
	end
	sign(floor, label, TIER_COLOR[kind], 14, 18, 200)
	pathTo("PathTo" .. kind, zone.center)

	for i, dz in STATION_Z do
		local model = newStation(kind, i)
		builders[kind](model, cx, cz + dz)
		model.Parent = LiftStations
	end

	-- Coach at the plaza-side corner, facing the plaza
	local coach = equipment.coach
	local feet = Vector3.new(cx + 12, GROUND_TOP + 0.3, cz + (cz >= 0 and -20 or 20))
	local rig, height = npc(coach.name, coach.look, feet, Vector3.zero)
	sign(rig.HumanoidRootPart, `{coach.name}\n"{coach.tip}"`, TIER_COLOR[kind], height / 2 + 2, 12, 60)
end

---------------------------------------------------------------------
-- Lift-off rings: three rivals each (Config.RIVALS in order). A rival stands on their pad
-- facing west; the challenger is placed 7 studs west of the pad (LiftOffServer).
---------------------------------------------------------------------
local RING_Z = { 13, 0, -13 }
local EASY, HARD = Color3.fromRGB(80, 200, 90), Color3.fromRGB(230, 50, 50)

for r, ring in RIVAL_RINGS do
	local cx, cz = ring.center.X, ring.center.Z
	local floor = part("Ring" .. r .. "Floor", Ground, Vector3.new(30, 0.3, 44),
		CFrame.new(cx, GROUND_TOP + 0.15, cz), CONCRETE, Enum.Material.Concrete)
	sign(floor, "🥊 " .. ring.title, Color3.fromRGB(255, 90, 90), 16, 16, 200)
	pathTo("PathToRing" .. r, ring.center)
end

for i, rival in Config.RIVALS do
	local ring = RIVAL_RINGS[math.ceil(i / 3)]
	local color = EASY:Lerp(HARD, (i - 1) / math.max(1, #Config.RIVALS - 1))
	local padPos = Vector3.new(ring.center.X + 7, GROUND_TOP + 0.5, ring.center.Z + RING_Z[(i - 1) % 3 + 1])
	local pad = disc("RivalSpot" .. i, RivalSpots, 8, 0.4, padPos, color, Enum.Material.Neon)
	pad:SetAttribute("RivalName", rival.name)
	CollectionService:AddTag(pad, "Rival")

	local _, height = npc(rival.name, rival.look, padPos + Vector3.new(0, 0.2, 0), padPos - Vector3.new(10, 0, 0))
	sign(pad, `{rival.name}\n#{i} · ${rival.reward}`, color, height + 2, 9, 45) -- only readable up close

	-- The pad is where the rival stands; an invisible wall keeps players off it
	local blocker = disc("Blocker", pad, 8, 20, pad.Position + Vector3.new(0, 10, 0), color) -- too tall to jump onto
	blocker.Transparency = 1
	blocker.CanQuery = false
	blocker.CanTouch = false
end

---------------------------------------------------------------------
-- Gate to the Strip Mall Gym (north), locked for now
---------------------------------------------------------------------
local BRICK = Color3.fromRGB(150, 75, 60)
part("PillarLeft", Gate, Vector3.new(3, 14, 3), CFrame.new(-11, GROUND_TOP + 7, -120), BRICK, Enum.Material.Brick)
part("PillarRight", Gate, Vector3.new(3, 14, 3), CFrame.new(11, GROUND_TOP + 7, -120), BRICK, Enum.Material.Brick)
local barrier = part("GateBarrier", Gate, Vector3.new(19, 12, 1),
	CFrame.new(0, GROUND_TOP + 6, -120), Color3.fromRGB(255, 50, 50), Enum.Material.ForceField)
barrier:SetAttribute("UnlocksGym", "StripMall")
barrier:SetAttribute("Cost", 2000)
sign(barrier, "🔒 Strip Mall Gym\n$2,000", Color3.fromRGB(255, 255, 255), 10, 16, 200)

---------------------------------------------------------------------
-- Fence around the park (gap in the north for the gate)
---------------------------------------------------------------------
local fy = GROUND_TOP + 2.5
part("FenceSouth", Fence, Vector3.new(240, 5, 1), CFrame.new(0, fy, 120), WOOD, Enum.Material.WoodPlanks)
part("FenceEast", Fence, Vector3.new(1, 5, 240), CFrame.new(120, fy, 0), WOOD, Enum.Material.WoodPlanks)
part("FenceWest", Fence, Vector3.new(1, 5, 240), CFrame.new(-120, fy, 0), WOOD, Enum.Material.WoodPlanks)
part("FenceNorthLeft", Fence, Vector3.new(107.5, 5, 1), CFrame.new(-66.25, fy, -120), WOOD, Enum.Material.WoodPlanks)
part("FenceNorthRight", Fence, Vector3.new(107.5, 5, 1), CFrame.new(66.25, fy, -120), WOOD, Enum.Material.WoodPlanks)

-- The fence is jumpable (5 studs; a jump reaches ~7), so each segment gets a tall invisible wall
local WALL_HEIGHT = 60
for _, fence in Fence:GetChildren() do
	local wall = part(fence.Name .. "Wall", Fence, Vector3.new(fence.Size.X, WALL_HEIGHT, fence.Size.Z),
		CFrame.new(fence.Position.X, GROUND_TOP + WALL_HEIGHT / 2, fence.Position.Z), WOOD)
	wall.Transparency = 1
	wall.CanQuery = false
	wall.CanTouch = false
end

---------------------------------------------------------------------
-- Decor: fountain, trees, park benches, leaderboard board
---------------------------------------------------------------------
disc("FountainBase", Decor, 16, 2, Vector3.new(0, GROUND_TOP + 1, 0), CONCRETE, Enum.Material.Concrete)
local water = disc("FountainWater", Decor, 14, 0.2, Vector3.new(0, GROUND_TOP + 2.05, 0),
	Color3.fromRGB(70, 140, 220), Enum.Material.Glass)
water.Transparency = 0.3
part("FountainSpout", Decor, Vector3.new(6, 2, 2), CFrame.new(0, GROUND_TOP + 4, 0) * UPRIGHT,
	CONCRETE, Enum.Material.Concrete, Enum.PartType.Cylinder)

-- Kept clear of the six zones
local trees = {
	{ -105, -105 }, { 105, -105 }, { -105, 105 }, { 105, 105 },
	{ -40, 105 }, { 40, 105 }, { -40, -105 }, { 40, -105 },
	{ -108, 35 }, { 108, 35 }, { -108, -35 }, { 108, -35 },
}
for i, pos in trees do
	local x, z = pos[1], pos[2]
	part("TreeTrunk" .. i, Decor, Vector3.new(10, 2.5, 2.5), CFrame.new(x, GROUND_TOP + 5, z) * UPRIGHT,
		WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)
	part("TreeLeaves" .. i, Decor, Vector3.new(12, 12, 12), CFrame.new(x, GROUND_TOP + 12, z),
		LEAVES, Enum.Material.Grass, Enum.PartType.Ball)
end

for i, x in { -14, 14 } do
	part("ParkBenchSeat" .. i, Decor, Vector3.new(3, 1, 8), CFrame.new(x, GROUND_TOP + 1.5, 65), WOOD, Enum.Material.WoodPlanks)
end

local board = part("LeaderboardBoard", Decor, Vector3.new(14, 9, 1),
	CFrame.new(25, GROUND_TOP + 5, 85), Color3.fromRGB(30, 30, 35))
local surface = Instance.new("SurfaceGui")
surface.Face = Enum.NormalId.Back -- faces the spawn (+Z)
surface.Parent = board
local title = Instance.new("TextLabel")
title.Size = UDim2.fromScale(1, 1)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.Text = "🏆 Top Lifters\n(coming soon)"
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(255, 196, 0)
title.Parent = surface

if recording then
	CHS:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print("✅ Public Park built. Check Workspace.PublicPark")
return true -- ModuleScripts must return a value
