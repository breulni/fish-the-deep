-- The always visible part: one strip with coins, level and bag, the menu buttons, the cast button and the bait.
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Api = require(Client.Api)
local Controls = require(Client.Controls)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Kit = require(script.Parent.Kit)
local Rail = require(script.Parent.Rail)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)
local Zones = require(Shared.config.Zones)

local Hud = {}
-- Buttons the tutorial can point at: cast, Shop and the other menu names.
Hud.targets = {} :: { [string]: GuiObject }

local MENU = {
	{ "Book", "book" },
	{ "Quests", "quests" },
	{ "Shop", "shop" },
	{ "Map", "map" },
	{ "Daily", "daily" },
	{ "Aquarium", "aquarium" },
}
local BAIT_COLORS = {
	Worm = Color3.fromRGB(206, 150, 134),
	Shrimp = Color3.fromRGB(124, 204, 198),
	Lucky = Color3.fromRGB(150, 200, 132),
	Radiant = Color3.fromRGB(240, 206, 120),
}
local FULL_COINS = 10000000 -- from here "12.3M" keeps the strip short

local function pageComplete(data, zoneId: string): boolean
	for _, speciesId in Species.byZone[zoneId] do
		if not data.index[speciesId] then
			return false
		end
	end
	return true
end

-- Which menu buttons have something waiting.
local function claimable(data): { [string]: boolean }
	local result = {}
	local quests = data.questsView
	if quests then
		result.Quests = quests.story ~= nil and quests.story.done == true
		for _, quest in quests.hunts or {} do
			result.Quests = result.Quests or quest.done == true
		end
	end
	local daily, today = data.dailyView, data.dailyQuestView
	result.Daily = (daily ~= nil and daily.canClaim == true)
		or (today ~= nil and today.done == true and not today.claimed)
	for _, zoneId in Zones.ORDER do
		if not data.pages[zoneId] and pageComplete(data, zoneId) then
			result.Book = true
		end
	end
	return result
end

-- One segment of the strip: as wide as what is in it.
local function segment(strip: Instance, name: string, order: number): Frame
	return Kit.make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		LayoutOrder = order,
		Parent = strip,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
end

local function number(parent: Instance, name: string, size: number, color: Color3): TextLabel
	return Kit.label({
		Name = name,
		Text = "",
		FontFace = Kit.fontStrong,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = false,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		LayoutOrder = 2,
		Parent = parent,
	})
end

local function stats(root: Frame)
	local strip = Kit.glass({
		Name = "Stats",
		Position = UDim2.fromOffset(8, 8),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 52),
		Parent = root,
	})
	Kit.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 14),
		Parent = strip,
	})
	Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 16), Parent = strip })
	for _, order in { 2, 4 } do
		Kit.line({ Size = UDim2.fromOffset(1, 26), LayoutOrder = order, Parent = strip }, nil, 0.78)
	end

	local money = segment(strip, "Money", 1)
	local coin = Kit.icon(money, "coin", 26, Kit.colors.gold)
	coin.LayoutOrder = 1
	local coins = number(money, "Coins", 26, Kit.colors.gold)

	-- The line under the level is the experience towards the next one.
	local rank = Kit.make("Frame", {
		Name = "Rank",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 70, 1, 0),
		LayoutOrder = 3,
		Parent = strip,
	})
	local level = Kit.title({
		Name = "Level",
		Text = "LV 1",
		TextSize = 24,
		Position = UDim2.fromOffset(0, 5),
		Size = UDim2.new(1, 0, 0, 32),
		Parent = rank,
	})
	local _, setXp = Kit.bar({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -9),
		Size = UDim2.new(1, 0, 0, 5),
		Parent = rank,
	}, Kit.accents.sea)

	local bagSegment = segment(strip, "BagSegment", 5)
	local bagIcon = Kit.icon(bagSegment, "bag", 26, Kit.colors.soft)
	bagIcon.LayoutOrder = 1
	local bag = number(bagSegment, "Bag", 24, Kit.colors.white)

	local function format(value: number): string
		return if value >= FULL_COINS then Format.short(value) else Format.commas(value)
	end
	local shown = Instance.new("NumberValue")
	shown.Changed:Connect(function(value)
		coins.Text = format(math.floor(value + 0.5))
	end)
	local previous, first = 0, true

	return function(data)
		if first then
			shown.Value, first = data.coins, false
			coins.Text = format(data.coins)
		elseif data.coins ~= previous then
			local info = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(shown, info, { Value = data.coins }):Play()
			if data.coins > previous then
				Kit.bump(coin, 1.2)
			end
		end
		previous = data.coins
		level.Text = "LV " .. data.level
		setXp(if data.xpNeed > 0 then data.xp / data.xpNeed else 1)
		local count, size = #data.fish, data.bagSize
		local color = if count >= size
			then Kit.colors.red
			elseif count >= size * 0.8 then Kit.accents.ember
			else Kit.colors.white
		bag.Text = if count >= size then "FULL" else `{count} / {size}`
		bag.TextColor3 = color
		Kit.tintIcon(bagIcon, if count >= size * 0.8 then color else Kit.colors.soft)
	end
end

local function menu(parent: Frame)
	local root = Kit.make("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = parent,
	})
	local dots = {}
	for index, entry in MENU do
		local name, icon = entry[1], entry[2]
		local button = Rail.button(root, index, name, icon, name, function()
			Store.set("screen", if Store.get("screen") == name then nil else name)
		end)
		dots[name] = Kit.make("Frame", {
			Name = "Dot",
			BackgroundColor3 = Kit.colors.gold,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -13, 0, 13),
			Size = UDim2.fromOffset(12, 12),
			Visible = false,
			ZIndex = 5,
			Parent = button,
		}, { Kit.corner(6), Kit.stroke(Kit.colors.gold, 0.6, 3) })
		Hud.targets[name] = button
	end
	return root,
		function(data)
			local waiting = claimable(data)
			for name, dot in dots do
				local show = waiting[name] == true
				if show and not dot.Visible then
					Kit.pulse(dot, 1.2)
				end
				dot.Visible = show
			end
		end
end

local function castButton(root: Frame)
	local button = Kit.button({
		Name = "Cast",
		Text = "",
		Kind = "glass",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(168, 168),
		Parent = root,
	})
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	local glow = Kit.glow({ Size = UDim2.fromScale(1, 1), Parent = button }, Kit.accents.brass, 0.34)
	Kit.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glow })
	-- The brass ring sits just inside the glass, like the rim of a reel.
	local rim = Kit.stroke(Kit.accents.brass, 0.1, 2)
	Kit.make("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -16, 1, -16),
		Parent = button,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(1, 0) }), rim })
	local hook = Kit.icon(button, "hook", 50, Kit.colors.white)
	hook.AnchorPoint = Vector2.new(0.5, 0)
	local label = Kit.title({
		Text = "CAST",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(1, -20, 0, 42),
		Parent = button,
	})
	local hint = Kit.label({
		Text = "",
		TextSize = 16,
		TextColor3 = Kit.colors.soft,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.new(1, -30, 0, 20),
		Parent = button,
	})
	Controls.bindCast(button)
	Hud.targets.cast = button

	Kit.onInput(function(touch, input)
		-- On a phone the corner belongs to the jump button.
		button.Position = UDim2.new(1, if touch then -200 else -28, 1, -20)
		hint.Text = if input == Enum.PreferredInput.KeyboardAndMouse
			then "F or click"
			elseif input == Enum.PreferredInput.Gamepad then "Press X"
			else ""
		local lift = if touch then 6 else 0
		hook.Position = UDim2.new(0.5, 0, 0, 27 + lift)
		label.Position = UDim2.new(0.5, 0, 0, 80 + lift)
	end)

	return function(phase: string, open: boolean)
		button.Visible = not open and phase ~= "reel" and phase ~= "landing"
		local waiting = phase == "waiting"
		label.Text = if waiting then "REEL IN" elseif phase == "casting" then "..." else "CAST"
		label.TextSize = if waiting then 30 else 36
		local color = if waiting then Kit.accents.ember else Kit.accents.brass
		rim.Color, glow.BackgroundColor3 = color, color
	end
end

local function baitSelector(root: Frame)
	local button = Kit.button({
		Name = "Bait",
		Text = "",
		Kind = "glass",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Parent = root,
	})
	local swatch = Kit.icon(button, "hook", 32)
	swatch.AnchorPoint, swatch.Position = Vector2.new(0, 0.5), UDim2.new(0, 16, 0.5, 0)
	local swap = Kit.icon(button, "swap", 26, Kit.colors.soft)
	swap.AnchorPoint, swap.Position = Vector2.new(1, 0.5), UDim2.new(1, -16, 0.5, 0)
	local function line(y: number, props: Kit.Props): TextLabel
		props.Text = ""
		props.TextWrapped = false
		props.TextXAlignment = Enum.TextXAlignment.Left
		props.AnchorPoint = Vector2.new(0, 0.5)
		props.Position = UDim2.new(0, 60, 0.5, y)
		props.Size = UDim2.new(1, -106, 0, 26)
		props.Parent = button
		return Kit.label(props)
	end
	local name = line(-13, { FontFace = Kit.fontStrong })
	local amount = line(13, { TextColor3 = Kit.colors.soft })
	Kit.onInput(function(touch)
		button.Size = UDim2.fromOffset(if touch then 276 else 240, if touch then 86 else 60)
		name.TextSize, amount.TextSize = if touch then 23 else 18, if touch then 22 else 16
		name.Position = UDim2.new(0, 60, 0.5, if touch then -13 else -10)
		amount.Position = UDim2.new(0, 60, 0.5, if touch then 14 else 11)
	end)

	local data = nil
	local busy = false
	button.Activated:Connect(function()
		if busy or not data then
			return
		end
		local start = table.find(Gear.BAITS, data.bait) or 1
		for offset = 1, #Gear.BAITS - 1 do
			local id = Gear.BAITS[(start + offset - 1) % #Gear.BAITS + 1]
			if Gear.baits[id].endless or (data.baits[id] or 0) > 0 then
				busy = true
				Api.try("equip", { kind = "bait", id = id })
				busy = false
				return
			end
		end
		Store.set("shopTab", "Bait")
		Store.set("screen", "Shop")
	end)

	return function(newData, phase: string, open: boolean)
		data = newData
		button.Visible = data ~= nil and not open and phase ~= "reel" and phase ~= "landing"
		if not data then
			return
		end
		local bait = Gear.baits[data.bait]
		Kit.tintIcon(swatch, BAIT_COLORS[data.bait])
		name.Text = bait.name
		amount.Text = if bait.endless then "Endless" else `{data.baits[data.bait] or 0} left`
	end
end

function Hud.start()
	local root = Kit.screen("Hud", 5)
	local top = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = root,
	})
	local showStats = stats(top)
	local menuFrame, showMenu = menu(top)
	local showCast, showBait = castButton(root), baitSelector(root)

	local function controls()
		local state = Store.get("fishing")
		local phase = if state then state.phase else "idle"
		local open = Store.get("screen") ~= nil
		-- During a fight the whole screen pulls, so the buttons would be dead anyway.
		menuFrame.Visible = phase ~= "reel"
		showCast(phase, open)
		showBait(Store.get("profile"), phase, open)
	end
	Store.observe("profile", function(data)
		if data then
			top.Visible = true
			showStats(data)
			showMenu(data)
		end
		controls()
	end)
	Store.on("fishing", controls)
	Store.on("screen", controls)
end

return Hud
