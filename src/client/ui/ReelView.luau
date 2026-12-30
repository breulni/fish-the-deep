-- The fight: a depth gauge with the player's zone and the fish, read live from Fishing.sim every frame.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Client = script.Parent.Parent
local Controls = require(Client.Controls)
local Fishing = require(Client.Fishing)
local Kit = require(script.Parent.Kit)
local Store = require(Client.Store)

local ReelView = {}

local HINT_FIGHTS = 3 -- catches after which the player knows how it works
local BAR_HEIGHT = 440
local ZONE_IN, ZONE_OUT = Color3.fromRGB(150, 226, 214), Color3.fromRGB(190, 176, 168)

local function howTo(): string
	local input = UserInputService.PreferredInput
	local hold = if input == Enum.PreferredInput.Touch
		then "HOLD the screen"
		elseif input == Enum.PreferredInput.Gamepad then "HOLD A"
		else "HOLD the mouse or Space"
	return hold .. " to pull up,\nlet go to sink."
end

function ReelView.start()
	local root, gui = Kit.screen("ReelView", 10)
	gui.Enabled = false
	-- Touching anywhere pulls, so the thumb never has to find anything.
	local hold = Kit.make("TextButton", {
		Name = "Hold",
		Text = "",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.5, 1.5),
		Parent = root,
	})
	Controls.bindHold(hold)

	local holder = Kit.glass({
		Name = "Fight",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 210, 0.5, -6),
		Size = UDim2.fromOffset(136, BAR_HEIGHT + 64),
		Parent = root,
	})
	-- The lane is a slice of sea: light at the surface, black at the bottom, with a depth scale along the edge.
	local lane = Kit.make("Frame", {
		Name = "Lane",
		BackgroundColor3 = Color3.fromRGB(44, 92, 112),
		BackgroundTransparency = 0.15,
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(76, BAR_HEIGHT),
		ClipsDescendants = true,
		Parent = holder,
	}, {
		Kit.corner(6),
		Kit.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.12, 0.13, 0.2)),
		}),
	})
	local laneEdge = Kit.stroke(nil, 0.7)
	laneEdge.Parent = lane
	for index = 1, 19 do
		Kit.line({
			Position = UDim2.fromScale(0, index / 20),
			Size = UDim2.fromOffset(if index % 5 == 0 then 16 else 8, 1),
			Parent = lane,
		}, nil, if index % 5 == 0 then 0.4 else 0.7)
	end
	local zone = Kit.make("Frame", {
		Name = "Zone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = ZONE_IN,
		BackgroundTransparency = 0.6,
		Size = UDim2.fromScale(1, 0.25),
		ZIndex = 2,
		Parent = lane,
	})
	local zoneEdges = {}
	for index = 0, 1 do
		zoneEdges[index + 1] = Kit.line({
			AnchorPoint = Vector2.new(0, index),
			Position = UDim2.fromScale(0, index),
			Size = UDim2.new(1, 0, 0, 3),
			Parent = zone,
		}, ZONE_IN, 0)
	end
	local fish = Kit.make("Frame", {
		Name = "Fish",
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.15,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(58, 36),
		ZIndex = 3,
		Parent = lane,
	}, { Kit.corner(18), Kit.stroke(Kit.colors.gold, 0, 1.5) })
	local picture = Kit.icon(fish, "fish", 40, Kit.colors.gold)
	picture.AnchorPoint, picture.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

	local meter = Kit.make("Frame", {
		Name = "Meter",
		BackgroundColor3 = Kit.colors.white,
		BackgroundTransparency = 0.86,
		Position = UDim2.fromOffset(106, 16),
		Size = UDim2.fromOffset(12, BAR_HEIGHT),
		Parent = holder,
	}, { Kit.corner(4) })
	local fill = Kit.make("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Parent = meter,
	}, { Kit.corner(4) })
	local percent = Kit.label({
		Name = "Percent",
		Text = "",
		FontFace = Kit.fontStrong,
		TextSize = 26,
		Position = UDim2.fromOffset(0, BAR_HEIGHT + 24),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = holder,
	})

	local hint = Kit.glass({
		Name = "Hint",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, -112, 1, -40),
		Size = UDim2.fromOffset(440, 84),
		Parent = root,
	})
	local hintText = Kit.label({
		Text = "",
		FontFace = Kit.fontStrong,
		TextSize = 24,
		Size = UDim2.fromScale(1, 1),
		Parent = hint,
	})

	local bite = Kit.title({
		Name = "Bite",
		Text = "BITE!",
		TextSize = 92,
		TextColor3 = Kit.colors.white,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, -60, 0.36, 0),
		Size = UDim2.fromOffset(420, 120),
		Visible = false,
		Parent = root,
	})
	local biteShadow = Kit.shade(bite)

	local function flash()
		bite.Visible, bite.TextTransparency, biteShadow.Transparency = true, 0, 0.2
		Kit.popIn(bite)
		local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55)
		TweenService:Create(bite, info, { TextTransparency = 1 }):Play()
		TweenService:Create(biteShadow, info, { Transparency = 1 }):Play()
	end

	local function draw()
		local sim = Fishing.sim
		if not sim then
			return
		end
		local color = if sim.inside then ZONE_IN else ZONE_OUT
		zone.Size = UDim2.fromScale(1, sim.params.bar)
		zone.Position = UDim2.fromScale(0.5, 1 - sim.bar)
		zone.BackgroundColor3 = color
		zone.BackgroundTransparency = if sim.inside then 0.55 else 0.75
		zoneEdges[1].BackgroundColor3, zoneEdges[2].BackgroundColor3 = color, color
		laneEdge.Color = if sim.inside then Kit.colors.white else Kit.colors.red
		fish.Position = UDim2.fromScale(0.5, 1 - sim.fish)
		fill.Size = UDim2.fromScale(1, sim.meter)
		fill.BackgroundColor3 = if sim.meter < 0.5
			then Kit.colors.red:Lerp(Kit.colors.gold, sim.meter * 2)
			else Kit.colors.gold:Lerp(Kit.colors.good, sim.meter * 2 - 1)
		percent.Text = math.floor(sim.meter * 100) .. "%"
		-- The rod trembles while the line is about to give way.
		local shake = 0
		if not sim.inside and not GuiService.ReducedMotionEnabled then
			shake = math.sin(os.clock() * 45) * 2
		end
		holder.Position = UDim2.new(0.5, 210 + shake, 0.5, -6)
	end

	local connection: RBXScriptConnection? = nil
	Store.observe("fishing", function(state)
		local reeling = state ~= nil and state.phase == "reel"
		if reeling == gui.Enabled then
			return
		end
		gui.Enabled = reeling
		if reeling then
			local profile = Store.get("profile")
			hint.Visible = not profile or profile.stats.catches < HINT_FIGHTS
			hintText.Text = howTo()
			draw()
			flash()
			connection = RunService.RenderStepped:Connect(draw)
		elseif connection then
			connection:Disconnect()
			connection = nil
		end
	end)
end

return ReelView
