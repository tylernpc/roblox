-- PromptsClient (LocalScript) -> StarterPlayer > StarterPlayerScripts
-- Hides every ProximityPrompt while the player is busy (benching or in a lift-off), and makes
-- keyboard players press the key: a stray mouse click on a prompt shouldn't start anything.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local function update()
	local busy = player:GetAttribute("Benching") or player:GetAttribute("InLiftOff")
	ProximityPromptService.Enabled = not busy
end
player:GetAttributeChangedSignal("Benching"):Connect(update)
player:GetAttributeChangedSignal("InLiftOff"):Connect(update)
update()

-- Touch devices keep tap-to-activate: it's their only way to trigger a prompt
if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
	ProximityPromptService.PromptShown:Connect(function(prompt)
		prompt.ClickablePrompt = false
	end)
end
