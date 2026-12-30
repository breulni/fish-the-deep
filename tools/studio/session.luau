-- Plays a first session as a new player, through the same client code a person uses. Run on the Client in a playtest:
-- paste into execute_luau, change MINUTES. Returns a timeline of every goal that was reached.
local MINUTES = 14
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Gear = require(Shared.config.Gear)
local dev = game:GetService("ReplicatedStorage"):WaitForChild("DevClient")
local started, log = os.clock(), {}
local function note(text)
	table.insert(log, string.format("%5.1f  %s", (os.clock() - started) / 60, text))
end
local function profile()
	return dev:Invoke("get", "profile")
end
local function request(action, payload)
	return dev:Invoke("request", action, payload or {})[1]
end
local function buyNext(list, owned, action)
	local best
	for id, def in list do
		if def.price and def.price > 0 and not owned[id] and (not best or def.price < best.price) then
			best = { id = id, price = def.price }
		end
	end
	if best and profile().coins >= best.price and request(action, { id = best.id }) then
		note("bought " .. best.id .. ", level " .. profile().level)
		return best.id
	end
	return nil
end
local caught, sold = 0, 0
while os.clock() - started < MINUTES * 60 do
	local result = dev:Invoke("fish", 1, 45)
	caught += result.landed
	if caught == 1 and result.landed == 1 then
		note("first fish: " .. result.log[1])
	end
	for _, slot in { "story", 1, 2, 3 } do
		local view = profile().questsView
		local quest = if slot == "story" then view.story else view.hunts[slot]
		if quest and quest.done and request("claimQuest", { slot = slot }) then
			note("quest: " .. quest.text)
		end
	end
	if #profile().fish >= 5 then
		local before = profile().coins
		if request("sell") then
			sold += 1
			if sold == 1 then
				note("first sale, +" .. profile().coins - before)
			end
		end
		local rod = buyNext(Gear.rods, profile().rods, "buyRod")
		if rod then
			request("equip", { kind = "rod", id = rod })
		end
		buyNext(Gear.boats, profile().boats, "buyBoat")
		if not profile().zones.CoralReef and request("unlockZone", { id = "CoralReef" }) then
			note("Coral Reef open, level " .. profile().level)
			request("travel", { zoneId = "CoralReef" })
			task.wait(3)
			-- the market there is a short walk from the arrival
			local character = Players.LocalPlayer.Character
			note("arrived at " .. tostring(character and character:GetPivot().Position))
		end
	end
end
local final = profile()
note(
	`end: level {final.level}, {final.coins} coins, {caught} caught, {sold} sales, bag {#final.fish}, rod {final.rod}`
)
return table.concat(log, "\n")
