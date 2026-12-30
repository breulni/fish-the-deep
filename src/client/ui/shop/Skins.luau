local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SkinConfig = require(Shared.config.Skins)
local Kit = require(script.Parent.Parent.Kit)
local Row = require(script.Parent.Row)

return function(list: Instance, ctx: any)
	local profile = ctx.profile
	Row.note(list, "Skins only change looks. Never speed, bites or odds.")
	for _, group in { { ids = SkinConfig.ROD, kind = "rod" }, { ids = SkinConfig.BOAT, kind = "boat" } } do
		for _, id in group.ids do
			local skin = SkinConfig.defs[id]
			local kind = group.kind
			local equipped = profile[kind .. "Skin"] == id
			local button
			if equipped then
				button = {
					text = "Equipped\nTake off",
					color = Kit.colors.gray,
					onClick = function()
						ctx.request("equipSkin", { kind = kind, id = "" })
					end,
				}
			elseif profile.skins[kind][id] then
				button = Row.equip(false, function()
					ctx.request("equipSkin", { kind = kind, id = id })
				end)
			else
				button = Row.price(profile.coins, skin.coins, "Buy", function()
					ctx.request("buyWithCoins", { key = id })
				end)
			end
			Row.add(list, {
				name = skin.name,
				desc = if kind == "rod" then "A new look for your rod." else "A new look for your boat.",
				swatch = skin.colors,
				highlight = equipped,
				buttons = { button },
			})
		end
	end
end
