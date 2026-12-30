-- Shared look and building blocks for every screen: colours, fonts, buttons, panels, scaling.
-- Design at 1100 x 620; Kit.screen scales everything. A phone scales to about 0.5, so buttons used during play
-- are 86 design pixels high to stay at 44 real pixels.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Kit = {}

Kit.colors = {
	ink = Color3.fromRGB(7, 17, 42), -- outlines and dark fills
	paper = Color3.fromRGB(15, 38, 78), -- panel background
	paperDark = Color3.fromRGB(27, 60, 110), -- cards on a panel
	white = Color3.fromRGB(255, 255, 255), -- text
	soft = Color3.fromRGB(168, 205, 235), -- secondary text
	glow = Color3.fromRGB(72, 236, 228), -- accent, edges that light up
	blue = Color3.fromRGB(36, 140, 240),
	green = Color3.fromRGB(38, 196, 128),
	red = Color3.fromRGB(238, 78, 98),
	orange = Color3.fromRGB(255, 152, 56),
	purple = Color3.fromRGB(160, 100, 245),
	gold = Color3.fromRGB(255, 200, 60),
	gray = Color3.fromRGB(92, 116, 150),
}
Kit.fontBold = Font.fromEnum(Enum.Font.FredokaOne)
Kit.font = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)

export type Props = { [string]: any }

-- Only the Studio preview sets this: there is no local player in Edit mode.
Kit.screenParent = nil :: Instance?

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

function Kit.corner(radius: number?): UICorner
	return Kit.make("UICorner", { CornerRadius = UDim.new(0, radius or 14) })
end

function Kit.stroke(color: Color3?, thickness: number?): UIStroke
	return Kit.make("UIStroke", {
		Color = color or Kit.colors.ink,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Kit.padding(all: number): UIPadding
	local u = UDim.new(0, all)
	return Kit.make("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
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
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	gui.Parent = Kit.screenParent or Players.LocalPlayer:WaitForChild("PlayerGui")
	update()
	return root, gui
end

-- props.Text, props.TextSize, plus any TextLabel property.
function Kit.label(props: Props): TextLabel
	local p: Props = {
		BackgroundTransparency = 1,
		FontFace = Kit.font,
		TextColor3 = Kit.colors.white,
		TextSize = 22,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 28),
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("TextLabel", p)
end

-- Big friendly title with outline, for text on top of the 3D world.
function Kit.title(props: Props): TextLabel
	local p: Props = { FontFace = Kit.fontBold, TextSize = 34, TextColor3 = Kit.colors.white }
	for k, v in props do
		p[k] = v
	end
	local label = Kit.label(p)
	Kit.make("UIStroke", { Color = Kit.colors.ink, Thickness = 3, Parent = label })
	return label
end

local LIP = 7 -- design pixels of darker bottom edge

local function shade(value: number): Color3
	return Color3.new(value, value, value)
end

-- A gradient multiplies the button colour, so the lip follows every colour change for free.
local function raised(lip: number): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, shade(1)),
		ColorSequenceKeypoint.new(0.45, shade(0.97)),
		ColorSequenceKeypoint.new(1 - lip - 0.002, shade(0.88)),
		ColorSequenceKeypoint.new(1 - lip, shade(0.66)),
		ColorSequenceKeypoint.new(1, shade(0.66)),
	})
end

local PRESSED = ColorSequence.new(shade(0.8), shade(0.92))

-- Depth, highlight, hover and press motion. All motion goes through the "Pop" scale.
local function juice(button: TextButton)
	local height = button.Size.Y.Offset
	local normal = raised(if height > 0 then math.clamp(LIP / height, 0.04, 0.16) else 0.1)
	local gradient = Kit.make("UIGradient", { Rotation = 90, Color = normal, Parent = button })
	local gloss = Kit.make("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Kit.colors.white,
		BackgroundTransparency = 0.78,
		Position = UDim2.fromOffset(9, 4),
		Size = UDim2.new(1, -18, 0, math.clamp(height * 0.14, 6, 14)),
		ZIndex = 0,
		Parent = button,
	}, { Kit.corner(7) })
	-- Outline around the letters, next to the border stroke that was added first.
	local edge = Kit.make("UIStroke", {
		Name = "TextEdge",
		Color = Kit.colors.ink,
		Thickness = 2,
		Transparency = 0.35,
		Parent = button,
	})
	button:GetPropertyChangedSignal("Interactable"):Connect(function()
		gloss.Visible = button.Interactable
		edge.Transparency = if button.Interactable then 0.35 else 0.8
	end)

	local pop = Kit.make("UIScale", { Name = "Pop", Parent = button })
	local hovering = false
	local function scaleTo(value: number)
		if not GuiService.ReducedMotionEnabled then
			TweenService:Create(pop, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = value }):Play()
		end
	end
	local function release()
		gradient.Color = normal
		scaleTo(if hovering then 1.04 else 1)
	end
	local function pointer(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	button.InputBegan:Connect(function(input)
		if button.Interactable and pointer(input) then
			gradient.Color = PRESSED
			scaleTo(0.94)
		end
	end)
	button.InputEnded:Connect(function(input)
		if pointer(input) then
			release()
		end
	end)
	button.MouseEnter:Connect(function()
		if
			button.Interactable
			and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then
			hovering = true
			scaleTo(1.04)
		end
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		release()
	end)
	return pop
end

-- Kit.button({ Text=, Color=, Size=, Position=, Parent=, TextSize= }, onClick). onClick may yield; double taps are ignored.
function Kit.button(props: Props, onClick: (() -> ())?): TextButton
	local color = props.Color or Kit.colors.blue
	local p: Props = {
		BackgroundColor3 = color,
		FontFace = Kit.fontBold,
		TextSize = 24,
		TextColor3 = Kit.colors.white,
		Size = UDim2.fromOffset(180, 60),
		AutoButtonColor = false,
		TextWrapped = true,
	}
	for k, v in props do
		if k ~= "Color" then
			p[k] = v
		end
	end
	local button = Kit.make("TextButton", p, { Kit.corner(16), Kit.stroke() })
	local pop = juice(button)
	local busy = false
	button.Activated:Connect(function()
		if busy or not onClick then
			return
		end
		busy = true
		if not GuiService.ReducedMotionEnabled then
			pop.Scale = 0.92
			TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		local ok, err = pcall(onClick)
		busy = false
		if not ok then
			warn(err)
		end
	end)
	return button
end

-- Dims everything behind a panel. A button, because a plain frame lets taps through to buttons below it.
function Kit.backdrop(props: Props): TextButton
	local p: Props = {
		Name = "Backdrop",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.45,
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("TextButton", p)
end

function Kit.setButton(button: TextButton, text: string?, color: Color3?, enabled: boolean?)
	if text then
		button.Text = text
	end
	if color then
		button.BackgroundColor3 = color
	end
	if enabled ~= nil then
		button.Active = enabled
		button.Interactable = enabled
		button.BackgroundTransparency = if enabled then 0 else 0.45
		button.TextTransparency = if enabled then 0 else 0.3
	end
end

-- Centered modal panel with a coloured header and close button. Returns content frame and the panel.
function Kit.panel(
	root: Instance,
	title: string,
	size: Vector2,
	onClose: (() -> ())?,
	accent: Color3?
): (Frame, Frame)
	local panel = Kit.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Kit.colors.paper,
		Active = true,
		Parent = root,
	}, {
		Kit.corner(24),
		Kit.stroke(Kit.colors.glow, 4),
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(shade(1), shade(0.72)) }),
	})
	Kit.make("Frame", {
		Name = "Header",
		BackgroundColor3 = accent or Color3.fromRGB(22, 104, 168),
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, 60),
		ZIndex = 0,
		Parent = panel,
	}, {
		Kit.corner(18),
		Kit.make("UIGradient", { Rotation = 90, Color = raised(0.1) }),
	})
	Kit.title({
		Name = "Title",
		Text = title,
		TextSize = 34,
		Size = UDim2.new(1, -160, 0, 60),
		Position = UDim2.fromOffset(28, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	if onClose then
		-- Sticks out over the corner: 86 design pixels without pushing into the content.
		Kit.button({
			Name = "Close",
			Text = "X",
			TextSize = 32,
			Color = Kit.colors.red,
			Size = UDim2.fromOffset(88, 86),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 8, 0, -10),
			ZIndex = 2,
			Parent = panel,
		}, onClose)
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

function Kit.scroll(props: Props): ScrollingFrame
	local p: Props = {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Kit.colors.glow,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}
	for k, v in props do
		p[k] = v
	end
	return Kit.make("ScrollingFrame", p)
end

-- Progress bar. Returns the frame and a setter (0..1, text).
function Kit.bar(props: Props, color: Color3): (Frame, (number, string?) -> ())
	local frame = Kit.make(
		"Frame",
		{ BackgroundColor3 = Kit.colors.ink, ClipsDescendants = true },
		{ Kit.corner(12), Kit.stroke() }
	)
	for k, v in props do
		(frame :: any)[k] = v
	end
	local fill = Kit.make(
		"Frame",
		{ BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), Parent = frame },
		{ Kit.corner(12), Kit.make("UIGradient", { Rotation = 90, Color = raised(0.18) }) }
	)
	local label = Kit.title({
		Text = "",
		Size = UDim2.fromScale(1, 1),
		TextSize = 22,
		ZIndex = 2,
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

-- One short overshoot, for a value that just changed.
function Kit.bump(gui: GuiObject, amount: number?)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = amount or 1.18
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Endless gentle breathing. Not for a button itself: its scale belongs to the press motion.
function Kit.pulse(gui: GuiObject, amount: number)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local tween = TweenService:Create(scale, info, { Scale = amount })
	tween:Play()
	scale.Destroying:Once(function()
		tween:Cancel()
	end)
end

-- Soft light beams that turn a little behind a reward.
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
	local fade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	for i = 0, 5 do
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, 0, size * 0.09),
			Rotation = i * 30,
			BackgroundColor3 = color,
			Parent = holder,
		}, { Kit.make("UIGradient", { Transparency = fade }) })
	end
	if not GuiService.ReducedMotionEnabled then
		local info = TweenInfo.new(6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(holder, info, { Rotation = 90 }):Play()
	end
	return holder
end

function Kit.popIn(gui: GuiObject)
	local scale = gui:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Parent = gui })
	if GuiService.ReducedMotionEnabled then
		return
	end
	scale.Scale = 0.8
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Dark navy glass with a glowing cyan edge, for things that float over the water. props overrides the frame.
function Kit.glass(props: Props): Frame
	local p: Props = {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.18,
		Active = true, -- a click here is not a cast
	}
	for k, v in props do
		p[k] = v
	end
	local edge = Kit.stroke(Kit.colors.glow, 2)
	edge.Transparency = 0.35
	return Kit.make("Frame", p, {
		Kit.corner(18),
		edge,
		Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(shade(1), shade(0.7)) }),
	})
end

-- Icons drawn from rounded boxes on a 40 x 40 grid: { x, y, width, height, corner, colour, rotation }.
-- x and y are the centre. A colour of nil is the icon's own colour.
local DARK, GOLD, RED = Color3.fromRGB(7, 17, 42), Color3.fromRGB(255, 200, 60), Color3.fromRGB(238, 78, 98)
local CYAN, PINK = Color3.fromRGB(72, 236, 228), Color3.fromRGB(255, 122, 144)

local ICONS: { [string]: { any } } = {
	book = {
		{ 11, 20, 17, 28, 4 },
		{ 29, 20, 17, 28, 4 },
		{ 11, 13, 10, 3, 1, DARK },
		{ 11, 20, 10, 3, 1, DARK },
		{ 29, 13, 10, 3, 1, DARK },
		{ 29, 20, 10, 3, 1, DARK },
		{ 20, 21, 4, 32, 2, GOLD },
	},
	quests = {
		{ 20, 22, 28, 34, 5 },
		{ 20, 6, 14, 8, 3, GOLD },
		{ 13, 17, 5, 5, 2, DARK },
		{ 24, 17, 12, 4, 2, DARK },
		{ 13, 25, 5, 5, 2, DARK },
		{ 24, 25, 12, 4, 2, DARK },
		{ 13, 33, 5, 5, 2, DARK },
		{ 24, 33, 12, 4, 2, DARK },
	},
	shop = {
		{ 20, 12, 18, 18, 9, GOLD },
		{ 20, 13, 10, 12, 5, DARK },
		{ 20, 26, 32, 26, 6 },
		{ 13, 19, 5, 5, 3, DARK },
		{ 27, 19, 5, 5, 3, DARK },
	},
	map = {
		{ 8, 22, 11, 30, 2 },
		{ 20, 18, 11, 30, 2, CYAN },
		{ 32, 22, 11, 30, 2 },
		{ 27, 15, 11, 11, 6, RED },
		{ 27, 20, 6, 6, 1, RED, 45 },
		{ 27, 15, 4, 4, 2, DARK },
	},
	daily = {
		{ 20, 29, 30, 20, 3 },
		{ 20, 18, 36, 9, 3 },
		{ 20, 25, 7, 28, 1, RED },
		{ 14, 9, 11, 8, 4, GOLD, 30 },
		{ 26, 9, 11, 8, 4, GOLD, -30 },
	},
	aquarium = {
		{ 20, 22, 38, 30, 5 },
		{ 20, 23, 30, 22, 3, DARK },
		{ 18, 24, 15, 10, 5, PINK },
		{ 28, 24, 7, 7, 1, PINK, 45 },
		{ 15, 22, 3, 3, 2, DARK },
		{ 30, 15, 4, 4, 2, CYAN },
		{ 20, 7, 40, 5, 2, GOLD },
	},
	coin = {
		{ 20, 20, 36, 36, 18, GOLD },
		{ 20, 20, 24, 24, 12, Color3.fromRGB(214, 146, 24) },
		{ 20, 20, 10, 16, 5, Color3.fromRGB(255, 228, 130) },
	},
	bag = {
		{ 20, 10, 18, 14, 7 },
		{ 20, 11, 10, 8, 4, DARK },
		{ 20, 25, 30, 28, 9 },
		{ 20, 29, 18, 12, 4, DARK },
		{ 20, 29, 6, 5, 2, GOLD },
	},
	fish = {
		{ 17, 20, 28, 19, 10 },
		{ 33, 20, 12, 12, 2, nil, 45 },
		{ 10, 17, 5, 5, 3, DARK },
	},
}

-- kind: book, quests, shop, map, daily, aquarium, coin, bag or fish.
function Kit.icon(parent: Instance, kind: string, size: number, color: Color3?): Frame
	local holder = Kit.make("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		Parent = parent,
	})
	for index, part in ICONS[kind] do
		local x, y, width, height, radius, own, rotation = table.unpack(part, 1, 7)
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x / 40, y / 40),
			Size = UDim2.fromScale(width / 40, height / 40),
			Rotation = rotation or 0,
			BackgroundColor3 = own or color or Kit.colors.white,
			ZIndex = index,
			Parent = holder,
		}, { Kit.corner(math.floor(radius * size / 40 + 0.5)) })
	end
	return holder
end

-- A short burst of paper squares from the middle of parent.
function Kit.confetti(parent: GuiObject, count: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local colors = { Kit.colors.glow, Kit.colors.gold, Kit.colors.red, Kit.colors.purple, Kit.colors.green }
	local random = Random.new()
	for i = 1, count do
		local piece = Kit.make("Frame", {
			Name = "Confetti",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.4),
			Size = UDim2.fromOffset(random:NextInteger(8, 14), random:NextInteger(12, 20)),
			BackgroundColor3 = colors[i % #colors + 1],
			Rotation = random:NextInteger(0, 180),
			ZIndex = 20,
			Parent = parent,
		})
		local target = UDim2.fromScale(random:NextNumber(-0.3, 1.3), random:NextNumber(-0.2, 0.9))
		local seconds = random:NextNumber(0.8, 1.4)
		local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tween = TweenService:Create(piece, info, {
			Position = target,
			Rotation = piece.Rotation + random:NextInteger(-360, 360),
			BackgroundTransparency = 1,
		})
		tween.Completed:Once(function()
			piece:Destroy()
		end)
		tween:Play()
	end
end

return Kit
