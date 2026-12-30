local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Store = require(script.Parent.Parent.Parent.Store)
local Row = require(script.Parent.Row)

local TINTS = {
	Worm = Color3.fromRGB(206, 150, 134),
	Shrimp = Color3.fromRGB(124, 204, 198),
	Lucky = Color3.fromRGB(150, 200, 132),
	Radiant = Color3.fromRGB(240, 206, 120),
}

local function effect(bait): string
	local parts = {}
	if bait.bite < 1 then
		table.insert(parts, `Bites come {math.floor((1 - bait.bite) * 100 + 0.5)}% faster.`)
	end
	if bait.luck > 0 then
		table.insert(parts, `+{bait.luck}% luck on rare or better.`)
	end
	if bait.mutation > 1 then
		table.insert(parts, `{bait.mutation}x mutation chance.`)
	end
	return if #parts > 0 then table.concat(parts, " ") else "No bonus."
end

return function(list: Instance, ctx: any)
	local profile = ctx.profile
	Row.note(list, "One bait is used for every bite. The worm never runs out.")
	for _, id in Gear.BAITS do
		local bait = Gear.baits[id]
		local count = profile.baits[id] or 0
		local have = if bait.endless then "Free and endless." else `You have {Format.commas(count)}.`
		if not bait.price and not bait.endless then
			have ..= " Earned with quests and daily gifts."
		end

		local buttons = {}
		if bait.luck > 0 or bait.mutation > 1 then
			table.insert(buttons, {
				text = "Chances",
				kind = "plain",
				width = 126,
				onClick = function()
					Store.set("bookView", "chances")
					ctx.open("Book")
				end,
			})
		end
		if bait.endless or count > 0 then
			local equip = Row.equip(profile.bait == id, function()
				ctx.request("equip", { kind = "bait", id = id })
			end)
			equip.width = 126
			table.insert(buttons, equip)
		end
		if bait.price then
			local buy = Row.price(profile.coins, bait.price, `Buy {bait.pack}`, function()
				ctx.request("buyBait", { id = id })
			end)
			buy.width = 176
			table.insert(buttons, buy)
		end
		Row.add(list, {
			name = bait.name,
			desc = `{effect(bait)}\n{have}`,
			icon = "hook",
			tint = TINTS[id],
			height = if #buttons > 2 then 190 else 146,
			highlight = profile.bait == id,
			buttons = buttons,
		})
	end
end
