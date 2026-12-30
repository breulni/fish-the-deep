-- Creates the remotes and offers one way to push data to clients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local request = Instance.new("RemoteFunction")
request.Name = "Request"
request.Parent = folder
local push = Instance.new("RemoteEvent")
push.Name = "Push"
push.Parent = folder
folder.Parent = ReplicatedStorage

local Net = { request = request }

function Net.push(player: Player, channel: string, data: any)
	if player.Parent then
		push:FireClient(player, channel, data)
	end
end

function Net.broadcast(channel: string, data: any)
	push:FireAllClients(channel, data)
end

return Net
