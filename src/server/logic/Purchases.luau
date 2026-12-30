-- Rules for everything in the premium shop: receipts, passes, skins and their coin prices. Pure.
local Shared = game:GetService("ReplicatedStorage").Shared
local Gear = require(Shared.config.Gear)
local PlayerData = require(script.Parent.PlayerData)
local Products = require(Shared.config.Products)
local Skins = require(Shared.config.Skins)
local Zones = require(Shared.config.Zones)

local Purchases = {}

Purchases.MAX_SLOTS = 24 -- aquarium places, however they were bought
Purchases.VIP_TITLE = "VIP"
local MAX_RECEIPTS = 100

local function lookup(list, key: any): any
	return if type(key) == "string" then list[key] else nil
end

-- Which developer product a receipt is about. Unfilled ids (0) and passes never match.
function Purchases.byId(id: any): string?
	if type(id) ~= "number" or id ~= id or id <= 0 then
		return nil
	end
	for _, key in Products.ORDER do
		local def = Products.defs[key]
		if def.kind == "product" and def.id == id then
			return key
		end
	end
	return nil
end

-- Runs apply for a receipt the save has not seen yet. Returns false when it was already paid out.
function Purchases.recordOnce(data, receiptId: string, apply: (any) -> ()): boolean
	if table.find(data.receipts, receiptId) then
		return false
	end
	apply(data)
	table.insert(data.receipts, receiptId)
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
	return true
end

-- For one-time things that are stored in the save. Baits can always be bought again.
function Purchases.owns(data, key: string): boolean
	local def = Products.defs[key]
	if def.grant and def.grant.skin then
		local skin = def.grant.skin
		return data.skins[Skins.defs[skin].kind][skin] == true
	end
	return data.passes[key] == true
end

-- Robux spent on something the player cannot use again become bait worth at least as much as in the shop:
-- the bait price of the best value pack, rounded up. Lucky Bait changes odds, so players for whom paid random
-- items are restricted get Glow Shrimp for the same number of coins instead.
function Purchases.compensation(robux: number, restricted: boolean): (string, number)
	local best = Products.defs.LuckyLarge
	local lucky = math.ceil(robux * best.grant.baits.Lucky / best.robux)
	if not restricted then
		return "Lucky", lucky
	end
	local luckyBait, shrimp = Gear.baits.Lucky, Gear.baits.Shrimp
	return "Shrimp", math.ceil(lucky * (luckyBait.price / luckyBait.pack) / (shrimp.price / shrimp.pack))
end

local function compensate(data, robux: number, restricted: boolean): string
	local bait, amount = Purchases.compensation(robux, restricted)
	PlayerData.addBait(data, bait, amount)
	return amount .. " " .. Gear.baits[bait].name
end

local function giveSkin(data, id: string)
	local kind = Skins.defs[id].kind
	data.skins[kind][id] = true
	data[kind .. "Skin"] = id
end

-- Hands over a developer product (or the same thing bought with coins). Returns a short text for the player.
function Purchases.grant(data, key: string, restricted: boolean): string
	local def = Products.defs[key]
	local grant = def.grant
	if def.once and Purchases.owns(data, key) then
		return "You already own "
			.. def.name
			.. ", so you got "
			.. compensate(data, def.robux, restricted)
			.. "!"
	end
	for bait, amount in grant.baits or {} do
		PlayerData.addBait(data, bait, amount)
	end
	if grant.skin then
		giveSkin(data, grant.skin)
	elseif def.once then
		data.passes[key] = true
	end
	if grant.theme then
		data.aquarium.themes[grant.theme] = true
	end
	local text = "You got " .. def.name .. "!"
	if grant.aquariumSlots then
		local before = data.aquarium.slots
		data.aquarium.slots = math.max(before, math.min(before + grant.aquariumSlots, Purchases.MAX_SLOTS))
		local lost = grant.aquariumSlots - (data.aquarium.slots - before)
		if lost > 0 then
			local share = def.robux * lost / grant.aquariumSlots
			text ..= " Your aquarium is at its biggest, so you also got " .. compensate(
				data,
				share,
				restricted
			) .. "."
		end
	end
	return text
end

-- owned[key]: true or false as Roblox answered, nil when it did not answer (then nothing is taken away).
-- A pass owned through Robux is never written to the save: it can be a free trial or be refunded.
-- Returns whether anything changed.
function Purchases.applyPasses(data, flags, owned: { [string]: boolean }): boolean
	local changed = false
	for key, def in Products.defs do
		if def.kind == "pass" then
			local on = flags[def.flag]
			if data.passes[key] then
				on = true
			elseif owned[key] ~= nil then
				on = owned[key]
			end
			changed = changed or on ~= flags[def.flag]
			flags[def.flag] = on
		end
	end
	local title = Purchases.VIP_TITLE
	if flags.vip and not data.titles[title] then
		data.titles[title] = true
		if data.title == "" then
			data.title = title
		end
		changed = true
	elseif not flags.vip and owned.Vip == false and data.titles[title] then
		data.titles[title] = nil
		if data.title == title then
			data.title = ""
		end
		changed = true
	end
	return changed
end

-- key is a product with a coin price or a skin id.
function Purchases.buyWithCoins(data, flags, key: any): (boolean, any)
	local def, skin = lookup(Products.defs, key), lookup(Skins.defs, key)
	if skin then
		if data.skins[skin.kind][key] then
			return false, "You already own this."
		elseif not PlayerData.spend(data, skin.coins) then
			return false, "Not enough coins."
		end
		giveSkin(data, key)
		return true, { key = key }
	elseif not def or not def.coins then
		return false, "This is not for sale for coins."
	elseif Purchases.owns(data, key) or (def.flag and flags[def.flag]) then
		return false, "You already own this."
	elseif not PlayerData.spend(data, def.coins) then
		return false, "Not enough coins."
	end
	if def.kind == "pass" then
		data.passes[key] = true
		Purchases.applyPasses(data, flags, {})
		return true, { key = key }
	end
	return true, { key = key, text = Purchases.grant(data, key, flags.randomItemsRestricted) }
end

function Purchases.equipSkin(data, kind: any, id: any): (boolean, string?)
	if kind ~= "rod" and kind ~= "boat" then
		return false, "Unknown skin."
	end
	local skin = lookup(Skins.defs, id)
	if id ~= "" and not (skin and skin.kind == kind and data.skins[kind][id]) then
		return false, "You do not own this yet."
	end
	data[kind .. "Skin"] = id
	return true
end

-- What something costs, for the "buy" and "unlock" events on the bus. nil when it has no coin price.
function Purchases.coinPrice(kind: string, id: any): number?
	local def
	if kind == "bag" then
		def = if type(id) == "number" and id == id then Gear.bags[id] else nil
		return def and def.price
	elseif kind == "skin" or kind == "premium" then
		def = lookup(if kind == "skin" then Skins.defs else Products.defs, id)
		return def and def.coins
	elseif kind == "zone" then
		def = lookup(Zones.defs, id)
		return def and def.cost
	end
	local lists = { rod = Gear.rods, bait = Gear.baits, boat = Gear.boats }
	def = lists[kind] and lookup(lists[kind], id)
	return def and def.price
end

return Purchases
