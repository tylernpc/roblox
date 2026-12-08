-- LiftOffClient (LocalScript) -> StarterPlayer > StarterPlayerScripts
-- Lift-off UI: you-vs-rival bars, timer, LIFT button, result banner.
-- Clicks are only *reported*; the server keeps the real score (LiftOffScore attribute).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Format"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local clickEvent = remotes:WaitForChild("LiftOffClick")
local stateEvent = remotes:WaitForChild("LiftOffState")

local YELLOW = Color3.fromRGB(255, 196, 0)
local RED = Color3.fromRGB(230, 70, 70)
local GREEN = Color3.fromRGB(110, 230, 110)

---------------------------------------------------------------------
-- UI
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LiftOffUI"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function text(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	for k, v in props do
		label[k] = v
	end
	label.Parent = parent
	return label
end

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 108) -- below the HUD row and rival meter
panel.Size = UDim2.fromOffset(460, 150)
panel.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
panel.BackgroundTransparency = 0.2
panel.Parent = gui
corner(panel, 14)

local title = text(panel, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -110, 0, 34), TextXAlignment = Enum.TextXAlignment.Left })
local timerLabel = text(panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(90, 34), TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right })

local function bar(y, color, name)
	local nameLabel = text(panel, { Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(110, 28), Text = name, TextXAlignment = Enum.TextXAlignment.Left })
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(130, y)
	back.Size = UDim2.new(1, -144, 0, 28)
	back.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
	back.Parent = panel
	corner(back, 8)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = color
	fill.Parent = back
	corner(fill, 8)
	local count = text(back, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	return fill, count, nameLabel
end

local youFill, youCount = bar(56, YELLOW, "You")
local rivalFill, rivalCount, rivalNameLabel = bar(98, RED, "Rival")

local BUTTON_SIZE = UDim2.fromOffset(220, 90)
local liftButton = Instance.new("TextButton")
liftButton.AnchorPoint = Vector2.new(0.5, 1)
liftButton.Position = UDim2.new(0.5, 0, 1, -40)
liftButton.Size = BUTTON_SIZE
liftButton.BackgroundColor3 = RED
liftButton.Font = Enum.Font.FredokaOne
liftButton.Text = "LIFT!"
liftButton.TextScaled = true
liftButton.TextColor3 = Color3.new(1, 1, 1)
liftButton.Parent = gui
corner(liftButton, 16)

-- Result banner lives in its own always-on gui so it outlives the match UI
local bannerGui = Instance.new("ScreenGui")
bannerGui.Name = "LiftOffBanner"
bannerGui.ResetOnSpawn = false
bannerGui.Parent = player.PlayerGui

local function showBanner(message, color)
	local banner = text(bannerGui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.35),
		Size = UDim2.fromOffset(600, 90),
		Text = message,
		TextColor3 = color,
		TextStrokeTransparency = 0,
	})
	task.delay(1.8, function()
		local tween = TweenService:Create(banner, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween:Play()
		tween.Completed:Connect(function()
			banner:Destroy()
		end)
	end)
end

---------------------------------------------------------------------
-- Match state
---------------------------------------------------------------------
local match = nil -- { rival, target, endsAt }
local lastClick = 0

local function myPower()
	local stats = player:FindFirstChild("leaderstats")
	local strength = stats and stats:FindFirstChild("Strength")
	return Config.liftPower(strength and strength.Value or 0)
end

local function showPopup(amount)
	local popup = text(gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5 + (math.random() - 0.5) * 0.15, 0, 1, -150),
		Size = UDim2.fromOffset(160, 50),
		Text = "+" .. Format.oneDecimal(amount),
		TextColor3 = YELLOW,
	})
	local tween = TweenService:Create(popup, TweenInfo.new(0.6), {
		Position = popup.Position - UDim2.fromOffset(0, 80),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		popup:Destroy()
	end)
end

local function doClick()
	if not match then
		return
	end
	local now = os.clock()
	if now - lastClick < Config.LIFTOFF_CLICK_COOLDOWN then
		return
	end
	lastClick = now
	clickEvent:FireServer()

	liftButton.Size = UDim2.fromOffset(200, 80)
	TweenService:Create(liftButton, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Size = BUTTON_SIZE }):Play()
	showPopup(myPower())
end

RunService.RenderStepped:Connect(function()
	if not match then
		return
	end
	local remaining = math.max(0, match.endsAt - workspace:GetServerTimeNow())
	local rivalScore = match.target * (1 - remaining / Config.LIFTOFF_DURATION)
	local myScore = player:GetAttribute("LiftOffScore") or 0

	timerLabel.Text = string.format("%.1fs", remaining)
	youFill.Size = UDim2.fromScale(math.clamp(myScore / match.target, 0, 1), 1)
	rivalFill.Size = UDim2.fromScale(math.clamp(rivalScore / match.target, 0, 1), 1)
	youCount.Text = `{math.floor(myScore)} / {match.target}`
	rivalCount.Text = `{math.floor(rivalScore)} / {match.target}`
end)

stateEvent.OnClientEvent:Connect(function(msg)
	if msg.status == "started" then
		match = { rival = msg.rival, target = msg.target, endsAt = msg.endsAt }
		title.Text = `vs {msg.rival} · {Format.cash(msg.reward)}`
		rivalNameLabel.Text = msg.rival
		gui.Enabled = true
		showBanner("LIFT-OFF! Click fast!", YELLOW)
	elseif msg.status == "ended" then
		match = nil
		gui.Enabled = false
		if msg.won then
			showBanner(`YOU BEAT {string.upper(msg.rival)}! +{Format.cash(msg.reward)}`, GREEN)
		else
			showBanner(`{msg.rival} wins. Lift more and come back!`, RED)
		end
	elseif msg.status == "cooldown" then
		showBanner(`{msg.rival} needs a breather: {msg.seconds}s`, Color3.new(1, 1, 1))
	end
end)

---------------------------------------------------------------------
-- Input
---------------------------------------------------------------------
liftButton.Activated:Connect(doClick)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 then
		doClick()
	end
end)
