-- The twelve fish of one zone as cards. Unknown fish are silhouettes.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BookMath = require(Shared.BookMath)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local FishIcon = require(script.Parent.Parent.FishIcon)
local Kit = require(script.Parent.Parent.Kit)

local Grid = {}

local COLUMNS = 6
local CELL = Vector2.new(160, 142)
local GAP = 8

local function dots(card: Instance, zoneId: string, entry: any)
	local found = if entry and type(entry.m) == "table" then entry.m else {}
	for i, mutationId in Mutations.ORDER do
		local possible = BookMath.mutationPossible(zoneId, mutationId)
		local has = possible and found[mutationId] == true
		Kit.make("Frame", {
			Name = mutationId,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (i - 2.5) * 24, 1, -12),
			Size = if possible then UDim2.fromOffset(14, 14) else UDim2.fromOffset(10, 3),
			BackgroundColor3 = if has then Mutations.defs[mutationId].color else Kit.colors.ink,
			Parent = card,
		}, {
			Kit.corner(7),
			Kit.make(
				"UIStroke",
				{ Color = if has then Kit.colors.white else Kit.colors.gray, Thickness = 1.5 }
			),
		})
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
		Color = Kit.colors.paperDark,
		Size = UDim2.fromOffset(CELL.X, CELL.Y),
		Parent = parent,
	}, onClick)
	local border = button:FindFirstChild("UIStroke") :: UIStroke
	border.Color = if entry then rarity.color else Kit.colors.ink
	border.Thickness = if entry then 4 else 3

	FishIcon.new({
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 0, 72),
		Parent = button,
	}, speciesId, { silhouette = entry == nil })

	Kit.label({
		Text = if entry then def.name else "???",
		Position = UDim2.fromOffset(4, 76),
		Size = UDim2.new(1, -8, 0, if entry then 46 else 24),
		Parent = button,
	})
	if not entry then
		Kit.label({
			Text = rarity.name,
			TextColor3 = rarity.color,
			Position = UDim2.fromOffset(4, 100),
			Size = UDim2.new(1, -8, 0, 22),
			Parent = button,
		})
	end
	local when = BookMath.whenShort(def.when)
	if when then
		Kit.label({
			Text = when,
			BackgroundTransparency = 0.15,
			BackgroundColor3 = Kit.colors.ink,
			TextColor3 = Kit.colors.gold,
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(66, 26),
			Parent = button,
		}).ZIndex =
			2
	end
	dots(button, zoneId, entry)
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
