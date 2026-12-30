-- Robux products. Every one of them can also be earned by playing, and odds are shown before a purchase.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FishMath = require(Shared.FishMath)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Products = require(Shared.config.Products)
local Skins = require(Shared.config.Skins)
local Zones = require(Shared.config.Zones)
local Store = require(script.Parent.Parent.Parent.Store)
local Row = require(script.Parent.Row)

local PASS_TEXT = {
	doubleSell = "Every fish you sell is worth twice as much.",
	vip = "A VIP title and a gold name. Looks only.",
}

local function rareOrBetter(zoneId: string, luck: number): number
	local odds = FishMath.odds(zoneId, luck)
	return odds.rare + odds.epic + odds.legendary + odds.secret
end

local function describe(product, zoneId: string): string
	local grant = product.grant
	if grant and grant.baits then
		local lucky = Gear.baits.Lucky
		return `{grant.baits.Lucky} Lucky Bait: +{lucky.luck}% luck, {lucky.mutation}x mutation chance.\n`
			.. `Rare or better in {Zones.defs[zoneId].name}: {Format.percent(rareOrBetter(zoneId, 0))} `
			.. `becomes {Format.percent(rareOrBetter(zoneId, lucky.luck))}.\n`
			.. `With coins: {Format.commas(lucky.price)} for {lucky.pack} in the Bait tab.`
	elseif grant and grant.skin then
		return `A new look for your {Skins.defs[grant.skin].kind}. Looks only.`
	elseif grant and grant.aquariumSlots then
		return `+{grant.aquariumSlots} aquarium spots and the {grant.theme} theme.`
	end
	return PASS_TEXT[product.flag] or ""
end

local function icon(product): string
	local grant = product.grant
	if grant and grant.baits then
		return "hook"
	elseif grant and grant.aquariumSlots then
		return "aquarium"
	end
	return if product.flag == "doubleSell" then "coin" else "trophy"
end

local function owned(profile, key: string, product): boolean
	local skin = product.grant and product.grant.skin
	if skin then
		return profile.skins[Skins.defs[skin].kind][skin] == true
	end
	if product.flag and profile.flags[product.flag] then
		return true
	end
	return (product.kind == "pass" or product.once == true) and profile.passes[key] == true
end

local function robuxButton(ctx, key: string, product): Row.Button
	local price = `{product.robux} Robux`
	local onClick
	if product.id > 0 then
		onClick = function()
			if product.kind == "pass" then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, product.id)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, product.id)
			end
		end
	elseif RunService:IsStudio() then
		onClick = function()
			ctx.request("devPurchase", { key = key })
		end
	else
		return { text = `Soon\n{price}`, enabled = false, width = 160 }
	end
	return { text = price, width = 160, onClick = onClick }
end

return function(list: Instance, ctx: any)
	local profile = ctx.profile
	Row.note(list, "Everything here can also be earned by playing.")
	for _, key in Products.ORDER do
		local product = Products.defs[key]
		if product.random and profile.flags.randomItemsRestricted then
			continue
		end

		local buttons = {}
		if owned(profile, key, product) then
			table.insert(buttons, { text = "Owned", enabled = false, width = 160 })
		else
			if product.random then
				table.insert(buttons, {
					text = "Chances",
					kind = "plain",
					width = 150,
					onClick = function()
						Store.set("bookView", "chances")
						ctx.open("Book")
					end,
				})
			end
			local skin = product.grant and product.grant.skin
			local coins = if skin then Skins.defs[skin].coins else product.coins
			if coins then
				local short = coins - profile.coins
				table.insert(buttons, {
					text = `{Format.commas(coins)} coins`
						.. (if short > 0 then `\nNeed {Format.commas(short)} more` else ""),
					kind = "plain",
					enabled = short <= 0,
					width = 190,
					onClick = function()
						ctx.request("buyWithCoins", { key = skin or key })
					end,
				})
			end
			table.insert(buttons, robuxButton(ctx, key, product))
		end

		local look = product.grant and product.grant.skin
		Row.add(list, {
			name = product.name,
			desc = describe(product, ctx.zoneId),
			height = if product.random then 190 else 118,
			picture = if look
				then {
					Skins.defs[look].kind,
					if Skins.defs[look].kind == "rod" then "Tidecaller" else "Skiff",
					look,
				}
				else nil,
			icon = icon(product),
			buttons = buttons,
		})
	end
end
