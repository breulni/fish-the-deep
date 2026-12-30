-- Sends the numbers from ANALYTICS.md to the Roblox dashboards: onboarding funnel, coin economy, zones reached,
-- rare catches, time to the first fish and catches per session. Session length, retention and Robux income are
-- already on the built-in dashboards, so they are not sent again.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Server.Bus)
local FishMath = require(Shared.FishMath)
local Mutations = require(Shared.config.Mutations)
local Profiles = require(Server.Profiles)
local Purchases = require(Server.logic.Purchases)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)

local AnalyticsReporter = {}

local FLUSH_SECONDS = 60
local RARE_RANK = Rarity.defs.epic.rank
local STEPS = { "Joined", "First catch", "First sale", "First upgrade", "First new zone" }

local sessions = {} -- [player] = { joined, catches, deepest, coins = { [sku] = { flow, amount, balance } } }

-- Events are fire and forget: a failure here may never reach the game.
local function send(method: string, ...)
	local ok, err = pcall((AnalyticsService :: any)[method], AnalyticsService, ...)
	if not ok then
		warn("[Analytics]", method, "failed:", err)
	end
end

local function fields(first: string, second: string?, third: string?)
	local keys = Enum.AnalyticsCustomFieldKeys
	return {
		[keys.CustomField01.Name] = first,
		[keys.CustomField02.Name] = second,
		[keys.CustomField03.Name] = third,
	}
end

local function step(player: Player, number: number)
	send("LogOnboardingFunnelStepEvent", player, number, STEPS[number])
end

-- Coins are added up per item and sent once a minute, because there is a limit on events per server.
local function count(player: Player, flow: string, sku: string, amount: number?)
	local session, data = sessions[player], Profiles.get(player)
	if not session or not data or not amount or amount <= 0 then
		return
	end
	local entry = session.coins[sku]
	if not entry then
		entry = { flow = flow, amount = 0 }
		session.coins[sku] = entry
	end
	entry.amount += amount
	entry.balance = data.coins
end

local function flush(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	local coins = session.coins
	session.coins = {}
	for sku, entry in coins do
		send(
			"LogEconomyEvent",
			player,
			(Enum.AnalyticsEconomyFlowType :: any)[entry.flow],
			"Coins",
			entry.amount,
			entry.balance,
			Enum.AnalyticsEconomyTransactionType.Shop.Name,
			sku
		)
	end
end

local function size(list): number
	local total = 0
	for _ in list do
		total += 1
	end
	return total
end

local function deepest(data): string
	for index = #Zones.ORDER, 1, -1 do
		if data.zones[Zones.ORDER[index]] then
			return Zones.ORDER[index]
		end
	end
	return Zones.ORDER[1]
end

local function onLoaded(player: Player)
	local data = Profiles.get(player)
	if not data then
		return
	end
	sessions[player] = { joined = os.clock(), catches = 0, deepest = deepest(data), coins = {} }
	if data.stats.catches == 0 then
		step(player, 1)
	end
end

local function onCatch(player: Player, info)
	local session, data = sessions[player], Profiles.get(player)
	if not session or not data then
		return
	end
	session.catches += 1
	if data.stats.catches == 1 then
		step(player, 2)
		send("LogCustomEvent", player, "FirstFishSeconds", math.floor(os.clock() - session.joined))
	end
	local fish = info.fish
	local rarity = Rarity.defs[Species.defs[fish.s].rarity]
	if rarity.rank >= RARE_RANK or fish.m then
		send(
			"LogCustomEvent",
			player,
			"RareCatch",
			FishMath.value(fish),
			fields(
				"Rarity - " .. rarity.name,
				"Mutation - " .. (if fish.m then Mutations.defs[fish.m].name else "None"),
				"Zone - " .. info.zoneId
			)
		)
	end
end

local function onSell(player: Player, info)
	local data = Profiles.get(player)
	count(player, "Source", "FishSale", info.coins)
	if data and data.stats.sold == info.count then
		step(player, 3)
	end
end

local function onBuy(player: Player, info)
	local data = Profiles.get(player)
	count(player, "Sink", info.kind .. "-" .. tostring(info.id), Purchases.coinPrice(info.kind, info.id))
	local isUpgrade = info.kind == "rod" or info.kind == "bag" or info.kind == "boat"
	if data and isUpgrade and size(data.rods) - 1 + data.bag - 1 + size(data.boats) == 1 then
		step(player, 4)
	end
end

local function onUnlock(player: Player, info)
	local session, data = sessions[player], Profiles.get(player)
	if not session or not data then
		return
	end
	session.deepest = deepest(data)
	count(player, "Sink", "zone-" .. info.zoneId, Purchases.coinPrice("zone", info.zoneId))
	if size(data.zones) == 2 then
		step(player, 5)
	end
	-- The value shows how many catches a zone takes.
	send("LogCustomEvent", player, "ZoneUnlocked", data.stats.catches, fields("Zone - " .. info.zoneId))
end

local function onLeave(player: Player)
	local session = sessions[player]
	if session then
		flush(player)
		sessions[player] = nil
		send(
			"LogCustomEvent",
			player,
			"SessionCatches",
			session.catches,
			fields("Deepest - " .. session.deepest)
		)
	end
end

function AnalyticsReporter.start()
	Bus.on("loaded", onLoaded)
	Bus.on("catch", onCatch)
	Bus.on("sell", onSell)
	Bus.on("buy", onBuy)
	Bus.on("unlock", onUnlock)
	Players.PlayerRemoving:Connect(onLeave)
	task.spawn(function()
		while true do
			task.wait(FLUSH_SECONDS)
			for player in table.clone(sessions) do
				flush(player)
			end
		end
	end)
end

return AnalyticsReporter
