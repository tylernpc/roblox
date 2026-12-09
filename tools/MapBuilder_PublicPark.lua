-- MapBuilder: Public Park
-- HOW TO RUN: In Studio (NOT while playtesting), paste this line into the Command Bar:
--   require(game.ServerStorage.Tools.MapBuilder_PublicPark:Clone())
-- (Rojo syncs tools/ into ServerStorage.Tools; :Clone() skips the require cache so it re-runs.)
-- Safe to re-run: it deletes and rebuilds Workspace.PublicPark (and re-applies Lighting). Ctrl+Z undoes it.
--
-- Everything is built from parts in code (no Toolbox models), so it's reproducible and
-- free of third-party scripts. Swap pieces for custom meshes in the art pass.

local CHS = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local recording = CHS:TryBeginRecording("Build Public Park")

-- Rivals and equipment come from Config (synced by Rojo). Requiring a clone skips the
-- Command Bar's module cache, so edits to Config show up on the next run.
local Config = require(game:GetService("ReplicatedStorage").Config:Clone())

local GROUND_TOP = 1 -- studs; top of the park's grass
local rng = Random.new(7) -- fixed seed: trees/flowers land in the same spots every run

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
local Trees = folder("Trees")
local Surroundings = folder("Surroundings")

---------------------------------------------------------------------
-- Palette
---------------------------------------------------------------------
local rgb = Color3.fromRGB
local GRASS = rgb(80, 132, 60)
local PAVING = rgb(214, 204, 184)
local PLAZA_BRICK = rgb(176, 104, 80)
local CONCRETE = rgb(196, 194, 188)
local STONE = rgb(150, 146, 140)
local RUBBER = rgb(45, 45, 50)
local WOOD = rgb(124, 88, 58)
local DARK_WOOD = rgb(92, 64, 44)
local IRON = rgb(40, 42, 45)
local BRICK = rgb(150, 75, 60)
local SOIL = rgb(86, 60, 42)
local LEAF_GREENS = { rgb(62, 122, 52), rgb(78, 140, 58), rgb(52, 108, 60), rgb(96, 150, 62) }
local FLOWERS = { rgb(240, 80, 90), rgb(255, 200, 60), rgb(250, 250, 250), rgb(190, 110, 230), rgb(255, 140, 60) }
local LAMP_GLOW = rgb(255, 226, 170)

---------------------------------------------------------------------
-- Part helpers
---------------------------------------------------------------------
-- Anchored part. `shape` is optional (Enum.PartType)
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

-- Roblox cylinders lie along X; this stands them up
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- Flat disc centered at pos
local function disc(name, parent, diameter, thickness, pos, color, material)
	return part(name, parent, Vector3.new(thickness, diameter, diameter),
		CFrame.new(pos) * UPRIGHT, color, material, Enum.PartType.Cylinder)
end

-- Vertical cylinder standing on basePos
local function pillar(name, parent, height, diameter, basePos, color, material)
	return part(name, parent, Vector3.new(height, diameter, diameter),
		CFrame.new(basePos + Vector3.new(0, height / 2, 0)) * UPRIGHT, color, material, Enum.PartType.Cylinder)
end

local function ball(name, parent, diameter, pos, color, material)
	return part(name, parent, Vector3.one * diameter, CFrame.new(pos), color, material, Enum.PartType.Ball)
end

local function model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

local function onGround(x, z)
	return Vector3.new(x, GROUND_TOP, z)
end

-- Floating text above a part. Sized in studs (scale) so it shrinks with distance like a
-- real object; pixel-sized signs stay huge far away and pile on top of each other.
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

-- A physical signboard (title + subtitle) on two posts, facing `facing`.
-- `lift` = studs from the ground to the bottom of the board.
local function signBoard(name, parent, basePos, facing, width, height, lift, title, subtitle, color, withPosts)
	local m = model(name, parent)
	local look = CFrame.lookAt(basePos, basePos + facing)
	local boardCF = look * CFrame.new(0, lift + height / 2, 0)
	local board = part("Board", m, Vector3.new(width, height, 0.6), boardCF, rgb(34, 34, 40))
	-- Colored frame around the edge (a frame, not a backing slab, so the back looks finished too)
	for _, s in { -1, 1 } do
		part("Trim", m, Vector3.new(width + 0.6, 0.3, 0.8), boardCF * CFrame.new(0, s * (height / 2 + 0.15), 0), color)
		part("Trim", m, Vector3.new(0.3, height + 0.6, 0.8), boardCF * CFrame.new(s * (width / 2 + 0.15), 0, 0), color)
	end
	if withPosts ~= false then
		for _, dx in { -width / 2 + 1.5, width / 2 - 1.5 } do
			part("Post", m, Vector3.new(0.8, lift + 0.3, 0.8), look * CFrame.new(dx, lift / 2, 0.25), IRON, Enum.Material.Metal)
		end
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	gui.Parent = board
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.04, 0)
	padding.PaddingRight = UDim.new(0.04, 0)
	padding.PaddingTop = UDim.new(0.08, 0)
	padding.PaddingBottom = UDim.new(0.08, 0)
	padding.Parent = gui

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.fromScale(1, subtitle and 0.62 or 1)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextScaled = true
	titleLabel.TextColor3 = color
	titleLabel.Text = title
	titleLabel.Parent = gui
	if subtitle then
		local sub = Instance.new("TextLabel")
		sub.Position = UDim2.fromScale(0, 0.64)
		sub.Size = UDim2.fromScale(1, 0.36)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.FredokaOne
		sub.TextScaled = true
		sub.TextColor3 = rgb(235, 235, 235)
		sub.Text = subtitle
		sub.Parent = gui
	end
	return m
end

---------------------------------------------------------------------
-- Creator Store assets (kept in the place file under ServerStorage.Assets; credits are in its
-- "Credits" attribute). If they're missing, the helpers below fall back to plain parts.
--   Trees/Bushes: Yasu's Stylized Tree Pack (mvyasu, asset 79689531752352)
--   Rocks:        Stylized Rock Pack (robtheidiot, asset 13433995306)
--   Props:        Lakeside Park Props - Free Sampler (EstaTiK, asset 130595135180135)
---------------------------------------------------------------------
local Assets = ServerStorage:FindFirstChild("Assets")
local function assetList(folderName, names)
	local f = Assets and Assets:FindFirstChild(folderName)
	if not f then
		return nil
	end
	local list = {}
	for _, name in names or {} do
		table.insert(list, f:FindFirstChild(name))
	end
	if not names then
		list = f:GetChildren()
	end
	return #list > 0 and list or nil
end
local function assetProp(name)
	local f = Assets and Assets:FindFirstChild("Props")
	return f and f:FindFirstChild(name)
end
-- Broad, round trees for the lawns; every tree but the giant Tree_20 for the forest
local PARK_TREES = assetList("Trees", { "Tree_01", "Tree_02", "Tree_03", "Tree_04", "Tree_05", "Tree_06", "Tree_09", "Tree_13", "Tree_17", "Tree_18" })
local FOREST_TREES = assetList("Trees")
local BUSHES = assetList("Bushes")
local ROCKS = assetList("Rocks")
-- The leaf textures are colorless; MeshPart.Color tints them
-- (the leaf texture is yellow-green, so a blue-leaning tint lands on a fresh green)
local CANOPY_TINTS = { rgb(80, 175, 115), rgb(70, 160, 100), rgb(95, 185, 120), rgb(65, 150, 95) }

-- Clone `src`, scale it to `height` studs, turn it `yaw` radians and stand it on `pos`.
-- `anchorName` (optional) = the part whose X/Z goes on `pos` (e.g. a tree's trunk).
local function placeModel(src, parent, pos, height, yaw, anchorName)
	local m = src:Clone()
	if m:IsA("BasePart") then -- single-mesh assets (the rocks): wrap so they scale/pivot like models
		local wrapper = Instance.new("Model")
		m.Parent = wrapper
		wrapper.PrimaryPart = m
		m = wrapper
	end
	if height then
		local _, size = m:GetBoundingBox()
		m:ScaleTo(m:GetScale() * height / size.Y)
	end
	local pivot = m:GetPivot()
	m:PivotTo(CFrame.new(pivot.Position) * CFrame.Angles(0, yaw or 0, 0) * pivot.Rotation)
	local box, size = m:GetBoundingBox()
	local anchor = box.Position
	if anchorName then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name:find(anchorName) then
				anchor = d.Position
				break
			end
		end
	end
	local bottom = box.Position.Y - size.Y / 2
	m:PivotTo(m:GetPivot() + Vector3.new(pos.X - anchor.X, pos.Y - bottom, pos.Z - anchor.Z))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m.Parent = parent
	return m
end

local function tintCanopy(m)
	local tint = pick(CANOPY_TINTS)
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") and not d.Name:find("Trunk") then
			d.Color = tint
		end
	end
end

---------------------------------------------------------------------
-- Scenery helpers
---------------------------------------------------------------------
local function tree(pos, scale, parent)
	local pool = parent == Surroundings and FOREST_TREES or PARK_TREES
	if pool then
		local m = placeModel(pick(pool), parent or Trees, pos - Vector3.new(0, 0.4, 0), 20 * scale, rng:NextNumber(0, math.pi * 2), "Trunk")
		m.Name = "Tree"
		tintCanopy(m)
		return m
	end
	local m = model("Tree", parent or Trees)
	local trunkHeight = 8 * scale
	pillar("Trunk", m, trunkHeight, 1.4 * scale, pos, WOOD, Enum.Material.Wood)
	local top = pos + Vector3.new(0, trunkHeight, 0)
	ball("Canopy", m, 10 * scale, top + Vector3.new(0, 1.5 * scale, 0), pick(LEAF_GREENS), Enum.Material.Grass)
	for _ = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		local offset = Vector3.new(math.cos(a) * 3 * scale, rng:NextNumber(-1, 2) * scale, math.sin(a) * 3 * scale)
		ball("Canopy", m, rng:NextNumber(6, 8) * scale, top + offset, pick(LEAF_GREENS), Enum.Material.Grass)
	end
	return m
end

local function bush(pos, scale)
	if BUSHES then
		local m = placeModel(pick(BUSHES), Decor, pos - Vector3.new(0, 0.3, 0), rng:NextNumber(3.2, 4.2) * scale, rng:NextNumber(0, math.pi * 2))
		m.Name = "Bush"
		tintCanopy(m)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
			end
		end
		return
	end
	local m = model("Bush", Decor)
	for _ = 1, rng:NextInteger(2, 3) do
		local d = rng:NextNumber(2.6, 3.8) * scale
		local offset = Vector3.new(rng:NextNumber(-1.2, 1.2) * scale, d * 0.3, rng:NextNumber(-1.2, 1.2) * scale)
		local b = ball("Leaves", m, d, pos + offset, pick(LEAF_GREENS), Enum.Material.Grass)
		b.CanCollide = false
	end
end

local function rock(pos, scale)
	if ROCKS then
		for i = 1, 2 do -- a big rock and a small one beside it
			local offset = i == 1 and Vector3.zero or Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
			local m = placeModel(pick(ROCKS), Decor, pos + offset - Vector3.new(0, 0.6, 0),
				(i == 1 and rng:NextNumber(3, 4.5) or rng:NextNumber(1.5, 2.2)) * scale, rng:NextNumber(0, math.pi * 2))
			m.Name = "Rock"
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Color = rgb(176, 170, 160) -- warm grey (the texture is bluish white)
				end
			end
		end
		return
	end
	local m = model("Rock", Decor)
	for _ = 1, 2 do
		local size = Vector3.new(rng:NextNumber(2, 3.5), rng:NextNumber(1.2, 2.2), rng:NextNumber(2, 3)) * scale
		local spin = CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi), rng:NextNumber(-0.3, 0.3))
		local offset = Vector3.new(rng:NextNumber(-1, 1), size.Y * 0.3, rng:NextNumber(-1, 1)) * scale
		part("Stone", m, size, CFrame.new(pos + offset) * spin, STONE, Enum.Material.Slate)
	end
end

local function flowerBed(pos, radius)
	local m = model("FlowerBed", Decor)
	local h = 0.7
	disc("Edging", m, radius * 2 + 1, h, pos + Vector3.new(0, h / 2, 0), STONE, Enum.Material.Cobblestone)
	disc("Soil", m, radius * 2, h, pos + Vector3.new(0, h / 2 + 0.05, 0), SOIL, Enum.Material.Ground)
	local soilTop = pos.Y + h + 0.05
	if BUSHES then
		-- A few small leafy shrubs with flowers dotted between them
		for i = 1, 3 do
			local a = i / 3 * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
			local spot = Vector3.new(pos.X + math.cos(a) * radius * 0.45, soilTop - 0.2, pos.Z + math.sin(a) * radius * 0.45)
			local shrub = placeModel(pick(BUSHES), m, spot, rng:NextNumber(2, 2.8), rng:NextNumber(0, math.pi * 2))
			tintCanopy(shrub)
			for _, d in shrub:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanCollide = false
				end
			end
		end
		for _ = 1, 14 do
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * (radius - 0.5)
			local p = ball("Flower", m, rng:NextNumber(0.45, 0.65),
				Vector3.new(pos.X + math.cos(a) * r, soilTop + 0.25, pos.Z + math.sin(a) * r), pick(FLOWERS))
			p.CastShadow = false
			p.CanCollide = false
		end
		return
	end
	for i = 1, math.floor(radius * radius * 1.6) do
		local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * (radius - 0.6)
		local spot = Vector3.new(pos.X + math.cos(a) * r, soilTop, pos.Z + math.sin(a) * r)
		local isLeaf = i % 3 == 0
		local p = ball(isLeaf and "Leaf" or "Flower", m, isLeaf and rng:NextNumber(1.2, 1.6) or rng:NextNumber(0.7, 1),
			spot + Vector3.new(0, 0.35, 0), isLeaf and pick(LEAF_GREENS) or pick(FLOWERS),
			isLeaf and Enum.Material.Grass or Enum.Material.SmoothPlastic)
		p.CastShadow = false
		p.CanCollide = false
	end
end

-- Park bench at pos, facing `toward`
local BENCH_YAW = 0 -- turns the bench asset so its seat faces `toward`
local function parkBench(pos, toward)
	local cf = CFrame.lookAt(onGround(pos.X, pos.Z), onGround(toward.X, toward.Z))
	local src = assetProp("ParkBench")
	if src then
		local _, yaw = cf:ToOrientation()
		placeModel(src, Decor, onGround(pos.X, pos.Z), 4, yaw + BENCH_YAW).Name = "ParkBench"
		return
	end
	local m = model("ParkBench", Decor)
	part("Seat", m, Vector3.new(6, 0.35, 1.8), cf * CFrame.new(0, 1.9, 0), WOOD, Enum.Material.WoodPlanks)
	part("Back", m, Vector3.new(6, 1.4, 0.3), cf * CFrame.new(0, 2.9, 0.95) * CFrame.Angles(math.rad(12), 0, 0), WOOD, Enum.Material.WoodPlanks)
	for _, dx in { -2.5, 2.5 } do
		part("Leg", m, Vector3.new(0.3, 1.8, 1.6), cf * CFrame.new(dx, 1, 0.1), IRON, Enum.Material.Metal)
		part("BackLeg", m, Vector3.new(0.3, 1.6, 0.3), cf * CFrame.new(dx, 2.6, 0.95), IRON, Enum.Material.Metal)
	end
end

local function trashCan(pos)
	local src = assetProp("LitterBin")
	if src then
		placeModel(src, Decor, onGround(pos.X, pos.Z), 3, rng:NextNumber(0, math.pi * 2)).Name = "TrashCan"
		return
	end
	local m = model("TrashCan", Decor)
	pillar("Can", m, 2.6, 1.7, onGround(pos.X, pos.Z), rgb(46, 92, 60), Enum.Material.Metal)
	pillar("Lid", m, 0.3, 1.9, onGround(pos.X, pos.Z) + Vector3.new(0, 2.6, 0), IRON, Enum.Material.Metal)
end

local function lamp(pos)
	local src = assetProp("ParkLantern")
	if src then
		local m = placeModel(src, Decor, onGround(pos.X, pos.Z), 12.5, 0)
		m.Name = "Lamp"
		local glass = m:FindFirstChild("Lantern Glazing", true)
		if glass and glass:IsA("BasePart") then
			local light = Instance.new("PointLight")
			light.Color = LAMP_GLOW
			light.Range = 18
			light.Brightness = 1.2
			light.Shadows = false
			light.Parent = glass
		end
		return
	end
	local m = model("Lamp", Decor)
	local base = onGround(pos.X, pos.Z)
	pillar("Base", m, 0.8, 1.2, base, IRON, Enum.Material.Metal)
	pillar("Post", m, 10, 0.45, base, IRON, Enum.Material.Metal)
	local bulb = ball("Bulb", m, 1.5, base + Vector3.new(0, 10.7, 0), LAMP_GLOW, Enum.Material.Neon)
	part("Cap", m, Vector3.new(1.8, 0.3, 1.8), CFrame.new(base + Vector3.new(0, 11.55, 0)), IRON, Enum.Material.Metal)
	local light = Instance.new("PointLight")
	light.Color = LAMP_GLOW
	light.Range = 18
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = bulb
end

-- Low border around a rectangular floor
local function border(name, parent, center, sizeX, sizeZ, color, width, height, material)
	for _, s in { -1, 1 } do
		part(name, parent, Vector3.new(sizeX, height, width),
			CFrame.new(center.X, GROUND_TOP + height / 2, center.Z + s * (sizeZ / 2 - width / 2)), color, material)
		part(name, parent, Vector3.new(width, height, sizeZ),
			CFrame.new(center.X + s * (sizeX / 2 - width / 2), GROUND_TOP + height / 2, center.Z), color, material)
	end
end

---------------------------------------------------------------------
-- Lighting: warm afternoon, light haze so the far trees fade out
---------------------------------------------------------------------
local function effect(className)
	local e = Lighting:FindFirstChildOfClass(className) or Instance.new(className)
	e.Parent = Lighting
	return e
end
Lighting.ClockTime = 14.5
Lighting.GeographicLatitude = 30
Lighting.Brightness = 2.5
Lighting.Ambient = rgb(70, 70, 80)
Lighting.OutdoorAmbient = rgb(135, 135, 145)
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 0.5
Lighting.GlobalShadows = true
pcall(function()
	Lighting.Technology = Enum.Technology.Future
end)
local atmosphere = effect("Atmosphere")
atmosphere.Density = 0.3
atmosphere.Offset = 0.2
atmosphere.Color = rgb(200, 222, 238)
atmosphere.Decay = rgb(110, 125, 140)
atmosphere.Glare = 0.25
atmosphere.Haze = 1.2
local bloom = effect("BloomEffect")
bloom.Intensity = 0.35
bloom.Size = 24
bloom.Threshold = 1.6
local grade = effect("ColorCorrectionEffect")
grade.Saturation = 0.12
grade.Contrast = 0.06
grade.Brightness = 0.01
grade.TintColor = rgb(255, 252, 245)
local rays = effect("SunRaysEffect")
rays.Intensity = 0.04
rays.Spread = 0.6
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Cover = 0.45
clouds.Density = 0.6
clouds.Parent = workspace.Terrain

---------------------------------------------------------------------
-- Ground, plaza and paths (park is 240 x 240 studs, centered at 0,0)
---------------------------------------------------------------------
-- Terrain grass (with 3D grass blades) under the whole park and the land around it.
-- NOTE: this clears all Terrain in the place first.
local Terrain = workspace.Terrain
local FILL_SURFACE_OFFSET = 2 -- FillBlock's visible surface lands ~2 studs above the block's top
Terrain:Clear()
Terrain.Decoration = true -- grass blades on Grass terrain
Terrain.GrassLength = 0.45 -- short, mowed-park look
Terrain:SetMaterialColor(Enum.Material.Grass, GRASS)
Terrain:SetMaterialColor(Enum.Material.LeafyGrass, GRASS) -- bladeless grass under paths/floors (see unGrass)
local terrainTop = GROUND_TOP - 0.1 - FILL_SURFACE_OFFSET
Terrain:FillBlock(CFrame.new(0, terrainTop - 8, 0), Vector3.new(1400, 16, 1400), Enum.Material.Grass)
-- Rolling hills past the forest (none on the road north)
for i = 1, 16 do
	local a = i / 16 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
	local r = rng:NextNumber(330, 520)
	local center = Vector3.new(math.cos(a) * r, rng:NextNumber(-45, -25), math.sin(a) * r)
	if not (math.abs(center.X) < 90 and center.Z < 0) then
		Terrain:FillBall(center, rng:NextNumber(60, 95), Enum.Material.Grass)
	end
end

-- Grass blades render straight through parts, so under every flat surface the terrain is
-- swapped to bladeless LeafyGrass (same color). Terrain voxels are 4 studs, so it's approximate.
local function unGrass(p)
	local cf, size = p.CFrame, p.Size
	local w, d, axisA, axisB = size.X, size.Z, cf.RightVector, cf.LookVector
	local round = p:IsA("Part") and p.Shape == Enum.PartType.Cylinder
	if round then -- discs are cylinders stood up: their footprint is Y x Z
		w, axisA = size.Y, cf.UpVector
	end
	if math.abs(axisA.Y) > 0.5 or math.abs(axisB.Y) > 0.5 then
		return -- not lying flat
	end
	local done = {}
	local margin = 2 -- blades lean, so clear a little past the edge too
	for a = -w / 2 - margin, w / 2 + margin, 1.5 do
		for b = -d / 2 - margin, d / 2 + margin, 1.5 do
			if not round or (a * a + b * b) <= (w / 2 + margin) ^ 2 then
				local pt = cf.Position + axisA * a + axisB * b
				local gx, gz = math.floor(pt.X / 4) * 4, math.floor(pt.Z / 4) * 4
				local key = gx .. "," .. gz
				if not done[key] then
					done[key] = true
					Terrain:ReplaceMaterial(Region3.new(Vector3.new(gx, -8, gz), Vector3.new(gx + 4, 4, gz + 4)), 4,
						Enum.Material.Grass, Enum.Material.LeafyGrass)
				end
			end
		end
	end
end

-- Layers sit 0.05 apart so they don't flicker: paths < plaza brick < plaza paving
local PATH_Y = GROUND_TOP + 0.05
disc("PlazaBrick", Paths, 60, 0.2, Vector3.new(0, GROUND_TOP + 0.1, 0), PLAZA_BRICK, Enum.Material.Brick)
disc("PlazaPaving", Paths, 50, 0.2, Vector3.new(0, GROUND_TOP + 0.15, 0), PAVING, Enum.Material.Pavement)

local function path(name, width, from, to)
	local a, b = Vector3.new(from.X, PATH_Y, from.Z), Vector3.new(to.X, PATH_Y, to.Z)
	return part(name, Paths, Vector3.new(width, 0.2, (b - a).Magnitude),
		CFrame.lookAt((a + b) / 2, b), PAVING, Enum.Material.Pavement)
end

-- Raised stone curbs along both edges of a path (gives the paths some depth)
local CURB = rgb(172, 166, 156)
local function curbs(name, width, from, to)
	local a, b = Vector3.new(from.X, 0, from.Z), Vector3.new(to.X, 0, to.Z)
	local look = CFrame.lookAt(onGround((a.X + b.X) / 2, (a.Z + b.Z) / 2), onGround(b.X, b.Z))
	for _, s in { -1, 1 } do
		part(name .. "Curb", Paths, Vector3.new(0.6, 0.5, (b - a).Magnitude), look * CFrame.new(s * (width / 2 + 0.3), 0.2, 0),
			CURB, Enum.Material.Concrete)
	end
end

local PLAZA_RADIUS = 30
path("PathSouth", 14, Vector3.new(0, 0, 28), Vector3.new(0, 0, 120))
curbs("PathSouth", 14, Vector3.new(0, 0, PLAZA_RADIUS + 0.5), Vector3.new(0, 0, 120))
path("PathNorth", 14, Vector3.new(0, 0, -28), Vector3.new(0, 0, -120))
curbs("PathNorth", 14, Vector3.new(0, 0, -PLAZA_RADIUS - 0.5), Vector3.new(0, 0, -120))
path("Road", 14, Vector3.new(0, 0, -120), Vector3.new(0, 0, -300))
curbs("Road", 14, Vector3.new(0, 0, -121), Vector3.new(0, 0, -300))

-- Path from the plaza's edge to a zone (it runs under the zone's floor), with a lamp halfway.
-- halfX/halfZ = the zone floor's half size, so the curbs stop at its edge.
local function pathTo(name, target, halfX, halfZ)
	local flat = Vector3.new(target.X, 0, target.Z)
	local dir = flat.Unit
	local start = dir * (PLAZA_RADIUS - 2)
	path(name, 10, start, flat)
	local toEdge = math.min(halfX / math.max(math.abs(dir.X), 1e-3), halfZ / math.max(math.abs(dir.Z), 1e-3))
	curbs(name, 10, dir * (PLAZA_RADIUS + 0.5), flat - dir * (toEdge + 0.5))
	local mid = start:Lerp(flat, 0.45)
	local side = dir:Cross(Vector3.yAxis)
	lamp(mid + side * 6.5)
end

---------------------------------------------------------------------
-- Spawn (south end). Invisible: players appear on the path facing the plaza.
---------------------------------------------------------------------
local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(12, 1, 12)
spawn.CFrame = CFrame.new(0, GROUND_TOP + 0.5, 100)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Neutral = true
for _, child in spawn:GetChildren() do
	if child:IsA("Decal") then
		child:Destroy()
	end
end
spawn.Parent = workspace

-- Welcome sign over the south path: the first thing a new player sees
local GOLD = rgb(255, 196, 0)
for _, x in { -11.25, 11.25 } do
	part("WelcomePillar", Decor, Vector3.new(2.5, 17, 2.5), CFrame.new(x, GROUND_TOP + 8.5, 86), BRICK, Enum.Material.Brick)
	part("WelcomePillarCap", Decor, Vector3.new(3.2, 0.8, 3.2), CFrame.new(x, GROUND_TOP + 17.4, 86), STONE, Enum.Material.Slate)
end
signBoard("WelcomeSign", Decor, onGround(0, 86), Vector3.new(0, 0, 1), 20, 4.5, 12, "💪 Public Park", "Lift. Challenge rivals. Get strong.", GOLD, false)

---------------------------------------------------------------------
-- NPCs. If ServerStorage.Assets.Characters has a model with the NPC's name (e.g. the
-- generated coach avatars), that's used, scaled by look.height; otherwise a plain R15 rig is
-- built from the Config look. Tagged "NPC" so NpcServer plays an idle animation.
---------------------------------------------------------------------
local NORMAL_HEIGHT = 5.5 -- studs; a standard R15 character at height scale 1
local function npc(name, look, feet, faceToward)
	local characters = Assets and Assets:FindFirstChild("Characters")
	local custom = characters and characters:FindFirstChild(name)
	if custom then
		local rig = custom:Clone()
		local _, size = rig:GetBoundingBox()
		rig:ScaleTo(rig:GetScale() * NORMAL_HEIGHT * look.height / size.Y)
		local humanoid = rig:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		for _, d in rig:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = d.Name == "HumanoidRootPart" -- the root holds it; the rest animates
			end
		end
		rig:PivotTo(CFrame.lookAt(feet, Vector3.new(faceToward.X, feet.Y, faceToward.Z)))
		local box, box2 = rig:GetBoundingBox()
		rig:PivotTo(rig:GetPivot() + Vector3.new(0, feet.Y - (box.Position.Y - box2.Y / 2), 0))
		CollectionService:AddTag(rig, "NPC")
		rig.Parent = NPCs
		return rig, box2.Y
	end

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
-- Equipment zones: 4 stations in a row, a coach, and a signboard at the back.
-- Each station is a Model tagged "Lift" with an Equipment attribute; LiftServer does the rest.
---------------------------------------------------------------------
local STATION_Z = { -18, -6, 6, 18 }
local TIER_COLOR = {
	Dumbbells = rgb(120, 200, 255),
	Bench = rgb(255, 196, 0),
	TireFlip = rgb(255, 130, 40),
}
local METAL = rgb(90, 90, 95)
local BLACK = rgb(30, 30, 32)

local function newStation(kind, i)
	local m = Instance.new("Model")
	m.Name = kind .. i
	m:SetAttribute("Equipment", kind)
	CollectionService:AddTag(m, "Lift")
	return m
end

-- Invisible spot the player is locked to while lifting
local function stand(m, pos)
	local p = part("Stand", m, Vector3.new(2, 0.2, 2), CFrame.new(pos), BLACK)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	return p
end

local builders = {}

function builders.Dumbbells(m, x, z)
	local mat = part("Mat", m, Vector3.new(5, 0.2, 5), CFrame.new(x, GROUND_TOP + 0.4, z), RUBBER, Enum.Material.Rubber)
	m.PrimaryPart = mat
	part("Rack", m, Vector3.new(1, 2, 3), CFrame.new(x - 2, GROUND_TOP + 1.4, z), METAL, Enum.Material.Metal)
	for _, dz in { -0.8, 0.8 } do
		local y = GROUND_TOP + 2.8
		part("Handle", m, Vector3.new(2, 0.3, 0.3), CFrame.new(x - 2, y, z + dz), METAL, Enum.Material.Metal, Enum.PartType.Cylinder)
		for _, dx in { -0.9, 0.9 } do
			part("Weight", m, Vector3.new(0.5, 1, 1), CFrame.new(x - 2 + dx, y, z + dz), BLACK, nil, Enum.PartType.Cylinder)
		end
	end
	stand(m, Vector3.new(x + 0.5, GROUND_TOP + 0.5, z))
end

function builders.TireFlip(m, x, z)
	local tire = disc("Tire", m, 7, 1.6, Vector3.new(x + 1, GROUND_TOP + 1.1, z), BLACK, Enum.Material.Rubber)
	m.PrimaryPart = tire
	disc("TireHole", m, 3.5, 1.7, Vector3.new(x + 1, GROUND_TOP + 1.1, z), rgb(55, 55, 58), Enum.Material.Rubber)
	stand(m, Vector3.new(x - 4, GROUND_TOP + 0.5, z))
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

function builders.Bench(m, x, z)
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
	bench.Parent = m
	m.PrimaryPart = bench.PrimaryPart -- the seat; the player sits on top of it
end

for _, kind in Config.EQUIPMENT_ORDER do
	local equipment = Config.EQUIPMENT[kind]
	local zone = EQUIPMENT_ZONES[kind]
	local cx, cz = zone.center.X, zone.center.Z
	local color = TIER_COLOR[kind]

	part(kind .. "Floor", Ground, Vector3.new(30, 0.3, 48), CFrame.new(cx, GROUND_TOP + 0.15, cz), RUBBER, Enum.Material.Rubber)
	border(kind .. "Trim", Ground, zone.center, 30, 48, color, 0.8, 0.36)

	local subtitle = `+{equipment.strengthPerRep} 💪 per rep`
	if equipment.requires > 0 then
		subtitle ..= ` · needs 💪{equipment.requires}`
	end
	signBoard(kind .. "Sign", Decor, onGround(cx - 14.5, cz), Vector3.xAxis, 22, 5.5, 5, zone.title, subtitle, color)
	pathTo("PathTo" .. kind, zone.center, 15, 24)

	for i, dz in STATION_Z do
		local m = newStation(kind, i)
		builders[kind](m, cx, cz + dz)
		m.Parent = LiftStations
	end

	-- Coach at the plaza-side corner, facing the plaza
	local coach = equipment.coach
	local feet = Vector3.new(cx + 12, GROUND_TOP + 0.3, cz + (cz >= 0 and -20 or 20))
	local rig, height = npc(coach.name, coach.look, feet, Vector3.zero)
	sign(rig.HumanoidRootPart, `{coach.name}\n"{coach.tip}"`, color, height / 2 + 2, 12, 60)
end

---------------------------------------------------------------------
-- Lift-off rings: a roped boxing ring (open on the plaza side) with three rivals each
-- (Config.RIVALS in order). A rival stands on their pad facing west; the challenger is
-- placed 7 studs west of the pad (LiftOffServer).
---------------------------------------------------------------------
local RING_Z = { 13, 0, -13 }
local EASY, HARD = rgb(80, 200, 90), rgb(230, 50, 50)
local CANVAS = rgb(92, 122, 178)
local ROPE_RED = rgb(210, 45, 45)
local RING_SIZE_X, RING_SIZE_Z = 30, 44

for r, ring in RIVAL_RINGS do
	local cx, cz = ring.center.X, ring.center.Z
	part("Ring" .. r .. "Floor", Ground, Vector3.new(RING_SIZE_X, 0.3, RING_SIZE_Z),
		CFrame.new(cx, GROUND_TOP + 0.15, cz), CANVAS, Enum.Material.Fabric)
	border("Ring" .. r .. "Apron", Ground, ring.center, RING_SIZE_X, RING_SIZE_Z, rgb(40, 40, 52), 1, 0.36)

	local ropes = model("Ring" .. r .. "Ropes", Decor)
	local hx, hz = RING_SIZE_X / 2 - 0.6, RING_SIZE_Z / 2 - 0.6
	for i, corner in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local base = onGround(cx + corner[1] * hx, cz + corner[2] * hz)
		pillar("CornerPost", ropes, 6, 1.2, base, i % 2 == 0 and rgb(40, 90, 200) or ROPE_RED, Enum.Material.SmoothPlastic)
		pillar("CornerCap", ropes, 0.5, 1.5, base + Vector3.new(0, 6, 0), rgb(240, 240, 240), Enum.Material.SmoothPlastic)
	end
	for _, h in { 2.2, 3.6, 5 } do
		local y = GROUND_TOP + h
		for _, s in { -1, 1 } do -- north and south sides
			part("Rope", ropes, Vector3.new(hx * 2, 0.35, 0.35), CFrame.new(cx, y, cz + s * hz), ROPE_RED)
		end
		part("Rope", ropes, Vector3.new(0.35, 0.35, hz * 2), CFrame.new(cx + hx, y, cz), ROPE_RED) -- east side
	end

	signBoard("Ring" .. r .. "Sign", Decor, onGround(cx + 17, cz), -Vector3.xAxis, 24, 5, 10.5,
		"🥊 " .. ring.title, "Beat rivals · win 💵 Cash", rgb(255, 110, 110))
	pathTo("PathToRing" .. r, ring.center, RING_SIZE_X / 2, RING_SIZE_Z / 2)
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
for _, x in { -11, 11 } do
	part("Pillar", Gate, Vector3.new(3, 16, 3), CFrame.new(x, GROUND_TOP + 8, -120), BRICK, Enum.Material.Brick)
	part("PillarCap", Gate, Vector3.new(3.8, 0.8, 3.8), CFrame.new(x, GROUND_TOP + 16.4, -120), STONE, Enum.Material.Slate)
end
part("Arch", Gate, Vector3.new(22, 2, 2.4), CFrame.new(0, GROUND_TOP + 15, -120), BRICK, Enum.Material.Brick)
local barrier = part("GateBarrier", Gate, Vector3.new(19, 13.5, 1),
	CFrame.new(0, GROUND_TOP + 6.75, -120), rgb(255, 50, 50), Enum.Material.ForceField)
barrier:SetAttribute("UnlocksGym", "StripMall")
barrier:SetAttribute("Cost", 2000)
sign(barrier, "🔒 Strip Mall Gym\n$2,000", rgb(255, 255, 255), 10, 16, 200)

---------------------------------------------------------------------
-- Fence: posts and rails (gap in the north for the gate), plus tall invisible walls
-- because a 5-stud fence is jumpable (a jump reaches ~7)
---------------------------------------------------------------------
local WALL_HEIGHT = 60
local function fenceRun(name, a, b)
	local m = model(name, Fence)
	local length = (b - a).Magnitude
	local dir = (b - a).Unit
	local mid = (a + b) / 2
	local look = CFrame.lookAt(onGround(mid.X, mid.Z), onGround(b.X, b.Z))
	for _, h in { 1.6, 3.6 } do
		part("Rail", m, Vector3.new(0.35, 0.6, length), look * CFrame.new(0, h, 0), WOOD, Enum.Material.WoodPlanks)
	end
	local posts = math.max(1, math.round(length / 8))
	for i = 0, posts do
		local p = a + dir * (length * i / posts)
		part("Post", m, Vector3.new(0.9, 5, 0.9), CFrame.new(p.X, GROUND_TOP + 2.5, p.Z), DARK_WOOD, Enum.Material.Wood)
		part("PostCap", m, Vector3.new(1.2, 0.3, 1.2), CFrame.new(p.X, GROUND_TOP + 5.15, p.Z), DARK_WOOD, Enum.Material.Wood)
	end
	local wall = part("Wall", m, Vector3.new(1, WALL_HEIGHT, length), look * CFrame.new(0, WALL_HEIGHT / 2, 0), WOOD)
	wall.Transparency = 1
	wall.CanQuery = false
	wall.CanTouch = false
end
fenceRun("FenceSouth", Vector3.new(-120, 0, 120), Vector3.new(120, 0, 120))
fenceRun("FenceEast", Vector3.new(120, 0, -120), Vector3.new(120, 0, 120))
fenceRun("FenceWest", Vector3.new(-120, 0, -120), Vector3.new(-120, 0, 120))
fenceRun("FenceNorthLeft", Vector3.new(-120, 0, -120), Vector3.new(-12.5, 0, -120))
fenceRun("FenceNorthRight", Vector3.new(12.5, 0, -120), Vector3.new(120, 0, -120))

---------------------------------------------------------------------
-- Plaza: fountain, benches, lamps and flower beds in the gaps between the paths
---------------------------------------------------------------------
local fountain = model("Fountain", Decor)
local basinTop = GROUND_TOP + 1.6
pillar("Basin", fountain, 1.4, 18, onGround(0, 0) + Vector3.new(0, 0.2, 0), CONCRETE, Enum.Material.Concrete)
for i = 1, 28 do
	local a = i / 28 * math.pi * 2
	local pos = Vector3.new(math.cos(a) * 8.6, basinTop + 0.45, math.sin(a) * 8.6)
	local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
	part("Rim", fountain, Vector3.new(1, 0.9, 2.1), CFrame.lookAt(pos, pos + tangent), CONCRETE, Enum.Material.Concrete)
end
local WATER = rgb(70, 150, 220)
local pool = disc("Water", fountain, 16.4, 0.2, Vector3.new(0, basinTop + 0.15, 0), WATER, Enum.Material.Glass)
pool.Transparency = 0.25
pillar("Pedestal", fountain, 3.5, 2.5, Vector3.new(0, basinTop, 0), CONCRETE, Enum.Material.Concrete)
pillar("Bowl", fountain, 0.7, 7, Vector3.new(0, basinTop + 3.5, 0), CONCRETE, Enum.Material.Concrete)
local bowlWater = disc("BowlWater", fountain, 6.2, 0.2, Vector3.new(0, basinTop + 4.25, 0), WATER, Enum.Material.Glass)
bowlWater.Transparency = 0.25
pillar("Spout", fountain, 1.6, 1, Vector3.new(0, basinTop + 4.2, 0), CONCRETE, Enum.Material.Concrete)
local nozzle = part("Nozzle", fountain, Vector3.one * 0.2, CFrame.new(0, basinTop + 5.9, 0), WATER)
nozzle.Transparency = 1
nozzle.CanCollide = false
nozzle.CanQuery = false
local spray = Instance.new("ParticleEmitter")
spray.Texture = "rbxasset://textures/particles/sparkles_main.dds"
spray.Color = ColorSequence.new(rgb(200, 235, 255))
spray.LightEmission = 0.4
spray.Size = NumberSequence.new(0.5, 0.15)
spray.Transparency = NumberSequence.new(0.2, 1)
spray.Lifetime = NumberRange.new(0.8, 1.2)
spray.Rate = 80
spray.Speed = NumberRange.new(10, 14)
spray.SpreadAngle = Vector2.new(12, 12)
spray.Acceleration = Vector3.new(0, -28, 0)
spray.Parent = nozzle

-- Angles (degrees, atan2(z, x)) halfway between the 8 paths leaving the plaza
local GAPS = { 20.6, 65.6, 114.4, 159.4, 200.6, 245.6, 294.4, 339.4 }
for i, deg in GAPS do
	local a = math.rad(deg)
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	parkBench(dir * 26, Vector3.zero)
	if i % 2 == 0 then
		trashCan(dir * 26 + dir:Cross(Vector3.yAxis) * 4.6)
	end
	lamp(dir * 31.5)
	flowerBed(onGround(dir.X * 41, dir.Z * 41), 4.5)
	-- A shade tree on each lawn, with bushes at its feet
	local lawn = dir * (i % 2 == 0 and 60 or 56)
	tree(onGround(lawn.X, lawn.Z), rng:NextNumber(1.05, 1.3))
	bush(onGround(lawn.X + 5, lawn.Z + 3), 1)
	bush(onGround(lawn.X - 4, lawn.Z - 4), 0.9)
end

-- Lamps and benches along the main north-south path
for _, z in { 45, 70, 95, -45, -70, -95 } do
	lamp(Vector3.new(-8.5, 0, z))
	lamp(Vector3.new(8.5, 0, z))
end
for _, z in { 57, 80 } do
	parkBench(Vector3.new(-11.5, 0, z), Vector3.new(0, 0, z))
	parkBench(Vector3.new(11.5, 0, z), Vector3.new(0, 0, z))
end

---------------------------------------------------------------------
-- Trees, bushes and rocks around the edge (kept clear of the six zones)
---------------------------------------------------------------------
local edgeTrees = {
	{ -105, -105 }, { 105, -105 }, { -105, 105 }, { 105, 105 },
	{ -40, 105 }, { 40, 105 }, { -40, -105 }, { 40, -105 },
	{ -75, 108 }, { 75, 108 }, { -75, -108 }, { 75, -108 },
	{ -108, 35 }, { 108, 35 }, { -108, -35 }, { 108, -35 },
	{ -111, 0 }, { 111, 0 },
}
for _, pos in edgeTrees do
	local x, z = pos[1], pos[2]
	tree(onGround(x, z), rng:NextNumber(0.95, 1.35))
	bush(onGround(x + rng:NextNumber(-5, 5), z + rng:NextNumber(-5, 5)), 1)
end
for _, pos in { { -30, 108 }, { 57, 110 }, { 28, -110 }, { -58, -110 }, { 100, 30 }, { -100, -36 } } do
	rock(onGround(pos[1], pos[2]), rng:NextNumber(0.9, 1.4))
end

---------------------------------------------------------------------
-- Forest outside the fence (leaves the road north of the gate clear)
---------------------------------------------------------------------
local planted = 0
while planted < 170 do
	local x, z = rng:NextNumber(-260, 260), rng:NextNumber(-260, 260)
	local insidePark = math.abs(x) < 128 and math.abs(z) < 128
	local onRoad = math.abs(x) < 20 and z < 0
	if not insidePark and not onRoad then
		tree(onGround(x, z), rng:NextNumber(1.1, 1.8), Surroundings)
		planted += 1
	end
end

---------------------------------------------------------------------
-- Leaderboard (placeholder) near spawn
---------------------------------------------------------------------
local board = part("LeaderboardBoard", Decor, Vector3.new(14, 8, 0.8), CFrame.new(25, GROUND_TOP + 7, 85), rgb(30, 30, 35))
part("LeaderboardTrim", Decor, Vector3.new(14.6, 8.6, 0.5), CFrame.new(25, GROUND_TOP + 7, 84.8), GOLD)
for _, dx in { -6, 6 } do
	part("LeaderboardPost", Decor, Vector3.new(0.8, 3.2, 0.8), CFrame.new(25 + dx, GROUND_TOP + 1.5, 84.8), IRON, Enum.Material.Metal)
end
local surface = Instance.new("SurfaceGui")
surface.Face = Enum.NormalId.Back -- faces the spawn (+Z)
surface.Parent = board
local title = Instance.new("TextLabel")
title.Size = UDim2.fromScale(1, 1)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.Text = "🏆 Top Lifters\n(coming soon)"
title.TextScaled = true
title.TextColor3 = GOLD
title.Parent = surface

---------------------------------------------------------------------
-- No grass blades poking through paths, floors and flower beds
---------------------------------------------------------------------
for _, f in { Paths, Ground } do
	for _, p in f:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			unGrass(p)
		end
	end
end
for _, p in Decor:GetDescendants() do
	if p.Name == "Edging" then
		unGrass(p)
	end
end

if recording then
	CHS:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

print("✅ Public Park built. Check Workspace.PublicPark")
return true -- ModuleScripts must return a value
