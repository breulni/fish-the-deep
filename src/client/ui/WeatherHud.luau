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

local function shape(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	round: boolean?
)
	local frame = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		Parent = parent,
	})
	if round then
		Kit.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = frame })
	end
	return frame
end

-- Symbols are drawn with frames in a 36 x 36 box.
local symbols = {}

function symbols.sun(box: Frame)
	for i = 0, 3 do
		shape(box, 18, 18, 36, 4, Kit.colors.gold, true).Rotation = i * 45
	end
	shape(box, 18, 18, 24, 24, Kit.colors.paper, true)
	shape(box, 18, 18, 18, 18, Kit.colors.gold, true)
end

function symbols.moon(box: Frame)
	shape(box, 18, 18, 30, 30, Color3.fromRGB(215, 228, 255), true)
	shape(box, 26, 12, 24, 24, Kit.colors.paper, true)
end

function symbols.fullMoon(box: Frame)
	local pale = Color3.fromRGB(255, 240, 185)
	shape(box, 18, 18, 30, 30, pale, true)
	local crater = Color3.fromRGB(230, 208, 140)
	shape(box, 13, 13, 8, 8, crater, true)
	shape(box, 23, 22, 10, 10, crater, true)
end

function symbols.rain(box: Frame)
	local cloud = Color3.fromRGB(205, 222, 240)
	shape(box, 12, 14, 16, 16, cloud, true)
	shape(box, 21, 10, 19, 19, cloud, true)
	shape(box, 27, 15, 14, 14, cloud, true)
	shape(box, 19, 18, 24, 9, cloud, true)
	for i = 0, 2 do
		shape(box, 10 + i * 8, 29, 4, 11, Kit.colors.glow, true).Rotation = 20
	end
end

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

local function pill(root: Frame, props): Frame
	local p = {
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Kit.colors.paper,
		BackgroundTransparency = 0.1,
		Parent = root,
	}
	for key, value in props do
		p[key] = value
	end
	return Kit.make("Frame", p, { Kit.corner(18), Kit.stroke() })
end

function WeatherHud.start()
	local root = Kit.screen("WeatherHud", 5)

	local top = pill(root, {
		Name = "Where",
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
	})
	Kit.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
		Parent = top,
	})
	Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 18), Parent = top })
	local symbol = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(36, 36),
		LayoutOrder = 1,
		Parent = top,
	})
	local where = Kit.title({
		Text = "",
		TextSize = 26,
		TextWrapped = false,
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Parent = top,
	})

	local banner = pill(root, {
		Name = "Event",
		Position = UDim2.new(0.5, 0, 0, 54),
		Size = UDim2.fromOffset(400, 54),
		Visible = false,
	})
	local headline = Kit.title({
		Text = "",
		TextSize = 24,
		TextColor3 = Kit.colors.glow,
		Size = UDim2.new(1, -16, 0, 27),
		Position = UDim2.fromOffset(8, 1),
		Parent = banner,
	})
	local detail = Kit.label({
		Text = "",
		TextSize = 22,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -16, 0, 25),
		Position = UDim2.fromOffset(8, 27),
		Parent = banner,
	})

	detail.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 16, Parent = detail })

	local big = Kit.title({
		Name = "ZoneTitle",
		Text = "",
		TextSize = 54,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 210),
		Size = UDim2.fromOffset(640, 70),
		Parent = root,
	})
	local outline = big:FindFirstChildOfClass("UIStroke") :: UIStroke
	outline.Transparency = 1

	local showing = 0
	local function showTitle(text: string, color: Color3)
		showing += 1
		local mine = showing
		big.Text = text
		big.TextColor3 = color:Lerp(Kit.colors.white, 0.45)
		local function fade(transparency: number, seconds: number)
			local info = TweenInfo.new(if GuiService.ReducedMotionEnabled then 0 else seconds)
			TweenService:Create(big, info, { TextTransparency = transparency }):Play()
			TweenService:Create(outline, info, { Transparency = transparency }):Play()
		end
		fade(0, 0.6)
		task.delay(2.6, function()
			if showing == mine then
				fade(1, 0.8)
			end
		end)
	end

	local lastZone, lastSymbol
	local function update()
		local state = WorldState.read()
		local zone = Store.get("zone")
		local zoneId = if zone then zone.id else Zones.ORDER[1]
		local def = Zones.defs[zoneId]
		where.Text = def.name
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
			symbols[kind](symbol)
		end

		local event = state.eventId and Events.defs[state.eventId]
		local left = math.ceil(state.eventEndsAt - workspace:GetServerTimeNow())
		banner.Visible = event ~= nil and left > 0
		if event and left > 0 then
			headline.Text = string.format("%s  %d:%02d", event.name, left // 60, left % 60)
			local text = effects(event)
			local there = state.eventZone and Zones.defs[state.eventZone]
			if there and state.eventZone ~= zoneId then
				text ..= " in " .. there.name
			end
			detail.Text = text
		end
	end

	Store.on("zone", update)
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
