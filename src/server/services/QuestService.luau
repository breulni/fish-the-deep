-- Story quests and hunts: listens to the bus, adds them to the profile and pays claims.
local Server = script.Parent.Parent
local Bus = require(Server.Bus)
local Profiles = require(Server.Profiles)
local Quests = require(Server.logic.Quests)
local Router = require(Server.Router)

local QuestService = {}

local random = Random.new()
local function roll(): number
	return random:NextNumber()
end

local function track(event: string, apply: (any, any) -> boolean)
	Bus.on(event, function(player, info)
		local data = Profiles.get(player)
		if data and apply(data, info) then
			Profiles.changed(player)
		end
	end)
end

function QuestService.start()
	Profiles.addView("questsView", Quests.view)
	track("loaded", function(data)
		return Quests.ensure(data, roll)
	end)
	track("catch", function(data, info)
		return Quests.onCatch(data, info.fish, info.zoneId)
	end)
	track("sell", function(data, info)
		return Quests.onSell(data, info.count, info.coins)
	end)
	Router.on("claimQuest", function(player, payload)
		local data = Profiles.get(player)
		if not data then
			return false, "Still loading, one moment."
		end
		local ok, result = Quests.claim(data, payload.slot, roll)
		if ok then
			Profiles.changed(player)
			if result.level then
				Bus.fire("level", player, { level = result.level })
			end
		end
		return ok, result
	end)
	Router.on("swapQuest", function(player, payload)
		local data = Profiles.get(player)
		if not data then
			return false, "Still loading, one moment."
		end
		local ok, message = Quests.swap(data, payload.slot, os.time(), roll)
		if ok then
			Profiles.changed(player)
		end
		return ok, message
	end)
end

return QuestService
