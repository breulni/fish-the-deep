-- Buying and equipping gear and unlocking zones with coins. Pure; prices only ever come from the config.
local Shared = game:GetService("ReplicatedStorage").Shared
local Gear = require(Shared.config.Gear)
local PlayerData = require(script.Parent.PlayerData)
local Zones = require(Shared.config.Zones)

local Store = {}

local function lookup(list, id)
	return if type(id) == "string" then list[id] else nil
end

function Store.buyRod(data, id: any): (boolean, string?)
	local rod = lookup(Gear.rods, id)
	if not rod then
		return false, "Unknown rod."
	elseif data.rods[id] then
		return false, "You already own this rod."
	elseif not PlayerData.spend(data, rod.price) then
		return false, "Not enough coins."
	end
	data.rods[id] = true
	data.rod = id
	return true
end

function Store.buyBag(data, tier: any): (boolean, string?)
	-- The client names the bag it saw, so a double tap can never buy two sizes.
	if tier ~= data.bag + 1 or not Gear.bags[tier] then
		return false, "This bag is not for sale."
	elseif not PlayerData.spend(data, Gear.bags[tier].price) then
		return false, "Not enough coins."
	end
	data.bag = tier
	return true
end

function Store.buyBait(data, id: any): (boolean, string?)
	local bait = lookup(Gear.baits, id)
	if not bait or not bait.price then
		return false, "This bait is not for sale."
	elseif not PlayerData.spend(data, bait.price) then
		return false, "Not enough coins."
	end
	PlayerData.addBait(data, id, bait.pack)
	return true
end

function Store.buyBoat(data, id: any): (boolean, string?)
	local boat = lookup(Gear.boats, id)
	if not boat then
		return false, "Unknown boat."
	elseif data.boats[id] then
		return false, "You already own this boat."
	elseif not PlayerData.spend(data, boat.price) then
		return false, "Not enough coins."
	end
	data.boats[id] = true
	data.boat = id
	return true
end

function Store.equip(data, kind: any, id: any): (boolean, string?)
	if kind == "rod" and lookup(Gear.rods, id) and data.rods[id] then
		data.rod = id
	elseif kind == "boat" and lookup(Gear.boats, id) and data.boats[id] then
		data.boat = id
	elseif
		kind == "bait"
		and lookup(Gear.baits, id)
		and (Gear.baits[id].endless or (data.baits[id] or 0) > 0)
	then
		data.bait = id
	elseif kind == "title" and (id == "" or type(id) == "string" and data.titles[id]) then
		data.title = id
	else
		return false, "You do not own this yet."
	end
	return true
end

function Store.unlockZone(data, id: any): (boolean, string?)
	local zone = lookup(Zones.defs, id)
	if not zone then
		return false, "Unknown zone."
	elseif data.zones[id] then
		return false, "This zone is already open."
	elseif not data.zones[Zones.ORDER[zone.index - 1]] then
		return false, "Unlock " .. Zones.defs[Zones.ORDER[zone.index - 1]].name .. " first."
	elseif data.level < zone.level then
		return false, "You need fisher level " .. zone.level .. "."
	elseif next(data.boats) == nil then
		return false, "You need a boat to get there."
	elseif not PlayerData.spend(data, zone.cost) then
		return false, "Not enough coins."
	end
	data.zones[id] = true
	return true
end

return Store
