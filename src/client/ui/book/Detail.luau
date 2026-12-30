-- Everything the book knows about one fish.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BookMath = require(Shared.BookMath)
local Format = require(Shared.Format)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)
local FishIcon = require(script.Parent.Parent.FishIcon)
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)

local Detail = {}

local X, W = 420, 580

function Detail.build(content: Instance, data: any, speciesId: string, onBack: () -> ())
	local def = Species.defs[speciesId]
	local rarity = Rarity.defs[def.rarity]
	local entry = BookMath.entry(data.index, speciesId)

	Parts.header(content, if entry then def.name else "???", onBack)
	Parts.text(content, `{rarity.name} fish of {Zones.defs[def.zone].name}`, 192, 52, 700, 30).TextColor3 =
		rarity.color

	local picture = Parts.card(content, UDim2.fromOffset(0, 96), UDim2.fromOffset(400, 380))
	picture.BackgroundColor3, picture.BackgroundTransparency = Kit.colors.ink, 0.25
	picture.ClipsDescendants = true
	if entry then
		local stroke = picture:FindFirstChildOfClass("UIStroke") :: UIStroke
		stroke.Color, stroke.Transparency = rarity.color, 0.5
		Kit.glow({ Size = UDim2.fromScale(1.2, 1.1), Parent = picture }, rarity.color, 0.34)
	end
	FishIcon.new({
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -20),
		ZIndex = 2,
		Parent = picture,
	}, speciesId, { silhouette = entry == nil, spin = entry ~= nil })

	local description = if entry then def.text else "Catch this fish to learn more about it."
	local y = 96
	local function line(text: string, height: number, color: Color3?, size: number?)
		local label = Parts.text(content, text, X, y, W, height)
		label.TextColor3 = color or Kit.colors.white
		label.TextSize = size or 22
		y += height
	end
	line(description, 58, Kit.colors.soft)
	line(BookMath.whenText(def.when), 34, Kit.colors.gold, 24)

	local flags = if type(data.flags) == "table" then data.flags else {}
	local low, high = BookMath.valueRange(speciesId, if flags.doubleSell then 2 else 1)
	if entry then
		line(`Record {Format.weight(tonumber(entry.w) or 0)}`, 30, nil, 26)
		line(`Weight {Format.weight(def.min)} to {Format.weight(def.max)}`, 30)
		local times = tonumber(entry.n) or 0
		line(`Caught {Format.commas(times)} {if times == 1 then "time" else "times"}`, 30)
	else
		line("Not caught yet", 30)
	end
	line(`Sells for {Format.commas(low)} to {Format.commas(high)} coins`, 30)

	y += 6
	line("Mutations", 30, Kit.accents.sea)
	local found = if entry and type(entry.m) == "table" then entry.m else {}
	for _, mutationId in Mutations.ORDER do
		local mutation = Mutations.defs[mutationId]
		local state = if not BookMath.mutationPossible(def.zone, mutationId)
			then "Deep zones only"
			elseif found[mutationId] then "Found"
			else "Not found"
		Kit.make("Frame", {
			Position = UDim2.fromOffset(X, y + 8),
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = if found[mutationId] then mutation.color else Kit.colors.ink,
			Parent = content,
		}, { Kit.corner(8), Kit.stroke(nil, 0.6) })
		Parts.text(content, `{mutation.name}  {mutation.multiplier}x value`, X + 28, y, 320, 32)
		Parts.text(content, state, X + 360, y, 220, 32).TextColor3 = if found[mutationId]
			then Kit.colors.good
			else Kit.colors.soft
		y += 32
	end
end

return Detail
