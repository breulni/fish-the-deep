-- The always visible part: coins, level, bag, menu buttons, the big cast button and the bait selector.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Api = require(Client.Api)
local Controls = require(Client.Controls)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Kit = require(script.Parent.Kit)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)
local Zones = require(Shared.config.Zones)

local Hud = {}
-- Buttons the tutorial can point at: cast, Shop and the other menu names.
Hud.targets = {} :: { [string]: GuiObject }

local MENU = {
	{ "Book", "book", Color3.fromRGB(36, 140, 240) },
	{ "Quests", "quests", Color3.fromRGB(240, 130, 50) },
	{ "Shop", "shop", Color3.fromRGB(38, 178, 118) },
	{ "Map", "map", Color3.fromRGB(150, 96, 230) },
	{ "Daily", "daily", Color3.fromRGB(226, 76, 130) },
	{ "Aquarium", "aquarium", Color3.fromRGB(22, 150, 176) },
}
local BAIT_COLORS = {
	Worm = Color3.fromRGB(240, 130, 140),
	Shrimp = Color3.fromRGB(72, 236, 228),
	Lucky = Color3.fromRGB(96, 226, 110),
	Radiant = Color3.fromRGB(255, 210, 70),
}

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

local function stats(root: Frame)
	local card = Kit.glass({
		Name = "Stats",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(236, 136),
		Parent = root,
	})

	local coin = Kit.icon(card, "coin", 38)
	coin.Position = UDim2.fromOffset(10, 8)
	local coins = Kit.title({
		Name = "Coins",
		Text = "0",
		TextSize = 34,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(58, 7),
		Size = UDim2.new(1, -66, 0, 40),
		Parent = card,
	})

	local level = Kit.title({
		Name = "Level",
		Text = "Lv 1",
		TextSize = 24,
		TextColor3 = Kit.colors.glow,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 52),
		Size = UDim2.fromOffset(70, 30),
		Parent = card,
	})
	local _, setXp = Kit.bar(
		{ Position = UDim2.fromOffset(84, 54), Size = UDim2.new(1, -94, 0, 26), Parent = card },
		Kit.colors.blue
	)

	local bagIcon = Kit.icon(card, "bag", 36, Kit.colors.soft)
	bagIcon.Position = UDim2.fromOffset(14, 90)
	local bag = Kit.title({
		Name = "Bag",
		Text = "",
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(58, 90),
		Size = UDim2.new(1, -66, 0, 36),
		Parent = card,
	})

	local shown = Instance.new("NumberValue")
	shown.Changed:Connect(function(value)
		coins.Text = Format.commas(math.floor(value + 0.5))
	end)
	local previous, first = 0, true

	return function(data)
		if first then
			shown.Value, first = data.coins, false
			coins.Text = Format.commas(data.coins)
		elseif data.coins ~= previous then
			local info = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(shown, info, { Value = data.coins }):Play()
			if data.coins > previous then
				Kit.bump(coin, 1.35)
			end
		end
		previous = data.coins
		level.Text = "Lv " .. data.level
		if data.xpNeed > 0 then
			setXp(data.xp / data.xpNeed, `{Format.short(data.xp)} / {Format.short(data.xpNeed)}`)
		end
		local count, size = #data.fish, data.bagSize
		local color = if count >= size
			then Kit.colors.red
			elseif count >= size * 0.8 then Kit.colors.orange
			else Kit.colors.white
		bag.Text = `{count} / {size}` .. (if count >= size then "  FULL" else "")
		bag.TextColor3 = color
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
		local name, icon, color = entry[1], entry[2], entry[3]
		local column, row = (index - 1) % 2, (index - 1) // 2
		local button = Kit.button({
			Name = name,
			Text = "",
			Color = color,
			Size = UDim2.fromOffset(98, 86),
			Position = UDim2.fromOffset(8 + column * 104, 150 + row * 92),
			Parent = root,
		}, function()
			Store.set("screen", if Store.get("screen") == name then nil else name)
		end)
		local picture = Kit.icon(button, icon, 46)
		picture.AnchorPoint = Vector2.new(0.5, 0)
		picture.Position = UDim2.new(0.5, 0, 0, 5)
		Kit.title({
			Text = name,
			TextSize = 22,
			Position = UDim2.fromOffset(0, 53),
			Size = UDim2.new(1, 0, 0, 24),
			Parent = button,
		})
		local dot = Kit.make("Frame", {
			Name = "Dot",
			BackgroundColor3 = Kit.colors.red,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.fromOffset(24, 24),
			Visible = false,
			ZIndex = 5,
			Parent = button,
		}, { Kit.corner(12), Kit.stroke(Kit.colors.white, 3) })
		dots[name] = dot
		Hud.targets[name] = button
	end
	return root,
		function(data)
			local waiting = claimable(data)
			for name, dot in dots do
				local show = waiting[name] == true
				if show and not dot.Visible then
					Kit.pulse(dot, 1.25)
				end
				dot.Visible = show
			end
		end
end

local function castButton(root: Frame)
	local button = Kit.button({
		Name = "Cast",
		Text = "",
		Color = Kit.colors.green,
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(172, 172),
		Parent = root,
	})
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	button.Gloss.Visible = false
	local edge = button:FindFirstChildOfClass("UIStroke")
	edge.Color, edge.Thickness = Kit.colors.glow, 5
	local label = Kit.title({
		Text = "CAST",
		TextSize = 44,
		Size = UDim2.new(1, -16, 0, 100),
		Position = UDim2.fromOffset(8, 28),
		Parent = button,
	})
	local hint = Kit.title({
		Text = "",
		TextSize = 22,
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.fromOffset(0, 114),
		Parent = button,
	})
	Controls.bindCast(button)
	Hud.targets.cast = button

	local function layout()
		local input = UserInputService.PreferredInput
		-- On a phone the corner belongs to the jump button.
		local right = if input == Enum.PreferredInput.Touch then -200 else -28
		button.Position = UDim2.new(1, right, 1, -20)
		hint.Text = if input == Enum.PreferredInput.KeyboardAndMouse
			then "F or click"
			elseif input == Enum.PreferredInput.Gamepad then "Press X"
			else ""
		label.Position = UDim2.fromOffset(8, if hint.Text == "" then 36 else 26)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()

	return function(phase: string, open: boolean)
		button.Visible = not open and phase ~= "reel" and phase ~= "landing"
		local waiting = phase == "waiting"
		label.Text = if waiting then "REEL IN" elseif phase == "casting" then "..." else "CAST"
		label.TextSize = if waiting then 36 else 44
		button.BackgroundColor3 = if waiting then Kit.colors.orange else Kit.colors.green
	end
end

local function baitSelector(root: Frame)
	local button = Kit.button({
		Name = "Bait",
		Text = "",
		Color = Kit.colors.paperDark,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(268, 88),
		Parent = root,
	})
	local edge = button:FindFirstChildOfClass("UIStroke")
	edge.Color, edge.Thickness = Kit.colors.glow, 2
	local swatch = Kit.make("Frame", {
		Position = UDim2.fromOffset(14, 18),
		Size = UDim2.fromOffset(46, 46),
		Parent = button,
	}, { Kit.corner(23), Kit.stroke() })
	local worm = Kit.icon(swatch, "fish", 34, Kit.colors.ink)
	worm.Position = UDim2.fromOffset(6, 6)
	local name = Kit.title({
		Text = "",
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(72, 12),
		Size = UDim2.new(1, -80, 0, 28),
		Parent = button,
	})
	local amount = Kit.title({
		Text = "",
		TextSize = 22,
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(72, 44),
		Size = UDim2.new(1, -80, 0, 28),
		Parent = button,
	})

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
		swatch.BackgroundColor3 = BAIT_COLORS[data.bait]
		name.Text = bait.name
		amount.Text = (if bait.endless then "Endless" else "x " .. (data.baits[data.bait] or 0))
			.. "   (swap)"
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
