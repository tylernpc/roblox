-- MapBuilder: Public Park (greybox / blockout)
-- HOW TO RUN: In Studio (NOT while playtesting), open View → Command Bar,
-- paste this whole file into the Command Bar at the bottom, press Enter.
-- Safe to re-run: it deletes and rebuilds Workspace.PublicPark. Ctrl+Z undoes it.
--
-- This lays out WHERE things go with simple blocks. Swap the placeholders
-- for Creator Store / AI-generated models later.

local CHS = game:GetService("ChangeHistoryService")
local recording = CHS:TryBeginRecording("Build Public Park")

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
local BenchSpots = folder("BenchSpots")
local RivalSpots = folder("RivalSpots")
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
part("PathEast", Paths, Vector3.new(45, 0.2, 14), CFrame.new(52, y, 0), CONCRETE, Enum.Material.Concrete)
part("PathWest", Paths, Vector3.new(30, 0.2, 14), CFrame.new(-45, y, 0), CONCRETE, Enum.Material.Concrete)

---------------------------------------------------------------------
-- Spawn (south end). Reuses the existing SpawnLocation if there is one.
---------------------------------------------------------------------
local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(12, 1, 12)
spawn.CFrame = CFrame.new(0, GROUND_TOP + 0.5, 100)
spawn.Parent = workspace

---------------------------------------------------------------------
-- Lifting area (west): rubber floor + 4 bench spots
---------------------------------------------------------------------
local liftFloor = part("LiftingFloor", Ground, Vector3.new(40, 0.3, 56),
	CFrame.new(-80, GROUND_TOP + 0.15, 0), RUBBER, Enum.Material.Rubber)
sign(liftFloor, "🏋️ Lifting Area", Color3.fromRGB(255, 196, 0), 12, 24, 200)

local benchZ = { -18, -6, 6, 18 }
for i, z in benchZ do
	local spot = part("BenchSpot" .. i, BenchSpots, Vector3.new(6, 0.2, 8),
		CFrame.new(-80, GROUND_TOP + 0.4, z), Color3.fromRGB(255, 196, 0), Enum.Material.Neon)
	spot.Transparency = 0.6
	spot.CanCollide = false
end

---------------------------------------------------------------------
-- Lift-off area (east): 3 rival pads
---------------------------------------------------------------------
local rivalFloor = part("LiftOffFloor", Ground, Vector3.new(40, 0.3, 64),
	CFrame.new(92, GROUND_TOP + 0.15, 0), CONCRETE, Enum.Material.Concrete)
sign(rivalFloor, "🥊 Lift-Offs", Color3.fromRGB(255, 90, 90), 14, 24, 200)

local rivals = {
	-- Targets/rewards live in Config.RIVALS; the labels here are just signs
	{ name = "Big Rick", label = "Easy · $150", z = 20, color = Color3.fromRGB(80, 200, 90) },
	{ name = "Mountain Mike", label = "Medium · $400", z = 0, color = Color3.fromRGB(255, 160, 40) },
	{ name = "The Forklift", label = "Hard · $900", z = -20, color = Color3.fromRGB(230, 60, 60) },
}
for i, rival in rivals do
	local pad = disc("RivalSpot" .. i, RivalSpots, 10, 0.4,
		Vector3.new(92, GROUND_TOP + 0.5, rival.z), rival.color, Enum.Material.Neon)
	pad:SetAttribute("RivalName", rival.name)
	game:GetService("CollectionService"):AddTag(pad, "Rival")
	sign(pad, rival.name .. "\n" .. rival.label, rival.color, 6, 10, 50) -- only readable up close

	-- The pad is where the rival stands; an invisible wall keeps players off it
	local blocker = disc("Blocker", pad, 10, 20, pad.Position + Vector3.new(0, 10, 0), rival.color) -- too tall to jump onto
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

local trees = {
	{ -100, -100 }, { 100, -100 }, { -100, 100 }, { 100, 100 },
	{ -40, 100 }, { 40, 100 }, { -40, -100 }, { 40, -100 },
	{ -100, 60 }, { 100, 60 }, { -100, -60 }, { 100, -60 },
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

---------------------------------------------------------------------
-- Benches: one tagged copy of ServerStorage.BenchTemplate on each BenchSpot.
-- First run moves the original workspace.Bench into ServerStorage as the template.
---------------------------------------------------------------------
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local template = ServerStorage:FindFirstChild("BenchTemplate")
local original = workspace:FindFirstChild("Bench")
if not template and original and original:IsA("Model") then
	original.Name = "BenchTemplate"
	original.Parent = ServerStorage
	template = original
elseif original then
	original:Destroy() -- template already exists; drop the stray copy
end

local Benches = folder("Benches")
if template then
	local boxCFrame, boxSize = template:GetBoundingBox()
	local pivot = template:GetPivot()
	-- Turned 90° so the barbell (a scaled mesh, longer than the model's bounds) runs east-west
	-- and doesn't overlap the next bench.
	local turn = CFrame.Angles(0, math.rad(90), 0)
	local pivotOffset = turn:VectorToWorldSpace(pivot.Position - boxCFrame.Position)
	for i = 1, #benchZ do
		local spot = BenchSpots["BenchSpot" .. i]
		local bench = template:Clone()
		bench.Name = "Bench" .. i
		local target = Vector3.new(spot.Position.X, GROUND_TOP + 0.3 + boxSize.Y / 2, spot.Position.Z) + pivotOffset
		bench:PivotTo(CFrame.new(target) * turn * pivot.Rotation)
		CollectionService:AddTag(bench, "Bench")
		bench.Parent = Benches
	end
else
	warn("No workspace.Bench or ServerStorage.BenchTemplate found; benches not placed")
end

if recording then
	CHS:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print("✅ Public Park built. Check Workspace.PublicPark")
