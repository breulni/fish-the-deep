-- The fight with a sea monster on screen: its health, your hearts, which way to leap, the buttons, the wave that
-- takes you when you lose and the trophy when you win. Reads MonsterFight.sim every frame.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TweenService = game:GetService("TweenService")
local Client = script.Parent.Parent
local Controls = require(Client.Controls)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local MonsterFight = require(Client.MonsterFight)
local Monsters = require(Shared.config.Monsters)
local MonsterSim = require(Shared.MonsterSim)
local Store = require(Client.Store)

local MonsterHud = {}

local BAR = 460
local ALARM = Color3.fromRGB(255, 92, 70)
local TROPHY_SECONDS = 9

local function fadeOut(object: Instance, seconds: number, goal: { [string]: any }): Tween
	local tween = TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad), goal)
	tween:Play()
	return tween
end

local function header(root: Frame)
	local top = Kit.make("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(BAR + 40, 62),
		Parent = root,
	})
	local name =
		Kit.title({ Name = "Name", Text = "", TextSize = 30, Size = UDim2.new(1, 0, 0, 34), Parent = top })
	Kit.shade(name)
	local track = Kit.make("Frame", {
		Name = "Health",
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 38),
		Size = UDim2.fromOffset(BAR, 14),
		Parent = top,
	}, { Kit.corner(4), Kit.stroke(Kit.colors.white, 0.6) })
	-- The pale part shows how much the last hit took.
	local ghost = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.white,
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(1, 1),
		Parent = track,
	}, { Kit.corner(4) })
	local fill = Kit.make("Frame", {
		BackgroundColor3 = ALARM,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = track,
	}, { Kit.corner(4) })
	local shownHealth = 1
	return function(sim: any, dt: number)
		local share = sim.health / sim.params.health
		shownHealth = if sim.step < 5 then 1 else math.max(share, shownHealth - dt * 0.35)
		fill.Size, ghost.Size = UDim2.fromScale(share, 1), UDim2.fromScale(shownHealth, 1)
		fill.BackgroundColor3 = if MonsterSim.raging(sim) then Kit.colors.gold else ALARM
	end,
		name
end

-- A solid heart: a square on its corner with two round shoulders.
local function heart(parent: Instance, size: number): (Color3, number) -> ()
	local holder = Kit.make("Frame", {
		Name = "Heart",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		Parent = parent,
	})
	local pieces = {}
	local half = size * 0.5
	for _, piece in { { 0, 0, 45, 0 }, { -0.177, -0.177, 0, 0.5 }, { 0.177, -0.177, 0, 0.5 } } do
		table.insert(
			pieces,
			Kit.make(
				"Frame",
				{
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5 + piece[1], 0.5 + piece[2]),
					Size = UDim2.fromOffset(half, half),
					Rotation = piece[3],
					Parent = holder,
				},
				{
					Kit.make(
						"UICorner",
						{ CornerRadius = UDim.new(piece[4], if piece[4] == 0 then 3 else 0) }
					),
				}
			)
		)
	end
	return function(color, transparency)
		for _, piece in pieces do
			piece.BackgroundColor3, piece.BackgroundTransparency = color, transparency
		end
	end
end

-- Your own life, low in the middle so the monster stays in sight.
local function lives(root: Frame)
	local holder = Kit.glass({
		Name = "Hearts",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.fromOffset(60 * MonsterSim.HEARTS + 24, 62),
		Parent = root,
	})
	local paint = {}
	for index = 1, MonsterSim.HEARTS do
		local slot = Kit.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 42 + (index - 1) * 60, 0.5, 3),
			Parent = holder,
		})
		paint[index] = heart(slot, 58)
	end
	local last
	return function(sim: any)
		if sim.hearts == last then
			return
		end
		if last and sim.hearts < last then
			Kit.bump(holder, 1.25)
		end
		last = sim.hearts
		for index, set in paint do
			local full = index <= sim.hearts
			set(if full then Color3.fromRGB(236, 78, 74) else Kit.colors.faint, if full then 0 else 0.6)
		end
	end
end

-- A round button. The keys are shown on it when there is no touch screen.
local function actionButton(root: Frame, kind: number, name: string, icon: string, accent: Color3)
	local button = Kit.button({ Name = name, Text = "", Kind = "glass", Parent = root })
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	local rim = Kit.stroke(accent, 0.1, 2)
	local ring = Kit.make("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -12, 1, -12),
		Parent = button,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(1, 0) }), rim })
	local glow = Kit.glow({ Size = UDim2.fromScale(1, 1), Parent = button }, accent, 0.5)
	Kit.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glow })
	local picture = Kit.icon(button, icon, 60, Kit.colors.white)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	local key = Kit.label({
		Name = "Key",
		Text = "",
		TextSize = 18,
		TextColor3 = Kit.colors.soft,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -16, 0, 22),
		Parent = button,
	})
	Controls.bindMonster(kind, button)
	return {
		button = button,
		picture = picture,
		key = key,
		light = function(on: boolean)
			glow.Visible = on
			rim.Transparency = if on then 0 else 0.55
			ring.Size = UDim2.new(1, if on then -8 else -14, 1, if on then -8 else -14)
			Kit.tintIcon(picture, if on then accent:Lerp(Kit.colors.white, 0.45) else Kit.colors.soft)
		end,
	}
end

local function buttons(root: Frame)
	local left = actionButton(root, MonsterSim.LEFT, "LeapLeft", "left", Kit.accents.sea)
	local right = actionButton(root, MonsterSim.RIGHT, "LeapRight", "right", Kit.accents.sea)
	local strike = actionButton(root, MonsterSim.HIT, "Harpoon", "harpoon", Kit.accents.brass)
	Kit.onInput(function(touch, input)
		local pad = input == Enum.PreferredInput.Gamepad
		local size = if touch then 150 else 96
		for index, entry in { left, right } do
			entry.button.AnchorPoint = Vector2.new(0, 1)
			entry.button.Size = UDim2.fromOffset(size, size)
			entry.button.Position = UDim2.new(0, 22 + (index - 1) * (size + 18), 1, -22)
			entry.key.Text = if touch
				then ""
				elseif pad then (if index == 1 then "L1" else "R1")
				else (if index == 1 then "A" else "D")
			entry.picture.Position = UDim2.new(0.5, 0, 0.5, if touch then 0 else -8)
			entry.picture.Size = UDim2.fromOffset(if touch then 72 else 44, if touch then 72 else 44)
		end
		local big = if touch then 184 else 124
		strike.button.AnchorPoint = Vector2.new(1, 1)
		strike.button.Size = UDim2.fromOffset(big, big)
		strike.button.Position = UDim2.new(1, -24, 1, -22)
		strike.key.Text = if touch then "" elseif pad then "X" else "Space"
		strike.picture.Position = UDim2.new(0.5, 0, 0.5, if touch then 0 else -8)
		strike.picture.Size = UDim2.fromOffset(if touch then 84 else 54, if touch then 84 else 54)
	end)
	return function(sim: any)
		local danger = sim.phase == "windup"
		left.light(danger and sim.side == 1)
		right.light(danger and sim.side == -1)
		strike.light(sim.phase == "open")
	end
end

-- The side it comes down on turns red, and the middle says what to do with a line that runs out.
local function warnings(root: Frame)
	local edges = {}
	for _, side in { -1, 1 } do
		edges[side] = Kit.make("Frame", {
			Name = "Danger",
			BackgroundColor3 = ALARM,
			AnchorPoint = Vector2.new(if side == 1 then 1 else 0, 0.5),
			Position = UDim2.fromScale(if side == 1 then 1.05 else -0.05, 0.5),
			Size = UDim2.fromScale(0.42, 1.4),
			Visible = false,
			Parent = root,
		}, {
			Kit.make("UIGradient", {
				Rotation = if side == 1 then 180 else 0,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.35),
					NumberSequenceKeypoint.new(0.5, 0.85),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	local holder = Kit.make("Frame", {
		Name = "Call",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -140),
		Size = UDim2.fromOffset(560, 84),
		Parent = root,
	})
	local text =
		Kit.title({ Name = "Text", Text = "", TextSize = 52, Size = UDim2.new(1, 0, 0, 62), Parent = holder })
	Kit.shade(text)
	local time = Kit.make("Frame", {
		Name = "Time",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(240, 6),
		Parent = holder,
	}, { Kit.corner(3) })
	local last
	return function(sim: any)
		local call, color = "", Kit.colors.white
		if sim.phase == "windup" then
			local safe = sim.lane == -sim.side
			call = if safe then "SAFE!" elseif sim.side == 1 then "LEAP LEFT!" else "LEAP RIGHT!"
			color = if safe then Kit.colors.good else ALARM
		elseif sim.phase == "open" then
			call, color = "STRIKE NOW!", Kit.colors.gold
		elseif sim.phase == "rest" and sim.taken + sim.dodged == 0 then
			call = "Throw your harpoon!"
		end
		if call ~= last then
			last = call
			text.Text, text.TextColor3, time.BackgroundColor3 = call, color, color
			text.TextSize = if sim.phase == "rest" then 36 else 52
			if call ~= "" then
				Kit.bump(holder, 1.14)
			end
		end
		local timed = sim.phase == "windup" or sim.phase == "open"
		time.Visible = timed
		time.Size = UDim2.fromOffset(240 * sim.left / sim.length, 6)
		for side, edge in edges do
			edge.Visible = sim.phase == "windup" and sim.side == side
			if edge.Visible then
				local beat = if GuiService.ReducedMotionEnabled
					then 1
					else 0.75 + 0.25 * math.sin(sim.step * 0.5)
				edge.BackgroundTransparency = 1 - math.min((1 - sim.left / sim.length) * 2.5, 1) * 0.8 * beat
			end
		end
	end
end

local function intro(root: Frame)
	local holder = Kit.make("Frame", {
		Name = "Intro",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.fromOffset(460, 160),
		Parent = root,
	})
	local text = Kit.label({
		Text = "That is no fish. Survive and win a trophy!",
		FontFace = Kit.fontStrong,
		TextSize = 24,
		Size = UDim2.new(1, 0, 0, 60),
		Parent = holder,
	})
	Kit.shade(text)
	Kit.button({
		Name = "Cut",
		Text = "Cut the line",
		TextSize = 24,
		Kind = "glass",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(230, 86),
		Parent = holder,
	}, MonsterFight.cut)
	return holder
end

-- Lies over everything: red when it hits you, dark water when you go overboard.
local function washes()
	local root, gui = Kit.screen("MonsterWash", 40)
	local sheet = Kit.make("Frame", {
		BackgroundColor3 = ALARM,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.6, 1.6),
		Parent = root,
	})
	local message = Kit.title({
		Text = "",
		TextSize = 54,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(900, 70),
		ZIndex = 2,
		Parent = root,
	})
	gui.Enabled = true
	local round = 0
	local function hurt()
		round += 1
		sheet.BackgroundColor3, sheet.BackgroundTransparency = ALARM, 0.55
		fadeOut(sheet, 0.6, { BackgroundTransparency = 1 })
	end
	local function drown()
		round += 1
		local this = round
		sheet.BackgroundColor3 = Color3.fromRGB(4, 20, 30)
		message.Text = "WASHED ASHORE"
		fadeOut(sheet, 0.7, { BackgroundTransparency = 0 })
		fadeOut(message, 0.7, { TextTransparency = 0 })
		task.delay(2.6, function()
			if round == this then
				fadeOut(sheet, 0.9, { BackgroundTransparency = 1 })
				fadeOut(message, 0.5, { TextTransparency = 1 })
				Store.toast("It got away, but you lost nothing. Watch which way it leans!", "info")
			end
		end)
	end
	return hurt, drown
end

local function trophy()
	local root, gui = Kit.screen("Trophy", 30)
	gui.Enabled = false
	local round = 0
	local function close()
		round += 1
		gui.Enabled = false
		Kit.clear(root)
	end
	Store.on("trophy", function(result)
		close()
		local this = round
		local def = Monsters.defs[result.monster]
		local card = Kit.glass({
			Name = "Card",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(520, 420),
			BackgroundTransparency = 0.12,
			Parent = root,
		})
		Kit.glow(
			{ Size = UDim2.fromOffset(420, 300), Position = UDim2.new(0.5, 0, 0, 80), Parent = card },
			def.glow,
			0.35
		)
		local picture = Kit.icon(card, "trophy", 88, def.glow:Lerp(Kit.colors.white, 0.35))
		picture.AnchorPoint, picture.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 20)
		local function line(y: number, height: number, props: Kit.Props): TextLabel
			props.Position, props.Size, props.Parent =
				UDim2.fromOffset(20, y), UDim2.new(1, -40, 0, height), card
			return Kit.label(props)
		end
		line(116, 26, {
			Text = if result.first then "FIRST VICTORY" elseif result.record then "NEW RECORD" else "VICTORY",
			FontFace = Kit.fontStrong,
			TextColor3 = Kit.accents.brass,
		})
		line(142, 52, { Text = def.name, FontFace = Kit.fontBold, TextSize = 46 })
		line(196, 28, { Text = Format.commas(result.weight) .. " kg", TextColor3 = Kit.colors.soft })
		line(232, 34, {
			Text = `+{Format.commas(result.coins)} coins     +{Format.commas(result.xp)} XP`,
			FontFace = Kit.fontStrong,
			TextSize = 26,
			TextColor3 = Kit.colors.gold,
		})
		if result.first then
			line(268, 30, {
				Text = `Title "{result.title}"  +  {result.bait} Radiant Bait`,
				TextColor3 = Kit.colors.good,
			})
		end
		Kit.button({
			Name = "Continue",
			Text = "Continue",
			TextSize = 26,
			Kind = "primary",
			Accent = Kit.accents.brass,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -20),
			Size = UDim2.fromOffset(260, 86),
			Parent = card,
		}, close)
		gui.Enabled = true
		Kit.popIn(card)
		Kit.motes(card, def.glow, 18)
		task.delay(TROPHY_SECONDS, function()
			if round == this then
				close()
			end
		end)
	end)
	Store.on("fishing", function(state)
		if state and state.phase == "casting" then
			close()
		end
	end)
end

function MonsterHud.start()
	local root, gui = Kit.screen("MonsterHud", 12)
	gui.Enabled = false
	local showWarnings = warnings(root)
	local showHeader, name = header(root)
	local controls = Kit.make("Frame", {
		Name = "Buttons",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = root,
	})
	local showButtons = buttons(controls)
	local showLives = lives(controls)
	local start = intro(root)
	local hurt, drown = washes()
	trophy()

	local taken = 0
	local connection: RBXScriptConnection?
	local function draw(dt: number)
		local sim = MonsterFight.sim
		if not sim then
			return
		end
		if sim.taken ~= taken then
			taken = sim.taken
			hurt()
		end
		start.Visible = sim.phase == "intro"
		controls.Visible = sim.phase ~= "intro"
		showHeader(sim, dt)
		showWarnings(sim)
		showButtons(sim)
		showLives(sim)
	end
	Store.on("monster", function(monster)
		gui.Enabled = monster ~= nil
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if monster then
			taken = 0
			name.Text = string.upper(Monsters.defs[monster.id].name)
			draw(0)
			connection = RunService.RenderStepped:Connect(draw)
		end
	end)
	Store.on("monsterEnd", function(result)
		if result == "lost" then
			drown()
		end
	end)
end

return MonsterHud
