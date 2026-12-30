-- The fight: a tall bar with the player's zone and the fish, read live from Fishing.sim every frame.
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
local ZONE_IN, ZONE_OUT = Kit.colors.green, Color3.fromRGB(96, 120, 160)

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
		Size = UDim2.fromOffset(150, BAR_HEIGHT + 62),
		Parent = root,
	})
	local lane = Kit.make("Frame", {
		Name = "Lane",
		BackgroundColor3 = Color3.fromRGB(12, 44, 92),
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.fromOffset(88, BAR_HEIGHT),
		ClipsDescendants = true,
		Parent = holder,
	}, { Kit.corner(14) })
	local zone = Kit.make("Frame", {
		Name = "Zone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = ZONE_IN,
		BackgroundTransparency = 0.25,
		Size = UDim2.new(1, -6, 0.25, 0),
		Parent = lane,
	}, { Kit.corner(12), Kit.stroke(Kit.colors.white, 3) })
	local fish = Kit.make("Frame", {
		Name = "Fish",
		BackgroundColor3 = Kit.colors.ink,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(72, 46),
		ZIndex = 3,
		Parent = lane,
	}, { Kit.corner(23), Kit.stroke(Kit.colors.gold, 3) })
	local picture = Kit.icon(fish, "fish", 52, Kit.colors.gold)
	picture.Position = UDim2.fromOffset(10, -3)

	local meter = Kit.make("Frame", {
		Name = "Meter",
		BackgroundColor3 = Kit.colors.ink,
		Position = UDim2.fromOffset(110, 14),
		Size = UDim2.fromOffset(28, BAR_HEIGHT),
		ClipsDescendants = true,
		Parent = holder,
	}, { Kit.corner(12), Kit.stroke(Kit.colors.glow, 2) })
	local fill = Kit.make("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Parent = meter,
	}, { Kit.corner(12) })
	local percent = Kit.title({
		Name = "Percent",
		Text = "",
		TextSize = 26,
		Position = UDim2.fromOffset(0, BAR_HEIGHT + 22),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = holder,
	})

	local hint = Kit.glass({
		Name = "Hint",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, -90, 1, -40),
		Size = UDim2.fromOffset(400, 84),
		Parent = root,
	})
	local hintText = Kit.title({ Text = "", TextSize = 26, Size = UDim2.fromScale(1, 1), Parent = hint })

	local bite = Kit.title({
		Name = "Bite",
		Text = "BITE!",
		TextSize = 96,
		TextColor3 = Kit.colors.gold,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, -60, 0.36, 0),
		Size = UDim2.fromOffset(420, 120),
		Visible = false,
		Parent = root,
	})
	local biteEdge = bite:FindFirstChildOfClass("UIStroke")
	biteEdge.Thickness = 6

	local function flash()
		bite.Visible, bite.TextTransparency, biteEdge.Transparency = true, 0, 0
		Kit.popIn(bite)
		local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55)
		TweenService:Create(bite, info, { TextTransparency = 1 }):Play()
		TweenService:Create(biteEdge, info, { Transparency = 1 }):Play()
	end

	local function draw()
		local sim = Fishing.sim
		if not sim then
			return
		end
		zone.Size = UDim2.new(1, -6, sim.params.bar, 0)
		zone.Position = UDim2.fromScale(0.5, 1 - sim.bar)
		zone.BackgroundColor3 = if sim.inside then ZONE_IN else ZONE_OUT
		fish.Position = UDim2.fromScale(0.5, 1 - sim.fish)
		fill.Size = UDim2.fromScale(1, sim.meter)
		fill.BackgroundColor3 = if sim.meter < 0.5
			then Kit.colors.red:Lerp(Kit.colors.gold, sim.meter * 2)
			else Kit.colors.gold:Lerp(Kit.colors.green, sim.meter * 2 - 1)
		percent.Text = math.floor(sim.meter * 100) .. "%"
		local shake = 0
		if not sim.inside and not GuiService.ReducedMotionEnabled then
			shake = math.sin(os.clock() * 45) * 3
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
