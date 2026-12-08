-- NpcServer (Script) -> ServerScriptService
-- Plays Roblox's default R15 idle animation on every Model tagged "NPC".
-- Played on the server so every client sees it.

local CollectionService = game:GetService("CollectionService")

local IDLE_ANIMATION = "rbxassetid://507766388" -- Roblox's stock R15 idle

local idle = Instance.new("Animation")
idle.AnimationId = IDLE_ANIMATION

local function animate(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local track = animator:LoadAnimation(idle)
	track.Looped = true
	track:Play()
	track:AdjustSpeed(0.8 + math.random() * 0.4) -- so a row of NPCs doesn't move in lockstep
end

CollectionService:GetInstanceAddedSignal("NPC"):Connect(animate)
for _, model in CollectionService:GetTagged("NPC") do
	task.spawn(animate, model)
end
