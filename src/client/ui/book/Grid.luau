-- The twelve fish of one zone as cards. Unknown fish are silhouettes.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BookMath = require(Shared.BookMath)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local FishIcon = require(script.Parent.Parent.FishIcon)
local Kit = require(script.Parent.Parent.Kit)

local WHEN_ICON = { night = "moon", rain = "rain", fullMoon = "fullMoon" }

local Grid = {}

local COLUMNS = 6
local CELL = Vector2.new(160, 142)
local GAP = 8

local function dots(card: Instance, zoneId: string, entry: any)
	local found = if type(entry.m) == "table" then entry.m else {}
	for i, mutationId in Mutations.ORDER do
		local possible = BookMath.mutationPossible(zoneId, mutationId)
		local has = possible and found[mutationId] == true
		Kit.make("Frame", {
			Name = mutationId,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (i - 2.5) * 22, 1, -13),
			Size = if possible then UDim2.fromOffset(11, 11) else UDim2.fromOffset(9, 2),
			BackgroundColor3 = if has then Mutations.defs[mutationId].color else Kit.colors.ink,
			BackgroundTransparency = if has then 0 else 0.4,
			Parent = card,
		}, { Kit.corner(6), Kit.stroke(nil, if has then 0.4 else 0.7) })
	end
end

local function card(
	parent: Instance,
	speciesId: string,
	zoneId: string,
	entry: any,
	onClick: () -> ()
): TextButton
	local def = Species.defs[speciesId]
	local rarity = Rarity.defs[def.rarity]
	local button = Kit.button({
		Name = speciesId,
		Text = "",
		Kind = "glass",
		Size = UDim2.fromOffset(CELL.X, CELL.Y),
		Parent = parent,
	}, onClick)
	if entry then
		-- Rarity: light behind the fish and a line along the top.
		Kit.glow({
			Position = UDim2.fromOffset(CELL.X / 2, 42),
			Size = UDim2.fromOffset(CELL.X, 84),
			Parent = button,
		}, rarity.color, 0.3)
	end
	local edge = Kit.line({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, -16, 0, 2),
		Parent = button,
	}, rarity.color, if entry then 0 else 0.6)
	Kit.fade("ends").Parent = edge

	FishIcon.new({
		Position = UDim2.fromOffset(6, 5),
		Size = UDim2.new(1, -12, 0, 72),
		ZIndex = 2,
		Parent = button,
	}, speciesId, { silhouette = entry == nil })

	Kit.label({
		Text = if entry then def.name else "Unknown",
		TextColor3 = if entry then Kit.colors.white else Kit.colors.soft,
		Position = UDim2.fromOffset(4, 76),
		Size = UDim2.new(1, -8, 0, if entry then 46 else 24),
		Parent = button,
	})
	if not entry then
		Kit.label({
			Text = rarity.name,
			TextColor3 = rarity.color,
			Position = UDim2.fromOffset(4, 104),
			Size = UDim2.new(1, -8, 0, 22),
			Parent = button,
		})
	end
	-- When it bites: a moon or a shower. The page of the fish says it in words.
	local sign = WHEN_ICON[def.when]
	if sign then
		local icon = Kit.icon(button, sign, 28, Kit.accents.moon)
		icon.Position = UDim2.fromOffset(8, 9)
		icon.ZIndex = 3
	end
	if entry then
		dots(button, zoneId, entry)
	end
	return button
end

function Grid.build(parent: Instance, zoneId: string, index: any, onPick: (string) -> ())
	for i, speciesId in Species.byZone[zoneId] do
		local button = card(parent, speciesId, zoneId, BookMath.entry(index, speciesId), function()
			onPick(speciesId)
		end)
		button.Position =
			UDim2.fromOffset((i - 1) % COLUMNS * (CELL.X + GAP), (i - 1) // COLUMNS * (CELL.Y + GAP))
	end
end

return Grid
