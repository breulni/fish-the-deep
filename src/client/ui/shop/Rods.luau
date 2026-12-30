local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Gear = require(Shared.config.Gear)
local Row = require(script.Parent.Row)

return function(list: Instance, ctx: any)
	local profile = ctx.profile
	Row.note(list, "Rods never change your odds.")
	for _, id in Gear.RODS do
		local rod = Gear.rods[id]
		local faster = math.floor((1 - rod.bite) * 100 + 0.5)
		local button
		if profile.rods[id] then
			button = Row.equip(profile.rod == id, function()
				ctx.request("equip", { kind = "rod", id = id })
			end)
		else
			button = Row.price(profile.coins, rod.price, "Buy", function()
				ctx.request("buyRod", { id = id })
			end)
		end
		Row.add(list, {
			name = rod.name,
			desc = (if faster > 0 then `Bites come {faster}% faster. ` else "Normal bite speed. ")
				.. `Catch zone {math.floor(rod.bar * 100 + 0.5)}% of the bar.\nLands fish up to {rod.maxWeight} kg.`,
			picture = { "rod", id },
			highlight = profile.rod == id,
			buttons = { button },
		})
	end
end
