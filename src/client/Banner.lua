-- Banner (ModuleScript) -> StarterPlayer > StarterPlayerScripts
-- Big centered message that fades out, e.g. "YOU BEAT BIG RICK! +$25".

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.Name = "Banners"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local current = nil

local Banner = {}

function Banner.show(message, color)
	if current then
		current:Destroy() -- newest message wins
	end
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.35)
	label.Size = UDim2.fromOffset(600, 90)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = message
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	current = label

	task.delay(1.8, function()
		if label.Parent == nil then
			return
		end
		local tween = TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween:Play()
		tween.Completed:Connect(function()
			label:Destroy()
		end)
	end)
end

return Banner
