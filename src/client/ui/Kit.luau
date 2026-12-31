-- Shared look and building blocks for every screen: colours, fonts, buttons, panels, scaling (see docs/STYLE.md).
-- Dark sea glass, hairline edges, one accent per screen. Colour means something: rarity, money, ready to collect.
-- Design at 1100 x 620; Kit.screen scales everything. A phone scales to about 0.51, so buttons used during play
-- are 86 design pixels high to stay at 44 real pixels, and text is at least 22. Line thickness does not scale.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Icons = require(script.Parent.Icons)

local Kit = {}

Kit.colors = {
	ink = Color3.fromRGB(6, 11, 18), -- behind everything, and text on a filled button
	paper = Color3.fromRGB(13, 21, 32), -- glass of panels and HUD
	surface = Color3.fromRGB(33, 45, 60), -- cards and buttons on the glass
	white = Color3.fromRGB(240, 235, 224), -- text, hairlines: bleached linen
	soft = Color3.fromRGB(166, 178, 188), -- secondary text
	faint = Color3.fromRGB(106, 120, 134), -- switched off
	gold = Color3.fromRGB(233, 194, 112), -- money
	good = Color3.fromRGB(138, 200, 150), -- done, ready
	red = Color3.fromRGB(222, 106, 94), -- warning
}
-- One of these per screen: header, selected tab, progress and the main button.
Kit.accents = {
	brass = Color3.fromRGB(212, 178, 116),
	sea = Color3.fromRGB(124, 194, 190),
	ember = Color3.fromRGB(226, 150, 104),
	moon = Color3.fromRGB(154, 180, 220),
}

local OSWALD = "rbxasset://fonts/families/Oswald.json"
local MONTSERRAT = "rbxasset://fonts/families/Montserrat.json"
Kit.fontBold = Font.new(OSWALD, Enum.FontWeight.SemiBold) -- headings
Kit.fontLight = Font.new(OSWALD, Enum.FontWeight.Regular)
Kit.font = Font.new(MONTSERRAT, Enum.FontWeight.Medium)
Kit.fontStrong = Font.new(MONTSERRAT, Enum.FontWeight.SemiBold) -- numbers and buttons

export type Props = { [string]: any }
export type Kind = "primary" | "plain" | "glass" | "quiet" | "tab" | "danger"

-- Only the Studio preview sets this: there is no local player in Edit mode.
Kit.screenParent = nil :: Instance?
-- Real pixels per design pixel, the same for every screen.
Kit.scale = Instance.new("NumberValue")
Kit.scale.Value = 1

-- Kit.make("Frame", { Size = ..., Parent = ... }, { child, child })
function Kit.make(class: string, props: Props?, children: { Instance }?): any
	local instance = Instance.new(class) :: any
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	local parent
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function merge(base: Props, props: Props): Props
	for key, value in props do
		base[key] = value
	end
	return base
end

function Kit.corner(radius: number?): UICorner
	return Kit.make("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

-- A hairline: one real pixel on every screen.
function Kit.stroke(color: Color3?, transparency: number?, thickness: number?): UIStroke
	return Kit.make("UIStroke", {
		Color = color or Kit.colors.white,
		Transparency = transparency or 0.82,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Kit.padding(all: number): UIPadding
	local u = UDim.new(0, all)
	return Kit.make("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

-- Soft light: strongest in the middle, nothing at the edge. strength 0..1.
function Kit.glow(props: Props, color: Color3, strength: number): Frame
	return Kit.make(
		"Frame",
		merge({
			Name = "Glow",
			BackgroundColor3 = color,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 0,
		}, props),
		{
			Kit.make("UIGradient", {
				Type = Enum.GradientType.Elliptical,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1 - strength),
					NumberSequenceKeypoint.new(0.35, 1 - strength * 0.55),
					NumberSequenceKeypoint.new(0.7, 1 - strength * 0.14),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		}
	)
end

-- Fades a frame along its length: "ends" (both sides), "right" or "down".
function Kit.fade(kind: string): UIGradient
	local solidMiddle = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	return Kit.make("UIGradient", {
		Rotation = if kind == "down" then 90 else 0,
		Transparency = if kind == "ends" then solidMiddle else NumberSequence.new(0, 1),
	})
end

-- Calls fn now and after every change of the scale, for sizes that count in real pixels.
local function onScale(object: Instance, fn: (scale: number) -> ())
	fn(Kit.scale.Value)
	local connection = Kit.scale.Changed:Connect(fn)
	object.Destroying:Once(function()
		connection:Disconnect()
	end)
end

-- A thin dividing line. A side of 1 pixel stays 1 real pixel, or a phone would round it away.
function Kit.line(props: Props, color: Color3?, transparency: number?): Frame
	local line = Kit.make(
		"Frame",
		merge({
			Name = "Line",
			BackgroundColor3 = color or Kit.colors.white,
			BackgroundTransparency = transparency or 0.86,
			Size = UDim2.new(1, 0, 0, 1),
		}, props)
	)
	local size = line.Size
	onScale(line, function(scale)
		local pixel = 1.02 / scale
		line.Size = UDim2.new(
			size.X.Scale,
			if size.X == UDim.new(0, 1) then pixel else size.X.Offset,
			size.Y.Scale,
			if size.Y == UDim.new(0, 1) then pixel else size.Y.Offset
		)
	end)
	return line
end

-- Creates a ScreenGui with a full-size, scaled root frame. Put everything in the returned root.
function Kit.screen(name: string, displayOrder: number?): (Frame, ScreenGui)
	local gui = Kit.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = displayOrder or 0,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ClipToDeviceSafeArea = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local root = Kit.make("Frame", { Name = "Root", BackgroundTransparency = 1, Parent = gui })
	local scale = Kit.make("UIScale", { Parent = root })
	local function update()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local s = math.clamp(math.min(size.X / 1100, size.Y / 620), 0.5, 1.6)
		scale.Scale = s
		Kit.scale.Value = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	gui.Parent = Kit.screenParent or Players.LocalPlayer:WaitForChild("PlayerGui")
	update()
	return root, gui
end

-- Height of a button in a panel: a thumb needs 86, a mouse is fine with less.
function Kit.tall(mouse: number?): number
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 86 else mouse or 60
end

-- Calls fn now and whenever the player picks up another kind of controls. touch is true on phones and tablets.
function Kit.onInput(fn: (touch: boolean, input: Enum.PreferredInput) -> ())
	local function update()
		local input = UserInputService.PreferredInput
		fn(input == Enum.PreferredInput.Touch, input)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
end

-- props.Text, props.TextSize, plus any TextLabel property.
function Kit.label(props: Props): TextLabel
	return Kit.make(
		"TextLabel",
		merge({
			BackgroundTransparency = 1,
			FontFace = Kit.font,
			TextColor3 = Kit.colors.white,
			TextSize = 22,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 28),
		}, props)
	)
end

-- Heading in condensed capitals style.
function Kit.title(props: Props): TextLabel
	return Kit.label(merge({ FontFace = Kit.fontBold, TextSize = 34 }, props))
end

-- Soft shadow behind letters that lie directly on the 3D world.
function Kit.shade(label: TextLabel): UIShadow
	return Kit.make("UIShadow", {
		Mode = Enum.ApplyShadowMode.Text,
		Color = Kit.colors.ink,
		Transparency = 0.25,
		BlurRadius = UDim.new(0, 6),
		Offset = UDim2.fromOffset(0, 1),
		Parent = label,
	})
end

-- Text that becomes smaller before it is cut off; most is in design pixels.
function Kit.fit(label: TextLabel, most: number)
	label.TextScaled = true
	local limit = Kit.make("UITextSizeConstraint", { MinTextSize = 8, Parent = label })
	-- This limit counts real pixels: UIScale does not shrink it.
	onScale(label, function(scale)
		limit.MaxTextSize = math.max(math.round(most * scale), 11)
	end)
end

local function motion(object: Instance, seconds: number, goal: Props): Tween
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(object, info, goal)
	tween:Play()
	return tween
end

type Look = {
	kind: string,
	accent: Color3,
	enabled: boolean,
	hover: boolean,
	down: boolean,
	running: { Tween }?,
}
local looks = setmetatable({} :: { [Instance]: Look }, { __mode = "k" })

-- Fill, fill transparency, letters, edge, edge transparency.
local function paint(look: Look): (Color3, number, Color3, Color3, number)
	local c = Kit.colors
	if not look.enabled then
		return c.surface, 0.75, c.soft, c.white, 0.92
	elseif look.kind == "primary" then
		return look.accent, 0, c.ink, look.accent, 0.4
	elseif look.kind == "danger" then
		return Color3.fromRGB(104, 40, 38), 0.1, c.white, c.red, 0.35
	elseif look.kind == "glass" then
		return c.paper, 0.28, c.white, c.white, 0.82
	elseif look.kind == "quiet" then
		return c.white, 1, c.soft, c.white, 1
	elseif look.kind == "tab" then
		return c.white, 0.94, c.white, c.white, 1
	end
	return c.surface, 0.12, c.white, c.white, 0.76
end

local function repaint(button: TextButton, seconds: number)
	local look = looks[button]
	-- A fade that still runs would paint over the new look.
	for _, tween in look.running or {} do
		tween:Cancel()
	end
	look.running = nil
	local fill, clear, letters, edge, edgeClear = paint(look)
	local sheen = button:FindFirstChild("Sheen") :: UIGradient
	sheen.Enabled = look.enabled and look.kind == "primary"
	if look.enabled and look.down then
		fill = fill:Lerp(Kit.colors.ink, 0.25)
	elseif look.enabled and look.hover then
		fill = fill:Lerp(Kit.colors.white, 0.14)
		edgeClear = math.min(edgeClear, 0.55)
		clear = if look.kind == "quiet" then 0.92 else clear
		letters = if look.kind == "quiet" then Kit.colors.white else letters
	end
	button.TextColor3 = letters
	local stroke = button:FindFirstChild("Edge") :: UIStroke
	stroke.Color = edge
	if seconds == 0 or GuiService.ReducedMotionEnabled then
		button.BackgroundColor3, button.BackgroundTransparency = fill, clear
		stroke.Transparency = edgeClear
	else
		look.running = {
			motion(button, seconds, { BackgroundColor3 = fill, BackgroundTransparency = clear }),
			motion(stroke, seconds, { Transparency = edgeClear }),
		}
	end
end

-- Kit.button({ Text =, Kind =, Accent =, ... }, onClick). Kind: "primary" (filled with the accent, the one thing to
-- do here), "plain" (default), "glass" (floats over the world), "quiet" (only letters) or "danger".
-- onClick may yield; double taps are ignored.
function Kit.button(props: Props, onClick: (() -> ())?): TextButton
	local p: Props = {
		FontFace = Kit.fontStrong,
		TextSize = 22,
		Size = UDim2.fromOffset(180, 60),
		AutoButtonColor = false,
		TextWrapped = true,
	}
	for key, value in props do
		if key ~= "Kind" and key ~= "Accent" then
			p[key] = value
		end
	end
	local edge = Kit.stroke()
	edge.Name = "Edge"
	local button = Kit.make("TextButton", p, {
		Kit.corner(8),
		edge,
		-- Brushed metal: only a filled button catches light.
		Kit.make("UIGradient", {
			Name = "Sheen",
			Rotation = 80,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.45, Color3.new(0.9, 0.9, 0.9)),
				ColorSequenceKeypoint.new(1, Color3.new(0.8, 0.8, 0.8)),
			}),
		}),
	})
	-- All motion goes through the "Pop" scale.
	local pop = Kit.make("UIScale", { Name = "Pop", Parent = button })
	looks[button] = {
		kind = props.Kind or "plain",
		accent = props.Accent or Kit.accents.brass,
		enabled = true,
		hover = false,
		down = false,
	}
	repaint(button, 0)

	local function press(down: boolean)
		looks[button].down = down
		repaint(button, 0.15)
		if not GuiService.ReducedMotionEnabled then
			motion(pop, 0.15, { Scale = if down then 0.97 else 1 })
		end
	end
	local function pointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	button.InputBegan:Connect(function(input)
		if button.Interactable and pointer(input) then
			press(true)
		end
	end)
	button.InputEnded:Connect(function(input)
		if pointer(input) then
			press(false)
		end
	end)
	button.MouseEnter:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			looks[button].hover = true
			repaint(button, 0.15)
		end
	end)
	button.MouseLeave:Connect(function()
		looks[button].hover = false
		press(false)
	end)

	local busy = false
	button.Activated:Connect(function()
		if busy or not onClick then
			return
		end
		busy = true
		local ok, err = pcall(onClick)
		busy = false
		if not ok then
			warn(err)
		end
	end)
	return button
end

function Kit.setButton(button: TextButton, text: string?, kind: Kind?, enabled: boolean?)
	local look = looks[button]
	if text then
		button.Text = text
	end
	if kind then
		look.kind = kind
	end
	if enabled ~= nil then
		look.enabled = enabled
		button.Active = enabled
		button.Interactable = enabled
	end
	repaint(button, 0)
end

-- A line in the accent colour along the bottom of the chosen button.
function Kit.markButton(button: TextButton, selected: boolean, accent: Color3)
	local mark = button:FindFirstChild("Mark")
	if not mark then
		mark = Kit.line({
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, -16, 0, 3),
			Parent = button,
		}, accent, 0)
	end
	mark.Visible = selected
end

-- Marks a "quiet" button as the open tab.
function Kit.selectTab(button: TextButton, selected: boolean, accent: Color3)
	Kit.markButton(button, selected, accent)
	Kit.setButton(button, nil, if selected then "tab" else "quiet")
end

-- Dims and blurs everything behind a panel. A button, because a plain frame lets taps through to buttons below it.
function Kit.backdrop(props: Props): TextButton
	return Kit.make(
		"TextButton",
		merge({
			Name = "Backdrop",
			Text = "",
			AutoButtonColor = false,
			Selectable = false,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(3, 3),
			BackgroundColor3 = Kit.colors.ink,
			BackgroundTransparency = 0.42,
		}, props),
		{ Kit.make("UIBlur", { Strength = Enum.UIBlurStrength.Light }) }
	)
end

-- A square hit area with only a line icon in it.
function Kit.iconButton(props: Props, kind: string, size: number, onClick: (() -> ())?): TextButton
	local button =
		Kit.button(merge({ Text = "", Kind = "quiet", Size = UDim2.fromOffset(86, 86) }, props), onClick)
	local icon = Kit.icon(button, kind, size)
	icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	return button
end

-- Centered modal panel with a heading and close button. Returns content frame and the panel.
function Kit.panel(
	root: Instance,
	title: string,
	size: Vector2,
	onClose: (() -> ())?,
	accent: Color3?
): (Frame, Frame)
	local tint = accent or Kit.accents.brass
	local panel = Kit.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Kit.colors.paper,
		BackgroundTransparency = 0.08,
		Active = true,
		Parent = root,
	}, {
		Kit.corner(10),
		Kit.stroke(nil, 0.8),
		Kit.make("UIShadow", {
			Color = Kit.colors.ink,
			Transparency = 0.35,
			BlurRadius = UDim.new(0, 40),
			Offset = UDim2.fromOffset(0, 14),
			ShowBehindParent = false,
		}),
	})
	Kit.title({
		Name = "Title",
		Text = string.upper(title),
		TextSize = 34,
		Size = UDim2.new(1, -160, 0, 60),
		Position = UDim2.fromOffset(26, 2),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	Kit.line({ Position = UDim2.fromOffset(20, 63), Size = UDim2.new(1, -40, 0, 1), Parent = panel })
	Kit.line({ Position = UDim2.fromOffset(26, 62), Size = UDim2.fromOffset(56, 3), Parent = panel }, tint, 0)
	if onClose then
		Kit.iconButton({
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -11),
			ZIndex = 2,
			Parent = panel,
		}, "close", 28, onClose)
	end
	local content = Kit.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 74),
		Size = UDim2.new(1, -40, 1, -80),
		Parent = panel,
	})
	return content, panel
end

-- A quiet raised surface on a panel.
function Kit.card(props: Props): Frame
	return Kit.make(
		"Frame",
		merge({ BackgroundColor3 = Kit.colors.surface, BackgroundTransparency = 0.45 }, props),
		{ Kit.corner(8), Kit.stroke(nil, 0.88) }
	)
end

function Kit.scroll(props: Props): ScrollingFrame
	return Kit.make(
		"ScrollingFrame",
		merge({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Kit.colors.white,
			ScrollBarImageTransparency = 0.6,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, props)
	)
end

-- Progress: a thin line with small numbers above it. Returns the frame and a setter (0..1, text).
function Kit.bar(props: Props, color: Color3): (Frame, (number, string?) -> ())
	local align = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextXAlignment = nil
	local frame = Kit.make("Frame", merge({ BackgroundTransparency = 1 }, props))
	local track = Kit.make("Frame", {
		Name = "Track",
		BackgroundColor3 = Kit.colors.white,
		BackgroundTransparency = 0.84,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 5),
		Parent = frame,
	}, { Kit.corner(3) })
	local fill = Kit.make("Frame", {
		Name = "Fill",
		BackgroundColor3 = color,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	}, { Kit.corner(3) })
	local label = Kit.label({
		Text = "",
		FontFace = Kit.fontStrong,
		TextXAlignment = align,
		TextColor3 = Kit.colors.soft,
		Size = UDim2.new(1, 0, 1, -7),
		Parent = frame,
	})
	return frame,
		function(ratio, text)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
			label.Text = text or ""
		end
end

function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A short swell for a value that just changed.
function Kit.bump(gui: GuiObject, amount: number?)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = amount or 1.06
	motion(scale, 0.25, { Scale = 1 })
end

-- Endless gentle breathing. Not for a button itself: its scale belongs to the press motion.
function Kit.pulse(gui: GuiObject, amount: number)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	local info = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local tween = TweenService:Create(scale, info, { Scale = amount })
	tween:Play()
	scale.Destroying:Once(function()
		tween:Cancel()
	end)
end

function Kit.popIn(gui: GuiObject)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = 0.96
	motion(scale, 0.2, { Scale = 1 })
end

-- Light behind a reward: a soft glow with a few faint shafts that turn very slowly.
function Kit.rays(parent: Instance, color: Color3, size: number): Frame
	local holder = Kit.make("Frame", {
		Name = "Rays",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 0,
		Parent = parent,
	})
	Kit.glow({ Size = UDim2.fromScale(1, 1), Parent = holder }, color, 0.5)
	local shafts = Kit.make("Frame", {
		Name = "Shafts",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	local fade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(1, 1),
	})
	for index, shaft in { { 0, 0.05 }, { 37, 0.02 }, { 64, 0.07 }, { 102, 0.03 }, { 141, 0.05 } } do
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(if index % 2 == 0 then 0.8 else 1, 0, 0, size * shaft[2]),
			Rotation = shaft[1],
			BackgroundColor3 = color:Lerp(Kit.colors.white, 0.4),
			Parent = shafts,
		}, { Kit.make("UIGradient", { Transparency = fade }) })
	end
	if not GuiService.ReducedMotionEnabled then
		local info = TweenInfo.new(60, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
		local spin = TweenService:Create(shafts, info, { Rotation = 360 })
		shafts.Destroying:Once(function()
			spin:Cancel()
		end)
		spin:Play()
	end
	return holder
end

-- Calls fn every second until the screen closes.
function Kit.everySecond(gui: ScreenGui, fn: () -> ())
	local thread = task.spawn(function()
		while true do
			task.wait(1)
			fn()
		end
	end)
	local connection
	connection = gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled then
			connection:Disconnect()
			task.cancel(thread)
		end
	end)
end

-- Dark glass for things that float over the water. props overrides the frame.
function Kit.glass(props: Props): Frame
	return Kit.make(
		"Frame",
		merge({
			BackgroundColor3 = Kit.colors.paper,
			BackgroundTransparency = 0.28,
			Active = true, -- a click here is not a cast
		}, props),
		{ Kit.corner(8), Kit.stroke() }
	)
end

-- kind: a name from Icons. The lines stay about one twentieth of the size, never thinner than a real pixel.
function Kit.icon(parent: Instance, kind: string, size: number, color: Color3?): Frame
	local holder = Kit.make("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
	})
	for _, stroke in Icons.strokes(kind) do
		local path = Kit.make("Path2D", { Color3 = color or Kit.colors.white, Closed = stroke.closed })
		path:SetControlPoints(stroke.points)
		path.Parent = holder
	end
	local function thickness()
		local value = math.clamp(holder.AbsoluteSize.X * 0.06, 1.25, 4)
		for _, path in holder:GetChildren() do
			if path:IsA("Path2D") then
				path.Thickness = value
			end
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(thickness)
	holder.Parent = parent
	thickness()
	return holder
end

function Kit.tintIcon(icon: Instance, color: Color3)
	for _, path in icon:GetChildren() do
		if path:IsA("Path2D") then
			path.Color3 = color
		end
	end
end

-- Specks of light that drift up from a reward and go out.
function Kit.motes(parent: GuiObject, color: Color3, count: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local random = Random.new()
	for _ = 1, count do
		local size = random:NextInteger(3, 7)
		local x, y = random:NextNumber(0.1, 0.9), random:NextNumber(0.4, 0.95)
		local mote = Kit.make("Frame", {
			Name = "Mote",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color:Lerp(Kit.colors.white, random:NextNumber(0, 0.6)),
			BackgroundTransparency = random:NextNumber(0.1, 0.5),
			ZIndex = 20,
			Parent = parent,
		}, { Kit.corner(4) })
		local seconds = random:NextNumber(1.6, 3.2)
		local tween = motion(mote, seconds, {
			Position = UDim2.fromScale(x + random:NextNumber(-0.06, 0.06), y - random:NextNumber(0.2, 0.5)),
			BackgroundTransparency = 1,
		})
		tween.Completed:Once(function()
			mote:Destroy()
		end)
	end
end

return Kit
