-- The exact odds of one zone, from the same formulas the server rolls with. Always reachable.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BookMath = require(Shared.BookMath)
local FishMath = require(Shared.FishMath)
local Format = require(Shared.Format)
local Events = require(Shared.config.Events)
local Gear = require(Shared.config.Gear)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Zones = require(Shared.config.Zones)
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)

local Chances = {}

local ROW = 38
local BAITS = { "Worm", "Lucky", "Radiant" }

local function row(card: Instance, y: number, widths: { number }, cells: { string }, color: Color3?)
	local x = 12
	for i, text in cells do
		local label = Parts.text(card, text, x, y, widths[i], ROW)
		label.TextColor3 = if i == 1 and color then color:Lerp(Kit.colors.white, 0.2) else Kit.colors.white
		label.TextWrapped = false
		label.FontFace = if i == 1 then Kit.fontStrong else Kit.font
		if i > 1 then
			label.TextXAlignment = Enum.TextXAlignment.Right
		end
		x += widths[i]
	end
end

function Chances.build(content: Instance, zoneId: string, onBack: () -> ())
	Parts.header(content, `Chances in {Zones.defs[zoneId].name}`, onBack)
	Parts.text(content, "Chance for every single catch.", 192, 52, 700, 30).TextColor3 = Kit.colors.soft

	local rarityWidths = { 128, 100, 134, 160 }
	local fish = Parts.card(content, UDim2.fromOffset(0, 96), UDim2.fromOffset(540, ROW * 8 + 8))
	local odds = {}
	local lucky, radiant = Gear.baits.Lucky, Gear.baits.Radiant
	for i, baitId in BAITS do
		odds[i] = FishMath.odds(zoneId, Gear.baits[baitId].luck)
	end
	row(fish, 4, rarityWidths, { "Rarity", "Normal", `Lucky +{lucky.luck}%`, `Radiant +{radiant.luck}%` })
	for index, rarityId in Rarity.ORDER do
		local rarity = Rarity.defs[rarityId]
		row(fish, 4 + index * ROW, rarityWidths, {
			rarity.name,
			Format.percent(odds[1][rarityId]),
			Format.percent(odds[2][rarityId]),
			Format.percent(odds[3][rarityId]),
		}, rarity.color)
	end
	local totals = { "Total" }
	for i = 1, #BAITS do
		local sum = 0
		for _, percent in odds[i] do
			sum += percent
		end
		table.insert(totals, Format.percent(sum))
	end
	row(fish, 4 + 7 * ROW, rarityWidths, totals, Kit.accents.sea)
	-- The totals and the heads stand apart from the numbers.
	Kit.line({ Position = UDim2.fromOffset(12, 4 + ROW), Size = UDim2.new(1, -24, 0, 1), Parent = fish })
	Kit.line({ Position = UDim2.fromOffset(12, 4 + 7 * ROW), Size = UDim2.new(1, -24, 0, 1), Parent = fish })

	local mutationWidths = { 102, 106, 106, 106 }
	local card = Parts.card(content, UDim2.fromOffset(556, 96), UDim2.fromOffset(444, ROW * 8 + 8))
	row(card, 4, mutationWidths, { "Mutation", "Normal", "Lucky", "Radiant" })
	Kit.line({ Position = UDim2.fromOffset(12, 4 + ROW), Size = UDim2.new(1, -24, 0, 1), Parent = card })
	local chances = {}
	for i, baitId in BAITS do
		chances[i] = FishMath.mutationChances(zoneId, Gear.baits[baitId].mutation)
	end
	local y = 4 + ROW
	for _, mutationId in Mutations.ORDER do
		local mutation = Mutations.defs[mutationId]
		local cells = { mutation.name }
		for i = 1, #BAITS do
			local chance = chances[i][mutationId]
			table.insert(cells, if chance then `1 in {Format.commas(BookMath.oneIn(chance))}` else "-")
		end
		row(card, y, mutationWidths, cells, mutation.color)
		y += ROW
	end
	if not Zones.defs[zoneId].deep then
		Parts.text(card, "Abyssal lives only in the deep zones.", 12, y + 4, 420, ROW * 2).TextColor3 =
			Kit.colors.soft
	end

	Parts.text(
		content,
		`A full moon adds +{Events.FULL_MOON_LUCK}% luck. Server events add more for a short time.`,
		0,
		416,
		1000,
		30
	).TextColor3 =
		Kit.colors.soft
	Parts.text(content, "Luck raises rare and better. Rods never change the chances.", 0, 446, 1000, 30).TextColor3 =
		Kit.colors.soft
end

return Chances
