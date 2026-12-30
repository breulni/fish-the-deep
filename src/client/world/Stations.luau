-- Proximity prompts in the world: they open a screen or send one action (diving bells).
local ProximityPromptService = game:GetService("ProximityPromptService")
local Client = script.Parent.Parent
local Api = require(Client.Api)
local Store = require(Client.Store)

local Stations = {}

function Stations.start()
	local pending = false
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local screen = prompt:GetAttribute("Screen")
		local action = prompt:GetAttribute("Action")
		if type(screen) == "string" then
			Store.set("screen", screen)
		elseif type(action) == "string" and not pending then
			pending = true
			Api.try(action)
			pending = false
		end
	end)

	-- Prompts would sit on top of an open screen, and a stray tap would interrupt a fight.
	local function update()
		local fishing = Store.get("fishing")
		local fighting = fishing ~= nil and (fishing.phase == "reel" or fishing.phase == "landing")
		ProximityPromptService.Enabled = Store.get("screen") == nil and not fighting
	end
	Store.on("screen", update)
	Store.on("fishing", update)
	update()
end

return Stations
