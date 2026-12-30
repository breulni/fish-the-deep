-- The depth map: five zones from sunny to dark, with what each needs and one button to go there or open it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Events = require(Shared.config.Events)
local Format = require(Shared.Format)
local Species = require(Shared.config.Species)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)
local Client = script.Parent.Parent
local Api = require(Client.Api)
local Store = require(Client.Store)
local Kit = require(script.Parent.Kit)

local MapScreen = {}

local ACCENT = Kit.accents.moon
local BAND_WIDTH = 720
local BAND_HEIGHT = 98
local BUTTON_WIDTH = 200

local function found(profile, zoneId: string): (number, number)
	local count = 0
	for _, speciesId in Species.byZone[zoneId] do
		if profile.index[speciesId] then
			count += 1
		end
	end
	return count, #Species.byZone[zoneId]
end

-- The first thing still missing to open a zone, in the order the server checks them.
local function missing(profile, zoneId: string): string?
	local zone = Zones.defs[zoneId]
	local previous = Zones.ORDER[zone.index - 1]
	if previous and not profile.zones[previous] then
		return `Unlock {Zones.defs[previous].name} first`
	elseif profile.level < zone.level then
		return `Reach level {zone.level}`
	elseif next(profile.boats) == nil then
		return "Buy a boat first"
	elseif profile.coins < zone.cost then
		return `{Format.commas(zone.cost - profile.coins)} more coins`
	end
	return nil
end

function MapScreen.start()
	local root, gui = Kit.screen("Map", 20)
	gui.Enabled = false
	Kit.backdrop({ Parent = root })
	local content, panel = Kit.panel(root, "Depth Map", Vector2.new(960, 590), function()
		Store.set("screen", nil)
	end, ACCENT)
	local bands = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, BAND_WIDTH, 1, 0),
		Parent = content,
	})
	local side = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(BAND_WIDTH + 10, 0),
		Size = UDim2.new(1, -(BAND_WIDTH + 10), 1, 0),
		Parent = content,
	})

	local eventLabels = {} -- [zoneId] = TextLabel
	local pending = false

	local function close()
		Store.set("screen", nil)
	end

	local function request(action: string, payload: { [string]: any }?): boolean
		if pending then
			return false
		end
		pending = true
		local ok = Api.try(action, payload)
		pending = false
		return ok
	end

	local function openShop(tab: string)
		Store.set("shopTab", tab)
		Store.set("screen", "Shop")
	end

	local function celebrate(zoneId: string)
		local holder = Kit.make("Frame", {
			Name = "Celebration",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			Parent = panel,
		})
		Kit.make("Frame", {
			BackgroundColor3 = Kit.colors.ink,
			BackgroundTransparency = 0.12,
			Size = UDim2.fromScale(1, 1),
			ZIndex = -1,
			Parent = holder,
		}, { Kit.corner(10) })
		Kit.rays(holder, Zones.defs[zoneId].color, 560)
		Kit.motes(holder, Zones.defs[zoneId].color, 30)
		local label = Kit.title({
			Text = `{string.upper(Zones.defs[zoneId].name)}\nIS NOW OPEN`,
			TextSize = 58,
			Size = UDim2.new(1, 0, 0, 160),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 2,
			Parent = holder,
		})
		Kit.popIn(label)
		task.delay(2.5, function()
			holder:Destroy()
		end)
	end

	local function updateEvents()
		local state = WorldState.read()
		local left = state.eventEndsAt - Workspace:GetServerTimeNow()
		local event = if state.eventId then Events.defs[state.eventId] else nil
		for zoneId, label in eventLabels do
			local active = event ~= nil and state.eventZone == zoneId and left > 0
			label.Visible = active
			if active then
				label.Text = `{event.name}  {Format.time(left)}`
			end
		end
	end

	local function band(profile, zoneId: string, here: boolean)
		local zone = Zones.defs[zoneId]
		local open = profile ~= nil and profile.zones[zoneId] == true
		-- Every band is a deeper layer of the same sea, tinted by the light of its zone.
		local deep = 0.5 + 0.09 * (zone.index - 1)
		local frame = Kit.card({
			BackgroundColor3 = zone.color:Lerp(Kit.colors.ink, deep),
			BackgroundTransparency = if open then 0.1 else 0.5,
			Position = UDim2.fromOffset(0, (zone.index - 1) * (BAND_HEIGHT + 4)),
			Size = UDim2.fromOffset(BAND_WIDTH, BAND_HEIGHT),
			Parent = bands,
		})
		Kit.make("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.35, 0.38, 0.46)),
			Parent = frame,
		})
		if here then
			local edge = frame:FindFirstChildOfClass("UIStroke") :: UIStroke
			edge.Color, edge.Transparency = ACCENT, 0.1
		end
		Kit.make("Frame", {
			BackgroundColor3 = zone.color,
			BackgroundTransparency = if open then 0.1 else 0.6,
			Position = UDim2.fromOffset(0, 16),
			Size = UDim2.new(0, 3, 1, -32),
			Parent = frame,
		})

		local textWidth = BAND_WIDTH - BUTTON_WIDTH - 36
		local function text(value: string, y: number, height: number, color: Color3?)
			Kit.label({
				Text = value,
				TextColor3 = color or Kit.colors.soft,
				Size = UDim2.fromOffset(textWidth, height),
				Position = UDim2.fromOffset(16, y),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Parent = frame,
			})
		end

		local heading = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(16, 3),
			Size = UDim2.fromOffset(textWidth, 34),
			Parent = frame,
		}, {
			Kit.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 14),
			}),
		})
		Kit.title({
			Text = zone.name,
			TextSize = 29,
			TextWrapped = false,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 1,
			Parent = heading,
		})
		if here then
			Kit.label({
				Text = "You are here",
				TextColor3 = ACCENT,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(0, 170, 1, 4),
				LayoutOrder = 2,
				Parent = heading,
			})
		end
		text(zone.blurb, 38, 28)
		if profile then
			local count, total = found(profile, zoneId)
			local need = if profile.zones[zoneId]
				then "Open"
				else `Level {zone.level}, {Format.commas(zone.cost)} coins`
			text(`{need},  {count} of {total} fish found`, 65, 28, Kit.colors.white)
		end

		local badge = Kit.title({
			Text = "",
			TextSize = 24,
			TextColor3 = Kit.accents.brass,
			Size = UDim2.fromOffset(230, 34),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -(BUTTON_WIDTH + 20), 0, 3),
			TextXAlignment = Enum.TextXAlignment.Right,
			Visible = false,
			Parent = frame,
		})
		eventLabels[zoneId] = badge

		if not profile then
			return
		end
		local label, onClick
		local kind: Kit.Kind = "plain"
		if open then
			label = "Travel"
			onClick = function()
				if request("travel", { zoneId = zoneId }) then
					close()
				end
			end
		else
			local need = missing(profile, zoneId)
			if not need then
				label, kind = `Unlock\n{Format.commas(zone.cost)} coins`, "primary"
				onClick = function()
					if request("unlockZone", { id = zoneId }) then
						celebrate(zoneId)
					end
				end
			elseif need == "Buy a boat first" then
				label = need
				onClick = function()
					openShop("Boats")
				end
			else
				label = need
			end
		end
		local button = Kit.button({
			Text = label,
			Kind = kind,
			Accent = ACCENT,
			Size = UDim2.fromOffset(BUTTON_WIDTH, Kit.tall(66)),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Parent = frame,
		}, onClick)
		if not onClick then
			Kit.setButton(button, nil, nil, false)
		end
	end

	local function render()
		if not gui.Enabled then
			return
		end
		Kit.clear(bands)
		Kit.clear(side)
		table.clear(eventLabels)
		local profile = Store.get("profile")
		local here = Store.get("zone")
		for _, zoneId in Zones.ORDER do
			band(profile, zoneId, here ~= nil and here.id == zoneId)
		end
		updateEvents()

		Kit.label({
			Text = "Deeper zones pay more for every fish.",
			TextColor3 = Kit.colors.soft,
			Size = UDim2.new(1, 0, 0, 80),
			Parent = side,
		})
		if not profile then
			Kit.label({ Text = "Loading...", Position = UDim2.fromOffset(0, 100), Parent = side })
			return
		end
		local hasBoat = next(profile.boats) ~= nil
		Kit.button({
			Text = if hasBoat then "Call boat" else "Get a boat",
			Kind = "primary",
			Accent = ACCENT,
			AnchorPoint = Vector2.new(0, 1),
			Size = UDim2.new(1, -8, 0, 86),
			Position = UDim2.new(0, 4, 1, -4),
			Parent = side,
		}, function()
			if not hasBoat then
				openShop("Boats")
			elseif request("spawnBoat") then
				close()
			end
		end)
		-- A sounding line: the lead hangs beside the zone you are in.
		local index = if here then Zones.defs[here.id].index else 1
		local bottom = (index - 0.5) * (BAND_HEIGHT + 4)
		if bottom > 120 then
			Kit.line({
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 100),
				Size = UDim2.fromOffset(2, math.min(bottom, 340) - 100),
				Parent = side,
			}, ACCENT, 0.4)
		end
		local lead = Kit.icon(side, "hook", 44, ACCENT)
		lead.AnchorPoint = Vector2.new(0.65, 0.08)
		lead.Position = UDim2.new(0.5, 0, 0, math.clamp(bottom, 120, 340))
	end

	Store.on("profile", render)
	Store.on("zone", render)
	Store.observe("screen", function(screen)
		local open = screen == "Map"
		if open == gui.Enabled then
			return
		end
		gui.Enabled = open
		if open then
			render()
			task.spawn(function()
				while gui.Enabled do
					updateEvents()
					task.wait(1)
				end
			end)
		end
	end)
end

return MapScreen
