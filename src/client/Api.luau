-- The only way the client talks to the server. It sends intentions, never amounts or outcomes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Store = require(script.Parent.Store)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestRemote = remotes:WaitForChild("Request") :: RemoteFunction

local Api = {}
Api.push = remotes:WaitForChild("Push") :: RemoteEvent

-- Returns ok and a result, or false and a short English message for the player.
function Api.request(action: string, payload: { [string]: any }?): (boolean, any)
	local success, ok, result = pcall(function()
		return requestRemote:InvokeServer(action, payload or {})
	end)
	if not success then
		return false, "No connection, try again."
	end
	return ok, result
end

-- Same, but shows the message as a toast when the server says no.
function Api.try(action: string, payload: { [string]: any }?): (boolean, any)
	local ok, result = Api.request(action, payload)
	if not ok and type(result) == "string" then
		Store.toast(result, "bad")
	end
	return ok, result
end

return Api
