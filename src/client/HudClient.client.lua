-- HudClient (LocalScript) -> StarterPlayer > StarterPlayerScripts
-- Always-visible Strength and Cash counters, plus a meter showing how close you are
-- to being strong enough for the next rival.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))

local player = Players.LocalPlayer

local YELLOW = Color3.fromRGB(255, 196, 0)
local GREEN = Color3.fromRGB(110, 230, 110)

local hud = Instance.new("ScreenGui")
hud.Name = "StatsHUD"
hud.ResetOnSpawn = false
hud.Parent = player:WaitForChild("PlayerGui")

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 0)
row.Position = UDim2.new(0.5, 0, 0, 10)
row.Size = UDim2.fromOffset(532, 50)
row.BackgroundTransparency = 1
row.Parent = hud

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 12)
layout.Parent = row

local function makeLabel(color)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(260, 50)
	label.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	label.BackgroundTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.Text = "Loading..."
	label.TextScaled = true
	label.TextColor3 = color
	label.Parent = row
	corner(label, 12)
	return label
end

local strengthLabel = makeLabel(YELLOW)
local cashLabel = makeLabel(GREEN)

---------------------------------------------------------------------
-- Next-rival meter
---------------------------------------------------------------------
local meter = Instance.new("Frame")
meter.AnchorPoint = Vector2.new(0.5, 0)
meter.Position = UDim2.new(0.5, 0, 0, 66)
meter.Size = UDim2.fromOffset(532, 30)
meter.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
meter.BackgroundTransparency = 0.3
meter.Parent = hud
corner(meter, 10)

local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = YELLOW
fill.BackgroundTransparency = 0.25
fill.Parent = meter
corner(fill, 10)

local meterText = Instance.new("TextLabel")
meterText.Size = UDim2.new(1, -16, 1, -6)
meterText.Position = UDim2.fromOffset(8, 3)
meterText.BackgroundTransparency = 1
meterText.Font = Enum.Font.FredokaOne
meterText.TextScaled = true
meterText.TextColor3 = Color3.new(1, 1, 1)
meterText.TextStrokeTransparency = 0.3
meterText.ZIndex = 2
meterText.Parent = meter

local function updateMeter(strength)
	-- First rival you aren't strong enough for yet; the bar fills from the previous milestone
	local previous = 0
	for _, rival in Config.RIVALS do
		local needed = Config.recommendedStrength(rival)
		if strength < needed then
			local progress = (strength - previous) / (needed - previous)
			TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(progress, 1) }):Play()
			fill.BackgroundColor3 = YELLOW
			meterText.Text = `Next: {rival.name} · {Format.commas(strength)} / {Format.commas(needed)} 💪`
			return
		end
		previous = needed
	end
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = GREEN
	meterText.Text = "Strong enough for every rival here! 🏆"
end

---------------------------------------------------------------------
-- Bind to leaderstats (only appears once the server has loaded our saved data)
---------------------------------------------------------------------
local stats = player:WaitForChild("leaderstats")

local function bind(valueName, onChange)
	local value = stats:WaitForChild(valueName)
	value.Changed:Connect(onChange)
	onChange(value.Value)
end

task.spawn(bind, "Strength", function(v)
	strengthLabel.Text = "💪 " .. Format.commas(v)
	updateMeter(v)
end)
task.spawn(bind, "Cash", function(v)
	cashLabel.Text = "💵 " .. Format.cash(v)
end)
