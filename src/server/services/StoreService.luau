-- Selling fish, buying gear with coins, equipping, unlocking zones and claiming book pages.
local CollectionService = game:GetService("CollectionService")
local Server = script.Parent.Parent
local Bus = require(Server.Bus)
local Collection = require(Server.logic.Collection)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)
local Store = require(Server.logic.Store)

local StoreService = {}

local MARKET_RANGE = 40

-- Every zone has a market stall next to the water. Fish can only be sold there.
local function nearMarket(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		for _, stall in CollectionService:GetTagged("Market") do
			if stall:IsA("BasePart") and (stall.Position - root.Position).Magnitude <= MARKET_RANGE then
				return true
			end
		end
	end
	return false
end

-- Wraps a rule from logic/: loads the data, pushes the change and tells the bus.
local function action(name: string, run: (any, any) -> (boolean, any), event: string?, info: ((any) -> any)?)
	Router.on(name, function(player, payload)
		local data = Profiles.get(player)
		if not data then
			return false, "Still loading, one moment."
		end
		local ok, result = run(data, payload)
		if ok then
			Profiles.changed(player)
			if event and info then
				Bus.fire(event, player, info(payload))
			end
		end
		return ok, result
	end)
end

local function buys(kind: string)
	return function(payload)
		return { kind = kind, id = payload.id }
	end
end

function StoreService.start()
	Router.on("sell", function(player, payload)
		local data, flags = Profiles.get(player)
		if not data then
			return false, "Still loading, one moment."
		end
		if not nearMarket(player) then
			return false, "Walk to a fish market to sell."
		end
		if payload.ids ~= nil and (type(payload.ids) ~= "table" or #payload.ids > 300) then
			return false, "Bad request."
		end
		local count, coins = Collection.sell(data, "unkept", payload.ids, if flags.doubleSell then 2 else 1)
		if count == 0 then
			return false, "Nothing to sell yet."
		end
		Profiles.changed(player)
		Bus.fire("sell", player, { count = count, coins = coins })
		return true, { count = count, coins = coins }
	end)
	action("keep", function(data, payload)
		return Collection.keep(data, payload.id, payload.keep)
	end)
	action("buyRod", function(data, payload)
		return Store.buyRod(data, payload.id)
	end, "buy", buys("rod"))
	action("buyBag", function(data, payload)
		return Store.buyBag(data, payload.id)
	end, "buy", buys("bag"))
	action("buyBait", function(data, payload)
		return Store.buyBait(data, payload.id)
	end, "buy", buys("bait"))
	action("buyBoat", function(data, payload)
		return Store.buyBoat(data, payload.id)
	end, "buy", buys("boat"))
	action("equip", function(data, payload)
		return Store.equip(data, payload.kind, payload.id)
	end)
	action(
		"unlockZone",
		function(data, payload)
			return Store.unlockZone(data, payload.id)
		end,
		"unlock",
		function(payload)
			return { zoneId = payload.id }
		end
	)
	action(
		"claimPage",
		function(data, payload)
			return Collection.claimPage(data, payload.zoneId)
		end,
		"page",
		function(payload)
			return { zoneId = payload.zoneId }
		end
	)
end

return StoreService
