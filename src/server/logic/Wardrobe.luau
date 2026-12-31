-- Who owns and wears which skin, and the skins that come with playing. Pure. Buying them is in Purchases.
local Shared = game:GetService("ReplicatedStorage").Shared
local SkinNeeds = require(Shared.SkinNeeds)
local Skins = require(Shared.config.Skins)

local Wardrobe = {}

function Wardrobe.owns(data, kind: string, id: any): boolean
	return Skins.get(kind, id) ~= nil and data.skins[kind][id] == true
end

-- What everybody may see on this player: a skin that exists, fits and is really owned, otherwise nil.
function Wardrobe.worn(data, kind: string): string?
	local id = data[kind .. "Skin"]
	return if Wardrobe.owns(data, kind, id) then id else nil
end

-- Bought skins are put on at once.
function Wardrobe.give(data, id: string)
	local kind = Skins.defs[id].kind
	data.skins[kind][id] = true
	data[kind .. "Skin"] = id
end

function Wardrobe.wear(data, kind: any, id: any): (boolean, string?)
	if type(kind) ~= "string" or not Skins.order[kind] then
		return false, "Unknown skin."
	elseif id ~= "" and not Wardrobe.owns(data, kind, id) then
		return false, "You do not own this yet."
	end
	data[kind .. "Skin"] = id
	return true
end

-- Hands out every skin this player has earned by now and returns the new ones. They are not put on by themselves:
-- somebody who chose a look keeps it.
function Wardrobe.collect(data): { string }
	local new = {}
	for _, kind in Skins.KINDS do
		for _, id in Skins.order[kind] do
			local need = Skins.defs[id].need
			if need and not data.skins[kind][id] and SkinNeeds.met(data, need) then
				data.skins[kind][id] = true
				table.insert(new, id)
			end
		end
	end
	return new
end

return Wardrobe
