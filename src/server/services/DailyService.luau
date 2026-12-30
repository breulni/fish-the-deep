-- The daily gift and the daily quest.
local Players = game:GetService("Players")
local Server = script.Parent.Parent
local Bus = require(Server.Bus)
local Daily = require(Server.logic.Daily)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)

local DailyService = {}

local CHECK_SECONDS = 5

local function track(event: string, apply: (any, any) -> boolean)
	Bus.on(event, function(player, info)
		local data = Profiles.get(player)
		if data and apply(data, info) then
			Profiles.changed(player)
		end
	end)
end

local function claim(action: string, run: (any, number) -> (boolean, any))
	Router.on(action, function(player)
		local data = Profiles.get(player)
		if not data then
			return false, "Still loading, one moment."
		end
		local ok, result = run(data, os.time())
		if ok then
			Profiles.changed(player)
			if result.level then
				Bus.fire("level", player, { level = result.level })
			end
		end
		return ok, result
	end)
end

function DailyService.start()
	Profiles.addView("dailyView", function(data)
		return Daily.view(data, os.time())
	end)
	Profiles.addView("dailyQuestView", function(data)
		return Daily.questView(data, os.time())
	end)
	track("loaded", function(data)
		return Daily.roll(data, os.time())
	end)
	track("catch", function(data, info)
		return Daily.onCatch(data, info.fish, os.time())
	end)
	track("sell", function(data, info)
		return Daily.onSell(data, info.count, info.coins, os.time())
	end)
	claim("claimDaily", Daily.claim)
	claim("claimDailyQuest", Daily.claimQuest)
	-- Players who stay online over midnight get the new quest and gift without doing anything.
	task.spawn(function()
		local day = Daily.dayNumber(os.time())
		while true do
			task.wait(CHECK_SECONDS)
			local today = Daily.dayNumber(os.time())
			if today ~= day then
				day = today
				for _, player in Players:GetPlayers() do
					local data = Profiles.get(player)
					if data then
						Daily.roll(data, os.time())
						Profiles.changed(player)
					end
				end
			end
		end
	end)
end

return DailyService
