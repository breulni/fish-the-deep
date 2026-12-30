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
	end)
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
		Kit.rays(holder, Zones.defs[zoneId].color, 560)
		local label = Kit.title({
			Text = `{Zones.defs[zoneId].name}\nis now open!`,
			TextSize = 56,
			TextColor3 = Kit.colors.gold,
			Size = UDim2.new(1, 0, 0, 140),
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
				label.Text = `{event.name}! {Format.time(left)}`
			end
		end
	end

	local function band(profile, zoneId: string, here: boolean)
		local zone = Zones.defs[zoneId]
		local depth = 0.35 + 0.09 * (zone.index - 1)
		local frame = Kit.make("Frame", {
			BackgroundColor3 = zone.color:Lerp(Kit.colors.ink, depth),
			Position = UDim2.fromOffset(0, (zone.index - 1) * (BAND_HEIGHT + 4)),
			Size = UDim2.fromOffset(BAND_WIDTH, BAND_HEIGHT),
			Parent = bands,
		}, {
			Kit.corner(16),
			Kit.stroke(if here then Kit.colors.white else zone.color, if here then 5 else 3),
		})

		local textWidth = BAND_WIDTH - BUTTON_WIDTH - 36
		local function text(value: string, y: number, height: number, color: Color3?)
			local label = Kit.label({
				Text = value,
				TextColor3 = color or Kit.colors.white,
				Size = UDim2.fromOffset(textWidth, height),
				Position = UDim2.fromOffset(16, y),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Parent = frame,
			})
			Kit.make("UIStroke", { Color = Kit.colors.ink, Thickness = 2, Parent = label })
		end

		local title = if here then `{zone.name} - here` else zone.name
		Kit.title({
			Text = title,
			TextSize = 24,
			Size = UDim2.fromOffset(textWidth, 28),
			Position = UDim2.fromOffset(16, 2),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		text(zone.blurb, 30, 44)
		if profile then
			local count, total = found(profile, zoneId)
			local need = if profile.zones[zoneId]
				then "Open"
				else `Level {zone.level}, {Format.commas(zone.cost)} coins`
			text(`{need}  |  Book {count}/{total}`, 73, 22, Kit.colors.gold)
		end

		local badge = Kit.title({
			Text = "",
			TextSize = 20,
			TextColor3 = Kit.colors.glow,
			Size = UDim2.fromOffset(210, 28),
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
		local label, color, onClick
		if profile.zones[zoneId] then
			label, color = "Travel", Kit.colors.blue
			onClick = function()
				if request("travel", { zoneId = zoneId }) then
					close()
				end
			end
		else
			local need = missing(profile, zoneId)
			if not need then
				label, color = `Unlock\n{Format.commas(zone.cost)} coins`, Kit.colors.green
				onClick = function()
					if request("unlockZone", { id = zoneId }) then
						celebrate(zoneId)
					end
				end
			elseif need == "Buy a boat first" then
				label, color = need, Kit.colors.orange
				onClick = function()
					openShop("Boats")
				end
			else
				label, color = need, Kit.colors.gray
			end
		end
		local button = Kit.button({
			Text = label,
			TextSize = 22,
			Color = color,
			Size = UDim2.fromOffset(BUTTON_WIDTH, 86),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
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
			Color = if hasBoat then Kit.colors.green else Kit.colors.orange,
			Size = UDim2.new(1, -8, 0, 100),
			Position = UDim2.new(0, 4, 1, -108),
			Parent = side,
		}, function()
			if not hasBoat then
				openShop("Boats")
			elseif request("spawnBoat") then
				close()
			end
		end)
		for index = 1, 3 do
			-- A trail of bubbles between the hint and the boat button.
			Kit.make("Frame", {
				BackgroundColor3 = Kit.colors.glow,
				BackgroundTransparency = 0.5 + index * 0.1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, (index % 2) * 40 - 20, 0, 70 + index * 70),
				Size = UDim2.fromOffset(34 - index * 6, 34 - index * 6),
				Parent = side,
			}, { Kit.corner(20) })
		end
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
