local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Gear = require(Shared.config.Gear)
local Row = require(script.Parent.Row)

return function(list: Instance, ctx: any)
	local profile = ctx.profile
	Row.note(list, "You need a boat to reach new zones. Call it from the Map.")
	for _, id in Gear.BOATS do
		local boat = Gear.boats[id]
		local button
		if profile.boats[id] then
			button = Row.equip(profile.boat == id, function()
				ctx.request("equip", { kind = "boat", id = id })
			end)
		else
			button = Row.price(profile.coins, boat.price, "Buy", function()
				ctx.request("buyBoat", { id = id })
			end)
		end
		Row.add(list, {
			name = boat.name,
			desc = `Speed {boat.speed}. Seats {Gear.BOAT_SEATS}, so friends can ride along.`,
			picture = { "boat", id },
			highlight = profile.boat == id,
			buttons = { button },
		})
	end
end
