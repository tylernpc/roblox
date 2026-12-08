-- NotifyClient (LocalScript) -> StarterPlayer > StarterPlayerScripts
-- Shows server messages (Remotes.Notify) as banners.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Banner = require(script.Parent:WaitForChild("Banner"))

ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify").OnClientEvent:Connect(function(message)
	Banner.show(message)
end)
