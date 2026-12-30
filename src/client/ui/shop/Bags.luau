local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Kit = require(script.Parent.Parent.Kit)
local Row = require(script.Parent.Row)

return function(list: Instance, ctx: any)
	local profile = ctx.profile
	Row.note(list, "A bigger bag holds more fish before you have to sell.")
	for tier, bag in Gear.bags do
		local button
		if tier == profile.bag then
			button = { text = "Your bag", color = Kit.colors.gray, enabled = false }
		elseif tier < profile.bag then
			button = { text = "Owned", color = Kit.colors.gray, enabled = false }
		elseif tier == profile.bag + 1 then
			button = Row.price(profile.coins, bag.price, "Buy", function()
				ctx.request("buyBag", { id = tier })
			end)
		else
			button = {
				text = `Get {Gear.bags[tier - 1].name} first`,
				color = Kit.colors.gray,
				enabled = false,
			}
		end
		local price = if tier > profile.bag + 1 then ` Costs {Format.commas(bag.price)} coins.` else ""
		Row.add(list, {
			name = bag.name,
			desc = `Holds {bag.size} fish.{price}`,
			highlight = tier == profile.bag,
			buttons = { button },
		})
	end
end
