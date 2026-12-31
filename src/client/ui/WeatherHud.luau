-- Middle top: where you are, what the sky does and which server event is running.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Events = require(Shared.config.Events)
local Kit = require(script.Parent.Kit)
local Store = require(script.Parent.Parent.Store)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local WeatherHud = {}

local SKY = {
	sun = Color3.fromRGB(240, 208, 138),
	moon = Color3.fromRGB(190, 204, 230),
	fullMoon = Color3.fromRGB(246, 230, 180),
	rain = Color3.fromRGB(150, 186, 208),
}

local function effects(def): string
	local parts = {}
	if def.bite < 1 then
		table.insert(parts, `Bites {math.floor((1 - def.bite) * 100 + 0.5)}% faster`)
	end
	if def.mutation then
		table.insert(parts, `{def.mutation}x mutations`)
	end
	-- Two effects fit on one line.
	if #parts < 2 then
		table.insert(parts, `+{def.luck}% luck`)
	end
	return table.concat(parts, ", ")
end

-- The name of a place you just reached, large over the world between two thin lines that open up.
local function placeTitle(root: Frame): (string, Color3) -> ()
	local holder = Kit.make("Frame", {
		Name = "ZoneTitle",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 214),
		Size = UDim2.fromOffset(640, 92),
		Visible = false,
		Parent = root,
	})
	local label = Kit.title({
		TextSize = 60,
		TextWrapped = false,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	local shadow = Kit.shade(label)
	local rules = {}
	for index = 0, 1 do
		rules[index + 1] = Kit.line({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, index),
			Size = UDim2.new(1, 0, 0, 2),
			Parent = holder,
		}, Kit.accents.brass, 0)
		Kit.fade("ends").Parent = rules[index + 1]
	end

	local showing = 0
	return function(text: string, color: Color3)
		showing += 1
		local mine = showing
		label.Text = string.upper(text)
		label.TextColor3 = color:Lerp(Kit.colors.white, 0.72)
		local still = GuiService.ReducedMotionEnabled
		local function fade(to: number, seconds: number)
			local info = TweenInfo.new(if still then 0 else seconds, Enum.EasingStyle.Quad)
			TweenService:Create(label, info, { TextTransparency = to }):Play()
			TweenService:Create(shadow, info, { Transparency = math.max(to, 0.25) }):Play()
			for _, rule in rules do
				TweenService:Create(rule, info, { BackgroundTransparency = to }):Play()
			end
		end
		holder.Visible = true
		label.TextTransparency, shadow.Transparency = 1, 1
		for _, rule in rules do
			rule.BackgroundTransparency = 1
			rule.Size = UDim2.new(if still then 0.9 else 0.3, 0, 0, 2)
			local open = TweenInfo.new(if still then 0 else 1.4, Enum.EasingStyle.Quad)
			TweenService:Create(rule, open, { Size = UDim2.new(0.9, 0, 0, 2) }):Play()
		end
		fade(0, 0.7)
		task.delay(2.8, function()
			if showing == mine then
				fade(1, 0.9)
			end
		end)
		task.delay(3.8, function()
			if showing == mine then
				holder.Visible = false
			end
		end)
	end
end

function WeatherHud.start()
	local root = Kit.screen("WeatherHud", 5)

	local top = Kit.glass({
		Name = "Where",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = root,
	})
	Kit.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
		Parent = top,
	})
	Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 18), Parent = top })
	local symbol = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(28, 28),
		LayoutOrder = 1,
		Parent = top,
	})
	local where = Kit.title({
		Text = "",
		TextSize = 24,
		TextWrapped = false,
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Parent = top,
	})

	local banner = Kit.glass({
		Name = "Event",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 58),
		Size = UDim2.fromOffset(400, 62),
		Visible = false,
		Parent = root,
	})
	local accent = Kit.line({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, -20, 0, 2),
		Parent = banner,
	}, Kit.accents.brass, 0)
	Kit.fade("ends").Parent = accent
	local headline = Kit.title({
		Text = "",
		TextSize = 24,
		TextColor3 = Kit.accents.brass,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -110, 0, 30),
		Position = UDim2.fromOffset(16, 3),
		Parent = banner,
	})
	local clock = Kit.label({
		Text = "",
		FontFace = Kit.fontStrong,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(80, 30),
		Position = UDim2.new(1, -16, 0, 3),
		Parent = banner,
	})
	local detail = Kit.label({
		Text = "",
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -32, 0, 25),
		Position = UDim2.fromOffset(16, 32),
		Parent = banner,
	})
	Kit.fit(detail, 22)

	local showTitle = placeTitle(root)
	local lastZone, lastSymbol
	local function update()
		local state = WorldState.read()
		local zone = Store.get("zone")
		local zoneId = if zone then zone.id else Zones.ORDER[1]
		local def = Zones.defs[zoneId]
		where.Text = string.upper(def.name)
		if zoneId ~= lastZone and zone then
			lastZone = zoneId
			showTitle(def.name, def.color)
		end

		local kind = if state.rain and not (zone and zone.deep)
			then "rain"
			elseif state.fullMoon then "fullMoon"
			elseif state.night then "moon"
			else "sun"
		if kind ~= lastSymbol then
			lastSymbol = kind
			Kit.clear(symbol)
			Kit.icon(symbol, kind, 28, SKY[kind])
		end

		top.Visible = Store.get("monster") == nil -- its name and health stand here
		local event = state.eventId and Events.defs[state.eventId]
		local left = math.ceil(state.eventEndsAt - workspace:GetServerTimeNow())
		banner.Visible = event ~= nil and left > 0 and not Store.fighting()
		if event and left > 0 then
			headline.Text = event.name
			clock.Text = string.format("%d:%02d", left // 60, left % 60)
			local text = effects(event)
			local there = state.eventZone and Zones.defs[state.eventZone]
			if there and state.eventZone ~= zoneId then
				text ..= " in " .. there.name
			end
			detail.Text = text
		end
	end

	Store.on("zone", update)
	Store.on("fishing", update) -- the fight needs the room of the event banner
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn("[WeatherHud]", err)
			end
			task.wait(0.5)
		end
	end)
end

return WeatherHud
