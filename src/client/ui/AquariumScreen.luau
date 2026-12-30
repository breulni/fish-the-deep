-- Your tank: place fish from the bag, take them back, buy slots and change the theme.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local Aquarium = require(Shared.config.Aquarium)
local FishIcon = require(script.Parent.FishIcon)
local FishMath = require(Shared.FishMath)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Store = require(script.Parent.Parent.Store)

local AquariumScreen = {}

local ACCENT = Kit.accents.sea
local CARD = Vector2.new(180, 196)
local PAGE = 10 -- every fish picture is a 3D view, so a phone only draws a few at a time

-- A card with a fish picture that is only rebuilt when another fish moves in.
local function fishCard(parent: Instance, order: number, onTap: () -> ())
	local button = Kit.button({
		Text = "",
		Kind = "glass",
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		LayoutOrder = order,
		Parent = parent,
	}, onTap)
	-- Every slot is a small lit window into the tank.
	local glow = Kit.glow({
		Position = UDim2.new(0.5, 0, 0, 52),
		Size = UDim2.new(1, 0, 0, 104),
		Parent = button,
	}, ACCENT, 0.26)
	local iconSlot = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.new(1, -16, 0, 92),
		Parent = button,
	})
	local function label(y: number, height: number, size: number): TextLabel
		return Kit.label({
			Text = "",
			TextSize = size,
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.new(1, -12, 0, height),
			Parent = button,
		})
	end
	local name = label(98, 30, 22)
	name.FontFace = Kit.fontStrong
	Kit.fit(name, 22)
	local weight = label(127, 26, 22)
	weight.TextColor3 = Kit.colors.soft
	local action = label(161, 28, 22)
	action.TextColor3 = ACCENT
	Kit.line({ Position = UDim2.fromOffset(16, 156), Size = UDim2.new(1, -32, 0, 1), Parent = button })
	local plus = Kit.icon(button, "plus", 44, ACCENT)
	plus.AnchorPoint, plus.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0, 54)
	local shown = ""

	local function set(fish: any, actionText: string)
		local def = fish and Species.defs[fish.s]
		local key = if def then fish.s .. (fish.m or "") else ""
		if key ~= shown then
			shown = key
			Kit.clear(iconSlot)
			if def then
				FishIcon.new(
					{ Size = UDim2.fromScale(1, 1), Parent = iconSlot },
					fish.s,
					{ mutation = fish.m }
				)
			end
		end
		plus.Visible = def == nil
		glow.BackgroundColor3 = if def then Rarity.defs[def.rarity].color else ACCENT
		name.Text = if def then def.name else "Empty"
		name.TextColor3 = if def then Rarity.defs[def.rarity].color else Kit.colors.soft
		-- The mutation stands beside the weight: a longer name would shrink too far on a phone.
		local mutation = fish and fish.m and Mutations.defs[fish.m]
		weight.Text = if not def
			then ""
			elseif mutation then `{mutation.name}, {Format.weight(fish.w)}`
			else Format.weight(fish.w)
		weight.TextColor3 = if mutation then mutation.color else Kit.colors.soft
		action.Text = actionText
	end
	return button, set
end

local function grid(parent: Instance)
	Kit.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(CARD.X, CARD.Y),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
	-- Room for the outlines, which a scrolling frame would cut off.
	Kit.padding(4).Parent = parent
end

function AquariumScreen.start()
	local root, gui = Kit.screen("Aquarium", 20)
	gui.Enabled = false
	local function close()
		Store.set("screen", nil)
	end
	Kit.backdrop({ Parent = root }).Activated:Connect(close)
	local content, panel = Kit.panel(root, "Aquarium", Vector2.new(1000, 580), close, ACCENT)

	local function aquarium(): any
		local profile = Store.get("profile")
		return profile and profile.aquarium
	end

	local tank =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = content })
	local slots = Kit.scroll({ Size = UDim2.new(1, 0, 1, -130), Parent = tank })
	grid(slots)

	local buySlot = Kit.button({
		Text = "",
		Kind = "primary",
		Accent = ACCENT,
		Position = UDim2.new(0, 0, 1, -92),
		Size = UDim2.fromOffset(240, 86),
		Parent = tank,
	}, function()
		Api.try("aquariumBuySlot")
	end)
	Kit.title({
		Text = "THEME",
		TextSize = 24,
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 258, 1, -126),
		Size = UDim2.fromOffset(200, 28),
		Parent = tank,
	})
	local themes = Kit.scroll({
		Position = UDim2.new(0, 254, 1, -96),
		Size = UDim2.new(1, -254, 0, 100),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 3,
		Parent = tank,
	})
	Kit.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = themes,
	})
	Kit.padding(4).Parent = themes

	-- The bag chooser lies over the tank while a slot is being filled.
	local picker = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = content,
	})
	local choosing = nil :: number?
	local page = 1
	local refresh: () -> ()

	local function stopChoosing()
		choosing = nil
		refresh()
	end

	Kit.button({
		Text = "Back",
		TextSize = 24,
		Size = UDim2.fromOffset(180, 86),
		Parent = picker,
	}, stopChoosing)
	local pickerTitle = Kit.title({
		Text = "",
		TextSize = 28,
		Position = UDim2.fromOffset(190, 0),
		Size = UDim2.new(1, -400, 0, 86),
		Parent = picker,
	})
	local function pageButton(icon: string, x: number, step: number): TextButton
		return Kit.iconButton(
			{
				Kind = "plain",
				Position = UDim2.new(1, x, 0, 0),
				Size = UDim2.fromOffset(92, 86),
				Parent = picker,
			},
			icon,
			28,
			function()
				page += step
				refresh()
			end
		)
	end
	local previous = pageButton("left", -200, -1)
	local following = pageButton("right", -96, 1)
	local choices = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 1, -90),
		Parent = picker,
	})
	grid(choices)

	local choiceCards = {}
	for index = 1, PAGE do
		local entry = {}
		entry.button, entry.set = fishCard(choices, index, function()
			local slot, fish = choosing, entry.fish
			if slot and fish and Api.try("aquariumPlace", { id = fish.u, slot = slot }) then
				stopChoosing()
			end
		end)
		choiceCards[index] = entry
	end

	local slotCards = {}
	local function slotCard(slot: number)
		if not slotCards[slot] then
			local entry = {}
			entry.button, entry.set = fishCard(slots, slot, function()
				local data = aquarium()
				if not data then
					return
				end
				if data.fish[tostring(slot)] then
					Api.try("aquariumTake", { slot = slot })
				else
					choosing, page = slot, 1
					refresh()
				end
			end)
			slotCards[slot] = entry
		end
		return slotCards[slot]
	end

	local themeButtons = {}
	for order, id in Aquarium.THEMES do
		local def = Aquarium.themes[id]
		themeButtons[id] = Kit.button({
			Text = def.name,
			Accent = ACCENT,
			Size = UDim2.fromOffset(190, 86),
			LayoutOrder = order,
			Parent = themes,
		}, function()
			local data = aquarium()
			if not data then
				return
			end
			if data.themes[id] then
				Api.try("aquariumTheme", { id = id })
			elseif (def.price or 0) > 0 then
				Api.try("aquariumBuyTheme", { id = id })
			else
				-- Themes without a coin price come with a shop product.
				Store.set("shopTab", "Premium")
				Store.set("screen", "Shop")
			end
		end)
	end

	function refresh()
		local data = aquarium()
		tank.Visible = choosing == nil
		picker.Visible = choosing ~= nil
		local count = if data then data.slots else 0
		for slot = 1, math.max(count, #slotCards) do
			local entry = slotCard(slot)
			entry.button.Visible = slot <= count
			local fish = data and data.fish[tostring(slot)]
			entry.set(fish, if fish then "Take back" else "Add fish")
		end

		if not data then
			Kit.setButton(buySlot, "Loading...", nil, false)
		elseif count >= Aquarium.MAX_SLOTS then
			Kit.setButton(buySlot, "All slots open", nil, false)
		else
			local price = Format.short(Aquarium.slotPrice(count))
			Kit.setButton(buySlot, "New slot\n" .. price .. " coins", nil, true)
		end

		for id, button in themeButtons do
			local def = Aquarium.themes[id]
			local used = data ~= nil and data.theme == id
			local state = if used
				then "In use"
				elseif data and data.themes[id] then "Use"
				elseif (def.price or 0) > 0 then Format.short(def.price) .. " coins"
				else "In the shop"
			Kit.setButton(button, def.name .. "\n" .. state, "plain", true)
			Kit.markButton(button, used, ACCENT)
		end

		if choosing then
			local profile = Store.get("profile")
			local bag = table.clone(profile and profile.fish or {})
			table.sort(bag, function(a, b)
				local left, right = FishMath.value(a), FishMath.value(b)
				return if left == right then a.u < b.u else left > right
			end)
			local pages = math.max(1, math.ceil(#bag / PAGE))
			page = math.clamp(page, 1, pages)
			pickerTitle.Text = if #bag == 0
				then "Your bag is empty. Go fishing!"
				else "Pick a fish (" .. page .. " / " .. pages .. ")"
			previous.Visible = pages > 1
			following.Visible = pages > 1
			for index, entry in choiceCards do
				entry.fish = bag[(page - 1) * PAGE + index]
				entry.button.Visible = entry.fish ~= nil
				if entry.fish then
					entry.set(entry.fish, "Place")
				end
			end
		end
	end

	Store.on("profile", function()
		if gui.Enabled then
			refresh()
		end
	end)
	Store.observe("screen", function(screen)
		local open = screen == "Aquarium"
		if open == gui.Enabled then
			return
		end
		gui.Enabled = open
		if open then
			choosing = nil
			refresh()
			Kit.popIn(panel)
		end
	end)
end

return AquariumScreen
