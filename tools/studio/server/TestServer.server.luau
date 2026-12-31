-- Studio multiplayer test, server half: drives real clients through shared scenarios and checks the server state.
-- Started by StudioTestService:ExecuteMultiplayerTestAsync(n, "coop" | "stress"); does nothing in a normal playtest.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")
local ok, args = pcall(function()
	return StudioTestService:GetTestArgs()
end)
if not ok or (args ~= "coop" and args ~= "stress") then
	return
end

local channel = Instance.new("RemoteFunction")
channel.Name = "TestChannel"
channel.Parent = ReplicatedStorage
local Server = ServerScriptService:WaitForChild("Server")
local FishingService = require(Server.services.FishingService)
local Profiles = require(Server.Profiles)
local TravelService = require(Server.services.TravelService)
local Zones = require(ReplicatedStorage.Shared.config.Zones)

local lines, failures, serverErrors = {}, 0, {}
game:GetService("LogService").MessageOut:Connect(function(message, kind)
	local ours = string.find(message, "[Router]", 1, true) or string.find(message, "[Main]", 1, true)
	if kind == Enum.MessageType.MessageError or ours then
		table.insert(serverErrors, message)
	end
end)
local function check(name: string, condition: any, detail: any?)
	if not condition then
		failures += 1
	end
	local note = if detail ~= nil then "  [" .. tostring(detail) .. "]" else ""
	table.insert(lines, (if condition then "ok    " else "FAIL  ") .. name .. note)
end
local function request(player: Player, action: any, payload: any?)
	return channel:InvokeClient(player, "request", action, payload)
end
local function report(player: Player)
	return channel:InvokeClient(player, "report")
end
local function waitUntil(seconds: number, condition: () -> any): boolean
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		if condition() then
			return true
		end
		task.wait(0.1)
	end
	return condition() and true or false
end
local function ready(count: number): boolean
	return waitUntil(60, function()
		local loaded = 0
		for _, player in Players:GetPlayers() do
			if Profiles.get(player) and player.Character and player.Character.PrimaryPart then
				loaded += 1
			end
		end
		return loaded >= count
	end)
end
local function unlock(player: Player)
	local data = Profiles.get(player)
	for _, zoneId in Zones.ORDER do
		data.zones[zoneId] = true
	end
	data.boats.Skiff, data.boat, data.level, data.coins = true, "Skiff", 40, 100000
	Profiles.changed(player)
end
local function boatOf(player: Player): Model?
	for _, boat in CollectionService:GetTagged("Boat") do
		if boat:GetAttribute("OwnerId") == player.UserId then
			return boat :: Model
		end
	end
	return nil
end
local function seatsOf(boat: Model)
	local seats = {}
	for _, item in boat:GetDescendants() do
		if item:IsA("Seat") or item:IsA("VehicleSeat") then
			table.insert(seats, item)
		end
	end
	return seats
end
local function sit(player: Player, seat: any): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		seat:Sit(humanoid)
	end
	return waitUntil(5, function()
		return seat.Occupant == humanoid
	end)
end

local function forgeries(player: Player)
	local data = Profiles.get(player)
	local coins, fish, level = data.coins, #data.fish, data.level
	local nan = 0 / 0
	local bad = {
		{ "sell", { ids = { "x", nan, -1, 999999 } } },
		{ "sell", { ids = "all" } },
		{ "keep", { id = nan, keep = true } },
		{ "reel", { steps = 10, toggles = {} } },
		{ "monster", { steps = 900, presses = {} } },
		{ "monster", { cut = true } },
		{ "cast", { target = Vector3.new(nan, nan, nan) } },
		{ "cast", { target = Vector3.new(0, 0, -3000) } },
		{ "cast", { target = "water" } },
		{ "buyRod", { id = "Abyss Crown" } },
		{ "buyRod", { id = { "Coral" } } },
		{ "buyBait", { id = "Radiant" } },
		{ "buyBoat", { id = "Speedboat" } },
		{ "unlockZone", { id = "CrystalAbyss" } },
		{ "equip", { kind = "title", id = "VIP" } },
		{ "equip", { kind = "receipts", id = 1 } },
		{ "claimPage", { zoneId = "SunnyShallows" } },
		{ "travel", { zoneId = "CrystalAbyss" } },
		{ "dive", {} },
		{ "claimQuest", { slot = "story" } },
		{ "claimQuest", { slot = nan } },
		{ "claimDailyQuest", {} },
		{ "claimTournament", {} },
		{ "aquariumPlace", { id = 1, slot = 1 } },
		{ "aquariumPlace", { id = nan, slot = nan } },
		{ "aquariumTake", { slot = 99 } },
		{ "aquariumTheme", { id = "Palace" } },
		{ "aquariumBuyTheme", { id = nan } },
		{ "buyWithCoins", { key = "GrandAquarium" } },
		{ "buyWithCoins", { key = "LuckyLarge" } },
		{ "equipSkin", { kind = "rod", id = "Starlight" } },
		{ "equipSkin", { kind = "wake", id = "GoldDust" } },
		{ "equipSkin", { kind = "receipts", id = "" } },
		{ "equipSkin", { kind = nan, id = nan } },
		{ "buyWithCoins", { key = "WyrmCrown" } },
		{ "buyWithCoins", { key = nan } },
		{ "devPurchase", { key = "nothing" } },
		{ "give", { coins = 1e9 } },
		{ nan, {} },
	}
	for index, item in bad do
		local accepted = request(player, item[1], item[2])
		check(`forged {tostring(item[1])} #{index} refused`, not accepted)
		task.wait(0.12)
	end
	data = Profiles.get(player)
	check(
		"forgeries changed nothing",
		data.coins == coins and #data.fish == fish and data.level == level,
		data.coins
	)
	local limited = channel:InvokeClient(player, "flood")
	check("flood is limited", limited > 0, limited)
	task.wait(2.5)
end

-- The next bite of this player is a sea monster.
local function lureMonster(player: Player): boolean
	local data = Profiles.get(player)
	data.monsters.met, data.monsters.since = 1, 1000
	channel:InvokeClient(player, "cast")
	return waitUntil(30, function()
		return FishingService.phase(player) == "monster"
	end)
end

-- What one player wears has to be seen by the others, and only what they really own.
local function skins(a: Player, b: Player)
	local data = Profiles.get(a)
	local before = data.coins
	check("a buys a rod skin", request(a, "buyWithCoins", { key = "SeaMint" }))
	check("a buys a bobber", request(a, "buyWithCoins", { key = "RubberDuck" }))
	check("a buys a wake", request(a, "buyWithCoins", { key = "SoftBubbles" }))
	check("a paid once", before - data.coins == 900 + 2000 + 1500, before - data.coins)
	check("buying twice is refused", not request(a, "buyWithCoins", { key = "SeaMint" }))
	check("b cannot wear what a bought", not request(b, "equipSkin", { kind = "rod", id = "SeaMint" }))
	check("a casts", channel:InvokeClient(a, "cast"))
	task.wait(1.5)
	local seen = channel:InvokeClient(b, "looks", a.UserId)
	check("b sees the rod skin of a", seen.rod == "SeaMint", seen.rod)
	check("b sees the bobber of a", seen.bobber == "RubberDuck", seen.bobber)
	data.stats.catches = math.max(data.stats.catches, 100)
	Profiles.changed(a)
	task.wait(0.3)
	check("an earned skin arrives by itself", data.skins.boat.TrustyHull == true)
	check("a wears it", request(a, "equipSkin", { kind = "boat", id = "TrustyHull" }))
	check(
		"a is done fishing",
		waitUntil(40, function()
			return FishingService.phase(a) == nil
		end)
	)
end

local function monsters(a: Player, b: Player, c: Player)
	-- One fights honestly, one sends made-up fights, one watches.
	local before = Profiles.get(a).coins
	local coins, xp = Profiles.get(b).coins, Profiles.get(b).xp
	check("a gets a monster", lureMonster(a))
	check("b gets a monster at the same time", lureMonster(b))
	task.wait(1.5)
	check("c sees both monsters", report(c).monsters == 2, report(c).monsters)
	check("b cannot fish while fighting", not request(b, "cast", { target = Vector3.new(0, 0, 0) }))
	task.wait(3)
	check("too late to cut the line", not request(b, "monster", { cut = true }))
	local presses = {}
	for step = 151, 900, 2 do
		table.insert(presses, step * 4 + 3)
	end
	local _, answer = request(b, "monster", { steps = 900, presses = presses })
	check("a made-up win is a loss", type(answer) == "table" and answer.won == false)
	task.wait(3)
	local data = Profiles.get(b)
	check(
		"the made-up win pays nothing",
		data.coins == coins and data.xp == xp and next(data.monsters.wins) == nil
	)
	check("no second answer", not request(b, "monster", { steps = 900, presses = presses }))
	check(
		"a wins the honest fight",
		waitUntil(80, function()
			return next(Profiles.get(a).monsters.wins) ~= nil
		end)
	)
	check("a is paid", Profiles.get(a).coins >= before + 350, Profiles.get(a).coins - before)
	task.wait(5)
	check("the monsters are gone for c", report(c).monsters == 0, report(c).monsters)
end

local function coop()
	check("three players loaded", ready(3))
	task.wait(3)
	local list = Players:GetPlayers()
	local a, b, c = list[1], list[2], list[3]
	forgeries(a)

	-- Fishing at the same time
	for _, player in { a, b } do
		channel:InvokeClient(player, "fishing", true)
	end
	check(
		"a and b both land three fish",
		waitUntil(120, function()
			return Profiles.get(a).stats.catches >= 3 and Profiles.get(b).stats.catches >= 3
		end),
		`{Profiles.get(a).stats.catches} and {Profiles.get(b).stats.catches}`
	)
	for _, player in { a, b } do
		channel:InvokeClient(player, "fishing", false)
	end
	check("fish belong to the angler", Profiles.get(c).stats.catches == 0)
	local seen = report(c)
	check("c sees the others cast", seen.casts > 0, seen.casts)
	waitUntil(60, function()
		return not FishingService.phase(a) and not FishingService.phase(b)
	end)

	-- Announcement of a rare catch reaches everybody
	require(Server.Net).broadcast(
		"announce",
		{ text = "Test caught a big one!", color = Color3.new(1, 1, 0) }
	)
	task.wait(0.5)
	check("everybody hears the announcement", report(b).announces > 0 and report(c).announces > 0)

	monsters(a, b, c)

	-- Shared event
	local state = ReplicatedStorage:FindFirstChild("WorldState")
	check("world state exists", state ~= nil)
	if state then
		state:SetAttribute("ForceEvent", "GlowTide")
		task.wait(2)
		check(
			"same event for everybody",
			report(a).event == report(b).event and report(b).event ~= "",
			report(b).event
		)
	end

	-- Boats
	unlock(a)
	unlock(b)
	unlock(c)
	skins(a, b)
	task.wait(0.5)
	local dock
	for _, part in CollectionService:GetTagged("BoatDock") do
		if part:GetAttribute("ZoneId") == "SunnyShallows" then
			dock = part
		end
	end
	check("dock exists", dock ~= nil)
	if dock then
		for index, player in { a, b, c } do
			player.Character:PivotTo(dock.CFrame * CFrame.new(index * 3 - 6, 5, 4))
		end
		task.wait(1)
		local spawned, message = request(a, "spawnBoat")
		check("a launches a boat", spawned, message)
		task.wait(1)
		local boat = boatOf(a)
		check("boat is in the world", boat ~= nil)
		check(
			"the boat wears its skin and trail",
			boat and boat:GetAttribute("Skin") == "TrustyHull" and boat:GetAttribute("Wake") == "SoftBubbles",
			boat and boat:GetAttribute("Skin")
		)
		if boat then
			local seats = seatsOf(boat)
			check("boat has four seats", #seats == 4, #seats)
			table.sort(seats, function(x)
				return x:IsA("VehicleSeat")
			end)
			check("a sits", sit(a, seats[1]))
			check("b sits", sit(b, seats[2]))
			check("c sits", sit(c, seats[3]))
			task.wait(1.5)
			check(
				"crew of three",
				a:GetAttribute("Crew") == 3 and c:GetAttribute("Crew") == 3,
				a:GetAttribute("Crew")
			)
			local from = boat:GetPivot().Position
			channel:InvokeClient(a, "steer", 1)
			task.wait(4)
			channel:InvokeClient(a, "steer", 0)
			local moved = (boat:GetPivot().Position - from).Magnitude
			check("boat sails", moved > 20, math.floor(moved))
			task.wait(2)
			check("c meets a monster from the boat", lureMonster(c))
			task.wait(1)
			check("a sees it from the wheel", report(a).monsters == 1, report(a).monsters)
			-- A passenger leaves the server in the middle of the fight
			channel:InvokeClient(c, "leaveTest")
			check(
				"c left",
				waitUntil(15, function()
					return c.Parent == nil
				end)
			)
			task.wait(1)
			check("the monster of c is gone", report(a).monsters == 0, report(a).monsters)
			check("boat stays for the others", boatOf(a) ~= nil)
			check("crew back to two", a:GetAttribute("Crew") == 2, a:GetAttribute("Crew"))
			-- Travel together does not break seats
			check("b travels away", request(b, "travel", { zoneId = "CoralReef" }))
			task.wait(2)
			local root = b.Character.PrimaryPart
			local arrival = workspace.World.CoralReef:FindFirstChild("Arrival", true)
			check(
				"b arrived in Coral Reef",
				(root.Position - arrival.Position).Magnitude < 40,
				(root.Position - arrival.Position).Magnitude // 1
			)
		end
	end

	-- Leaving in the middle of a fight, and the owner of a boat leaving
	check("b casts", channel:InvokeClient(b, "cast"))
	check(
		"b has a fish on the line",
		waitUntil(40, function()
			return FishingService.phase(b) == "reel"
		end)
	)
	local ownerId, leaverId = a.UserId, b.UserId
	local kept = Profiles.get(b)
	local coins, fish, catches = kept.coins, #kept.fish, kept.stats.catches
	channel:InvokeClient(b, "leaveTest")
	channel:InvokeClient(a, "leaveTest")
	check(
		"b and a left",
		waitUntil(20, function()
			return b.Parent == nil and a.Parent == nil
		end)
	)
	task.wait(2)
	check("no session left behind", FishingService.phase(b) == nil and Profiles.get(b) == nil)
	-- The unpublished test place has no data stores, so ProfileStore keeps saves in memory; the path is the same.
	local ProfileStore = require(Server.lib.ProfileStore)
	local saves = ProfileStore.New("PlayerData_v1", require(Server.logic.PlayerData).template())
	local again = saves:StartSessionAsync("User_" .. leaverId)
	check("the save of a leaver can be opened again", again ~= nil)
	if again then
		local data = again.Data
		check(
			"coins, fish, catches and zones were saved",
			data.coins == coins
				and #data.fish == fish
				and data.stats.catches == catches
				and data.zones.CrystalAbyss,
			`{data.coins} coins, {#data.fish} fish, {data.stats.catches} catches`
		)
		again:EndSession()
	end

	-- Joining a running server
	StudioTestService:AddPlayers(1)
	check("a new player can join", ready(1))
	local late = Players:GetPlayers()[1]
	if late then
		task.wait(3)
		check("late player gets the interface", report(late).screens > 3, report(late).screens)
		check(
			"late player has no client errors",
			#report(late).errors == 0,
			table.concat(report(late).errors, " | ")
		)
	end
	check(
		"empty boat of the leaver is cleaned up after a minute",
		waitUntil(75, function()
			for _, boat in CollectionService:GetTagged("Boat") do
				if boat:GetAttribute("OwnerId") == ownerId then
					return false
				end
			end
			return true
		end)
	)
end

-- A full server: a full boat that sails, an event, everybody fishing, and people leaving and joining meanwhile.
local function stress(count: number)
	check(`{count} players loaded`, ready(count))
	task.wait(3)
	local list = Players:GetPlayers()
	for _, player in list do
		unlock(player)
	end
	ReplicatedStorage.WorldState:SetAttribute("ForceEvent", "Migration")

	local dock
	for _, part in CollectionService:GetTagged("BoatDock") do
		if part:GetAttribute("ZoneId") == "SunnyShallows" then
			dock = part
		end
	end
	for index = 1, 4 do
		list[index].Character:PivotTo(dock.CFrame * CFrame.new(index * 3 - 6, 5, 4))
	end
	task.wait(1)
	check("boat launched", request(list[1], "spawnBoat"))
	task.wait(1)
	local boat = boatOf(list[1]) :: Model
	local seats = seatsOf(boat)
	table.sort(seats, function(x)
		return x:IsA("VehicleSeat")
	end)
	for index = 2, 4 do
		sit(list[index], seats[index])
	end
	task.wait(1)
	check("full boat", list[1]:GetAttribute("Crew") == 4, list[1]:GetAttribute("Crew"))
	channel:InvokeClient(list[1], "steer", 0.4)
	for _, player in list do
		channel:InvokeClient(player, "fishing", true)
	end
	task.wait(20)
	channel:InvokeClient(list[1], "steer", 0)
	task.wait(15)
	check("event is on for everybody", report(list[8]).event == "Migration", report(list[8]).event)

	check("still four aboard", list[2]:GetAttribute("Crew") == 4, list[2]:GetAttribute("Crew"))

	-- The skipper and an angler on the pier leave with their lines out, two new players walk in.
	channel:InvokeClient(list[1], "leaveTest")
	channel:InvokeClient(list[5], "leaveTest")
	StudioTestService:AddPlayers(2)
	check(
		"two left and two joined",
		waitUntil(60, function()
			return list[1].Parent == nil and list[5].Parent == nil and #Players:GetPlayers() == 8 and ready(8)
		end),
		#Players:GetPlayers()
	)
	task.wait(2)
	local crew = {}
	for index = 2, 4 do
		local humanoid = list[index].Character and list[index].Character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		table.insert(
			crew,
			`{list[index].Name} {seat and seat.Name or "loose"} {humanoid and humanoid.Health}`
		)
	end
	check("a crew member took the wheel", list[2]:GetAttribute("Crew") == 3, table.concat(crew, ", "))
	for _, player in Players:GetPlayers() do
		channel:InvokeClient(player, "fishing", true)
	end
	task.wait(45)
	local total = 0
	for _, player in Players:GetPlayers() do
		local catches = Profiles.get(player).stats.catches
		total += catches
		check(`{player.Name} caught fish`, catches > 0, catches)
		local errors = report(player).errors
		check(`{player.Name} has no errors`, #errors == 0, table.concat(errors, " | "))
	end
	table.insert(lines, `      {total} fish by the players still here`)
end

local started, frames, worst = os.clock(), 0, 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	frames += 1
	worst = math.max(worst, dt)
end)
local success, problem = pcall(function()
	if args == "coop" then
		coop()
	else
		stress(8)
	end
end)
check("scenario finished", success, problem)
local rate = frames / (os.clock() - started)
check(
	"server keeps up",
	rate > 50,
	`{math.floor(rate)} frames per second, worst {math.floor(worst * 1000)} ms`
)
check("no server errors", #serverErrors == 0, table.concat(serverErrors, " | "))
table.insert(lines, `{failures} failed`)
StudioTestService:EndTest(table.concat(lines, "\n"))
