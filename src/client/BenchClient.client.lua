-- BenchClient (LocalScript) -> StarterPlayer > StarterPlayerScripts
-- Client = input + UI + feedback. It only *asks* the server for reps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local liftEvent = remotes:WaitForChild("Lift")
local stopEvent = remotes:WaitForChild("StopBench")

---------------------------------------------------------------------
-- UI (built in code for now; swap for a designed UI later)
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BenchUI"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local BUTTON_SIZE = UDim2.fromOffset(220, 90)

local liftButton = Instance.new("TextButton")
liftButton.Name = "LiftButton"
liftButton.AnchorPoint = Vector2.new(0.5, 1)
liftButton.Position = UDim2.new(0.5, 0, 1, -40)
liftButton.Size = BUTTON_SIZE
liftButton.BackgroundColor3 = Color3.fromRGB(255, 196, 0)
liftButton.Font = Enum.Font.FredokaOne
liftButton.Text = "LIFT!"
liftButton.TextScaled = true
liftButton.TextColor3 = Color3.fromRGB(30, 30, 30)
liftButton.Parent = gui

local liftCorner = Instance.new("UICorner")
liftCorner.CornerRadius = UDim.new(0, 16)
liftCorner.Parent = liftButton

local stopButton = Instance.new("TextButton")
stopButton.Name = "StopButton"
stopButton.AnchorPoint = Vector2.new(0, 1)
stopButton.Position = UDim2.new(0.5, 125, 1, -40)
stopButton.Size = UDim2.fromOffset(110, 40)
stopButton.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
stopButton.Font = Enum.Font.FredokaOne
stopButton.Text = "Get up"
stopButton.TextScaled = true
stopButton.TextColor3 = Color3.fromRGB(255, 255, 255)
stopButton.Parent = gui

local stopCorner = Instance.new("UICorner")
stopCorner.CornerRadius = UDim.new(0, 12)
stopCorner.Parent = stopButton

---------------------------------------------------------------------
-- HUD: always-visible Strength counter (top of screen)
---------------------------------------------------------------------
local hud = Instance.new("ScreenGui")
hud.Name = "StatsHUD"
hud.ResetOnSpawn = false
hud.Parent = player.PlayerGui

local strengthLabel = Instance.new("TextLabel")
strengthLabel.AnchorPoint = Vector2.new(0.5, 0)
strengthLabel.Position = UDim2.new(0.5, 0, 0, 10)
strengthLabel.Size = UDim2.fromOffset(260, 50)
strengthLabel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
strengthLabel.BackgroundTransparency = 0.3
strengthLabel.Font = Enum.Font.FredokaOne
strengthLabel.Text = "Loading data..."
strengthLabel.TextScaled = true
strengthLabel.TextColor3 = Color3.fromRGB(255, 196, 0)
strengthLabel.Parent = hud

local hudCorner = Instance.new("UICorner")
hudCorner.CornerRadius = UDim.new(0, 12)
hudCorner.Parent = strengthLabel

-- leaderstats only appears once the server has loaded our saved data
task.spawn(function()
	local strength = player:WaitForChild("leaderstats"):WaitForChild("Strength")
	local function update()
		strengthLabel.Text = "💪 Strength: " .. strength.Value
	end
	strength.Changed:Connect(update)
	update()
end)

---------------------------------------------------------------------
-- Rep logic
---------------------------------------------------------------------
local lastRep = 0

local function showPopup()
	local popup = Instance.new("TextLabel")
	popup.BackgroundTransparency = 1
	popup.AnchorPoint = Vector2.new(0.5, 1)
	popup.Position = UDim2.new(0.5 + (math.random() - 0.5) * 0.15, 0, 1, -150)
	popup.Size = UDim2.fromOffset(160, 50)
	popup.Font = Enum.Font.FredokaOne
	popup.Text = "+" .. Config.STRENGTH_PER_REP .. " 💪"
	popup.TextScaled = true
	popup.TextColor3 = Color3.fromRGB(255, 255, 255)
	popup.TextStrokeTransparency = 0.3
	popup.Parent = gui

	local tween = TweenService:Create(popup, TweenInfo.new(0.8), {
		Position = popup.Position - UDim2.fromOffset(0, 80),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		popup:Destroy()
	end)
end

local function doRep()
	if not player:GetAttribute("Benching") then
		return
	end

	-- Match the server cooldown so we don't spam requests it will reject
	local now = os.clock()
	if now - lastRep < Config.REP_COOLDOWN then
		return
	end
	lastRep = now

	liftEvent:FireServer()

	-- Feedback: button "pop" + floating +1
	liftButton.Size = UDim2.fromOffset(200, 80)
	TweenService:Create(liftButton, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Size = BUTTON_SIZE }):Play()
	showPopup()
end

---------------------------------------------------------------------
-- Input
---------------------------------------------------------------------
liftButton.Activated:Connect(doRep)

stopButton.Activated:Connect(function()
	stopEvent:FireServer()
end)

-- Space or click anywhere also lifts while benching
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 then
		doRep()
	end
end)

-- Show the UI only while benching
player:GetAttributeChangedSignal("Benching"):Connect(function()
	gui.Enabled = player:GetAttribute("Benching") == true
end)
