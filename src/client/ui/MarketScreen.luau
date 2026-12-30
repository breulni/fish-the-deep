-- Screen "Market": the fish in your bag, sell them all or one by one, and mark the ones to keep.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Api = require(Client.Api)
local FishIcon = require(script.Parent.FishIcon)
local FishMath = require(Shared.FishMath)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)

local MarketScreen = {}

local PAGE = 30 -- a bag holds up to 250 fish, far too many rows to build at once
local ACCENT = Kit.accents.brass

local gui: ScreenGui? = nil
local refresh: (() -> ())? = nil

local function close()
	Store.set("screen", nil)
end

local function row(parent: Instance, fish, value: number, chosen: boolean, order: number, pick: () -> ())
	local rarity = Rarity.defs[Species.defs[fish.s].rarity]
	local button = Kit.make("TextButton", {
		Name = "Fish" .. fish.u,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Kit.colors.surface,
		BackgroundTransparency = if chosen then 0 else 0.45,
		Size = UDim2.new(1, -16, 0, 72),
		LayoutOrder = order,
		Parent = parent,
	}, { Kit.corner(8), if chosen then Kit.stroke(ACCENT, 0.2) else Kit.stroke(nil, 0.9) })
	-- Rarity is the one colour in a row: a thin bar and the fish.
	Kit.make("Frame", {
		BackgroundColor3 = rarity.color,
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(0, 3, 1, -28),
		Parent = button,
	})
	local picture = Kit.icon(button, "fish", 40, rarity.color)
	picture.Position = UDim2.fromOffset(16, 16)
	if fish.k then
		local mark = Kit.icon(button, "keep", 24, ACCENT)
		mark.AnchorPoint, mark.Position = Vector2.new(1, 0.5), UDim2.new(1, -110, 0.5, 0)
	end
	Kit.label({
		Text = FishMath.fullName(fish),
		FontFace = Kit.fontStrong,
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
		Position = UDim2.fromOffset(66, 8),
		Size = UDim2.new(1, -206, 0, 30),
		Parent = button,
	})
	Kit.label({
		Text = `{Format.weight(fish.w)}, {string.lower(rarity.name)}`,
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(66, 40),
		Size = UDim2.new(1, -176, 0, 26),
		Parent = button,
	})
	Kit.label({
		Text = Format.short(value),
		FontFace = Kit.fontStrong,
		TextSize = 26,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(96, 40),
		Parent = button,
	})
	button.Activated:Connect(pick)
end

local function build()
	local root
	root, gui = Kit.screen("Market", 20)
	Kit.backdrop({ Parent = root })
	local content = Kit.panel(root, "Fish Market", Vector2.new(860, 548), close, ACCENT)

	local info = Kit.label({
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(4, 0),
		Size = UDim2.new(1, -8, 0, 30),
		Parent = content,
	})
	local list = Kit.scroll({
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(0, 500, 1, -134),
		Parent = content,
	})
	Kit.make(
		"UIListLayout",
		{ SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = list }
	)
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), Parent = list })
	local empty = Kit.label({
		Text = "Your bag is empty.\nGo catch some fish!",
		TextSize = 26,
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(0, 100),
		Size = UDim2.fromOffset(500, 90),
		Parent = content,
	})

	local detail = Kit.card({
		Position = UDim2.fromOffset(514, 36),
		Size = UDim2.new(1, -514, 1, -40),
		Parent = content,
	})

	local page, selected, sure = 1, nil, false
	local data = nil

	local function price(fish): number
		return FishMath.value(fish) * (if data.flags.doubleSell then 2 else 1)
	end

	local previousPage, nextPage, pageText
	local sellAll = Kit.button({
		Name = "SellAll",
		Text = "Sell all",
		TextSize = 26,
		Kind = "primary",
		Accent = ACCENT,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.fromOffset(300, 86),
		Parent = content,
	}, function()
		local ok, result = Api.try("sell")
		if ok then
			Store.toast(`Sold {result.count} fish for {Format.commas(result.coins)} coins!`, "good")
		end
	end)

	local shownDetail = nil
	local function showDetail()
		local fish = nil
		for _, item in data.fish do
			if item.u == selected then
				fish = item
			end
		end
		local key = if fish then `{fish.u} {fish.k} {sure} {data.flags.doubleSell}` else "none"
		if key == shownDetail then
			return
		end
		shownDetail = key
		Kit.clear(detail)
		if not fish then
			Kit.label({
				Text = "Tap a fish to keep it\nor sell it on its own.\n\nFish you keep are never\nsold by Sell all.",
				TextColor3 = Kit.colors.soft,
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -20, 1, 0),
				Parent = detail,
			})
			return
		end
		local rarity = Rarity.defs[Species.defs[fish.s].rarity]
		Kit.glow({
			Position = UDim2.new(0.5, 0, 0, 62),
			Size = UDim2.new(1, 0, 0, 124),
			Parent = detail,
		}, rarity.color, 0.3)
		FishIcon.new(
			{ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 116), Parent = detail },
			fish.s,
			{ mutation = fish.m, spin = not GuiService.ReducedMotionEnabled }
		)
		Kit.title({
			Text = FishMath.fullName(fish),
			TextSize = 28,
			TextColor3 = rarity.color,
			Position = UDim2.fromOffset(6, 126),
			Size = UDim2.new(1, -12, 0, 38),
			Parent = detail,
		})
		Kit.label({
			Text = `{Format.weight(fish.w)}, {Format.commas(price(fish))} coins`,
			Position = UDim2.fromOffset(6, 165),
			Size = UDim2.new(1, -12, 0, 30),
			Parent = detail,
		})
		local id, kept = fish.u, fish.k == true
		Kit.button({
			Name = "Keep",
			Text = if kept then "Stop keeping" else "Keep",
			TextSize = 24,
			Position = UDim2.fromOffset(12, 206),
			Size = UDim2.new(1, -24, 0, 86),
			Parent = detail,
		}, function()
			Api.try("keep", { id = id, keep = not kept })
		end)
		Kit.button({
			Name = "SellOne",
			Text = if sure then "Sure? Sell it" else "Sell this one",
			TextSize = 24,
			Kind = if sure then "danger" else "plain",
			Position = UDim2.fromOffset(12, 300),
			Size = UDim2.new(1, -24, 0, 86),
			Parent = detail,
		}, function()
			-- A kept fish is a treasure: one extra tap.
			if kept and not sure then
				sure = true
				showDetail()
				return
			end
			local ok, result = Api.try("sell", { ids = { id } })
			if ok then
				Store.toast(`Sold for {Format.commas(result.coins)} coins!`, "good")
			end
		end)
	end

	local function show()
		data = Store.get("profile")
		if not data then
			return
		end
		local sorted = table.clone(data.fish)
		local values = {}
		local total, count = 0, 0
		for _, fish in sorted do
			values[fish] = price(fish)
			if not fish.k then
				total += values[fish]
				count += 1
			end
		end
		table.sort(sorted, function(a, b)
			if values[a] ~= values[b] then
				return values[a] > values[b]
			end
			return a.u < b.u
		end)
		local pages = math.max(1, math.ceil(#sorted / PAGE))
		page = math.clamp(page, 1, pages)

		info.Text = `Bag {#data.fish} / {data.bagSize}`
			.. (if data.flags.doubleSell then "      2x Sell is on: double coins" else "")
		info.TextColor3 = if data.flags.doubleSell then Kit.colors.gold else Kit.colors.white
		Kit.clear(list)
		for index = (page - 1) * PAGE + 1, math.min(page * PAGE, #sorted) do
			local fish = sorted[index]
			row(list, fish, values[fish], fish.u == selected, index, function()
				selected, sure = fish.u, false
				show()
			end)
		end
		empty.Visible = #sorted == 0
		Kit.setButton(
			sellAll,
			if count > 0 then `Sell all  +{Format.commas(total)}` else "Nothing to sell",
			nil,
			count > 0
		)
		previousPage.Visible, nextPage.Visible, pageText.Visible = pages > 1, pages > 1, pages > 1
		pageText.Text = `{page} / {pages}`
		showDetail()
	end

	local function turn(by: number)
		page += by
		list.CanvasPosition = Vector2.zero
		show()
	end
	local function pageButton(icon: string, x: number, by: number)
		return Kit.iconButton(
			{
				Kind = "plain",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, x, 1, -4),
				Size = UDim2.fromOffset(62, 86),
				Parent = content,
			},
			icon,
			26,
			function()
				turn(by)
			end
		)
	end
	previousPage = pageButton("left", 310, -1)
	nextPage = pageButton("right", 438, 1)
	pageText = Kit.label({
		Text = "",
		FontFace = Kit.fontStrong,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 374, 1, -4),
		Size = UDim2.fromOffset(62, 86),
		Parent = content,
	})

	refresh = show
	show()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = sellAll
	end
end

function MarketScreen.start()
	Store.observe("screen", function(name)
		if name == "Market" and not gui then
			build()
		elseif name ~= "Market" and gui then
			local selection = GuiService.SelectedObject
			if selection and selection:IsDescendantOf(gui) then
				GuiService.SelectedObject = nil
			end
			gui:Destroy()
			gui, refresh = nil, nil
		end
	end)
	Store.on("profile", function()
		if refresh then
			refresh()
		end
	end)
end

return MarketScreen
