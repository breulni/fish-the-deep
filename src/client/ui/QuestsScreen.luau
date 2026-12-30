-- Quests: the story quest on top, three hunts and the daily quest below, each with its own claim button.
-- Other screens use rewardText, timeLeft and celebrate from here.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Kit = require(script.Parent.Kit)
local Store = require(script.Parent.Parent.Store)

local QuestsScreen = {}

local ACCENT = Kit.accents.ember

function QuestsScreen.rewardText(reward: any): string
	local parts = {}
	if reward and (reward.coins or 0) > 0 then
		table.insert(parts, Format.commas(reward.coins) .. " coins")
	end
	if reward and (reward.xp or 0) > 0 then
		table.insert(parts, Format.commas(reward.xp) .. " XP")
	end
	for _, id in Gear.BAITS do
		local amount = reward and reward.baits and reward.baits[id]
		if amount and amount > 0 then
			table.insert(parts, amount .. " " .. Gear.baits[id].name)
		end
	end
	return table.concat(parts, " + ")
end

-- "3d 4h", "5h 12m" or "4:05" until a server timestamp.
function QuestsScreen.timeLeft(endsAt: number): string
	local seconds = math.max(0, endsAt - workspace:GetServerTimeNow())
	if seconds >= 86400 then
		return string.format("%dd %dh", seconds // 86400, seconds % 86400 // 3600)
	end
	return Format.time(seconds)
end

-- What you just got rises out of the button in a few sparks of light. root is the scaled frame from Kit.screen.
function QuestsScreen.celebrate(root: GuiObject, from: GuiObject, text: string)
	local uiScale = root:FindFirstChildOfClass("UIScale")
	local scale = if uiScale then uiScale.Scale else 1
	local center = (from.AbsolutePosition + from.AbsoluteSize / 2 - root.AbsolutePosition) / scale

	local holder = Kit.make("Frame", {
		Name = "Celebration",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(center.X, center.Y - 50),
		Size = UDim2.fromOffset(420, 160),
		ZIndex = 20,
		Parent = root,
	})
	Kit.glow({ Size = UDim2.fromScale(1.2, 1.2), Parent = holder }, Kit.colors.ink, 0.85)
	local label = Kit.label({
		Text = text,
		FontFace = Kit.fontStrong,
		TextColor3 = Kit.colors.gold,
		TextSize = 28,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = holder,
	})
	Kit.shade(label)
	task.delay(1.8, holder.Destroy, holder)
	if GuiService.ReducedMotionEnabled then
		return
	end
	Kit.motes(holder, Kit.colors.gold, 16)
	local info = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(holder, info, { Position = UDim2.fromOffset(center.X, center.Y - 110) }):Play()
end

local function card(parent: Instance, position: UDim2, size: UDim2): Frame
	return Kit.card({ Position = position, Size = size, Parent = parent })
end

local function text(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	textSize: number,
	color: Color3?
): TextLabel
	return Kit.label({
		Position = position,
		Size = size,
		TextSize = textSize,
		TextColor3 = color or Kit.colors.white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

function QuestsScreen.start()
	local root, gui = Kit.screen("Quests", 20)
	gui.Enabled = false
	local function close()
		Store.set("screen", nil)
	end
	Kit.backdrop({ Parent = root }).Activated:Connect(close)
	local content, panel = Kit.panel(root, "Quests", Vector2.new(900, 604), close, ACCENT)

	local function claimButton(parent: Instance, props: Kit.Props, onClick: () -> ()): TextButton
		props.Parent = parent
		props.Kind = "primary"
		props.Accent = ACCENT
		props.Text = "Claim"
		props.TextSize = 24
		return Kit.button(props, onClick)
	end

	local function claim(button: TextButton, action: string, payload: any, reward: any)
		local ok = Api.try(action, payload)
		if ok then
			QuestsScreen.celebrate(root, button, "+" .. QuestsScreen.rewardText(reward))
		end
	end

	local views = {}

	-- story
	local storyCard = card(content, UDim2.new(), UDim2.new(1, 0, 0, 150))
	-- The story has a warm light at its edge; the hunts below stay quiet.
	Kit.make("Frame", {
		BackgroundColor3 = ACCENT,
		BackgroundTransparency = 0.82,
		Size = UDim2.fromScale(0.6, 1),
		ZIndex = 0,
		Parent = storyCard,
	}, { Kit.corner(8), Kit.fade("right") })
	Kit.title({
		Text = "STORY",
		TextSize = 24,
		TextColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.fromOffset(200, 28),
		Parent = storyCard,
	})
	do
		local v = {}
		v.title = text(storyCard, UDim2.fromOffset(16, 34), UDim2.new(1, -240, 0, 34), 26)
		v.title.FontFace = Kit.fontStrong
		v.hint = text(storyCard, UDim2.fromOffset(16, 68), UDim2.new(1, -240, 0, 28), 22, Kit.colors.soft)
		local bar, set = Kit.bar({
			Position = UDim2.fromOffset(16, 104),
			Size = UDim2.fromOffset(290, 31),
			Parent = storyCard,
		}, ACCENT)
		v.bar, v.setBar = bar, set
		v.reward = text(storyCard, UDim2.fromOffset(326, 94), UDim2.new(1, -546, 0, 52), 22, Kit.colors.gold)
		v.button = claimButton(storyCard, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(190, Kit.tall(64)),
		}, function()
			claim(v.button, "claimQuest", { slot = "story" }, v.data and v.data.reward)
		end)
		views.story = v
	end

	-- hunts
	for i = 1, 3 do
		local v = {}
		local frame = card(content, UDim2.fromOffset((i - 1) * 290, 160), UDim2.fromOffset(280, 254))
		v.title = text(frame, UDim2.fromOffset(14, 6), UDim2.new(1, -28, 0, 84), 22)
		v.title.TextYAlignment = Enum.TextYAlignment.Top
		Kit.fit(v.title, 22)
		local bar, set = Kit.bar({
			Position = UDim2.fromOffset(14, 94),
			Size = UDim2.new(1, -28, 0, 31),
			Parent = frame,
		}, ACCENT)
		v.bar, v.setBar = bar, set
		v.reward = text(frame, UDim2.fromOffset(14, 129), UDim2.new(1, -28, 0, 28), 22, Kit.colors.gold)
		Kit.fit(v.reward, 22)
		v.button = claimButton(frame, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 10, 1, -8),
			Size = UDim2.new(1, -20, 0, Kit.tall(64)),
		}, function()
			if v.data and not v.data.done then
				Api.try("swapQuest", { slot = i })
				return
			end
			claim(v.button, "claimQuest", { slot = i }, v.data and v.data.reward)
		end)
		views[i] = v
	end

	-- daily quest
	local daily = {}
	do
		local frame = card(content, UDim2.fromOffset(0, 424), UDim2.new(1, 0, 0, 100))
		Kit.title({
			Text = "DAILY",
			TextSize = 24,
			TextColor3 = ACCENT,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(16, 5),
			Size = UDim2.fromOffset(80, 30),
			Parent = frame,
		})
		daily.title = text(frame, UDim2.fromOffset(92, 6), UDim2.new(1, -312, 0, 30), 22)
		daily.title.FontFace = Kit.fontStrong
		local bar, set = Kit.bar({
			Position = UDim2.fromOffset(16, 54),
			Size = UDim2.fromOffset(180, 31),
			Parent = frame,
		}, ACCENT)
		daily.bar, daily.setBar = bar, set
		daily.reward = text(frame, UDim2.fromOffset(216, 38), UDim2.new(1, -436, 0, 28), 22, Kit.colors.gold)
		daily.time = text(frame, UDim2.fromOffset(216, 65), UDim2.new(1, -436, 0, 28), 22, Kit.colors.soft)
		daily.button = claimButton(frame, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(190, Kit.tall(64)),
		}, function()
			claim(daily.button, "claimDailyQuest", nil, daily.data and daily.data.reward)
		end)
	end

	local function fill(v: any, quest: any, claimed: boolean?)
		v.data = quest
		v.bar.Visible = quest ~= nil
		if not quest then
			v.title.Text = "..."
			v.reward.Text = ""
			Kit.setButton(v.button, "Claim", nil, false)
			return
		end
		v.title.Text = quest.text
		v.reward.Text = QuestsScreen.rewardText(quest.reward)
		local progress = math.min(quest.progress, quest.goal)
		v.setBar(
			progress / math.max(quest.goal, 1),
			Format.short(progress) .. " / " .. Format.short(quest.goal)
		)
		if claimed then
			Kit.setButton(v.button, "Claimed", nil, false)
		elseif quest.done then
			Kit.setButton(v.button, "Claim", "primary", true)
		else
			Kit.setButton(v.button, "Claim", nil, false)
		end
	end

	local function refresh()
		local profile = Store.get("profile")
		local quests = profile and profile.questsView
		fill(views.story, quests and quests.story)
		views.story.hint.Text = quests and quests.story and quests.story.hint or ""
		views.story.button.Visible = not (quests and not quests.story)
		if quests and not quests.story then
			views.story.title.Text = "Story complete. Great job!"
		end
		for i = 1, 3 do
			local hunt = quests and quests.hunts and quests.hunts[i]
			fill(views[i], hunt)
			if hunt and hunt.hint then
				views[i].title.Text ..= "\n" .. hunt.hint
			end
			if hunt and not hunt.done then
				Kit.setButton(views[i].button, "Swap", "plain", true)
			end
		end
		local quest = profile and profile.dailyQuestView
		fill(daily, quest, quest and quest.claimed)
		daily.time.Text = if quest then "New quest in " .. QuestsScreen.timeLeft(quest.endsAt) else ""
	end

	Store.on("profile", function()
		if gui.Enabled then
			refresh()
		end
	end)
	Store.observe("screen", function(screen)
		local open = screen == "Quests"
		if open == gui.Enabled then
			return
		end
		gui.Enabled = open
		if not open then
			return
		end
		refresh()
		Kit.popIn(panel)
		while gui.Enabled do
			task.wait(1)
			local quest = daily.data
			if quest then
				daily.time.Text = "New quest in " .. QuestsScreen.timeLeft(quest.endsAt)
			end
		end
	end)
end

return QuestsScreen
