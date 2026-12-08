-- HudClient (LocalScript) -> StarterPlayer > StarterPlayerScripts
-- Always-visible Strength, Lift Power and Cash counters at the top of the screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))

local player = Players.LocalPlayer

local hud = Instance.new("ScreenGui")
hud.Name = "StatsHUD"
hud.ResetOnSpawn = false
hud.Parent = player:WaitForChild("PlayerGui")

local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 0)
row.Position = UDim2.new(0.5, 0, 0, 10)
row.Size = UDim2.fromOffset(660, 50)
row.BackgroundTransparency = 1
row.Parent = hud

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 12)
layout.Parent = row

local function makeLabel(color)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(210, 50)
	label.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	label.BackgroundTransparency = 0.3
	label.Font = Enum.Font.FredokaOne
	label.Text = "Loading..."
	label.TextScaled = true
	label.TextColor3 = color
	label.Parent = row

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label
	return label
end

local strengthLabel = makeLabel(Color3.fromRGB(255, 196, 0))
local powerLabel = makeLabel(Color3.fromRGB(120, 200, 255))
local cashLabel = makeLabel(Color3.fromRGB(110, 230, 110))

-- leaderstats only appears once the server has loaded our saved data
local stats = player:WaitForChild("leaderstats")

local function bind(valueName, label, format)
	local value = stats:WaitForChild(valueName)
	local function update()
		label.Text = format(value.Value)
	end
	value.Changed:Connect(update)
	update()
end

task.spawn(bind, "Strength", strengthLabel, function(v)
	return "💪 " .. Format.commas(v)
end)
-- Lift Power is derived from Strength: what one lift-off click is worth
task.spawn(bind, "Strength", powerLabel, function(v)
	return "⚡ x" .. Format.oneDecimal(Config.liftPower(v))
end)
task.spawn(bind, "Cash", cashLabel, function(v)
	return "💵 " .. Format.cash(v)
end)
