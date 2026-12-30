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

-- A little shower of coins out of a button. root is the scaled frame from Kit.screen.
function QuestsScreen.celebrate(root: GuiObject, from: GuiObject, text: string)
	local uiScale = root:FindFirstChildOfClass("UIScale")
	local scale = if uiScale then uiScale.Scale else 1
	local center = (from.AbsolutePosition + from.AbsoluteSize / 2 - root.AbsolutePosition) / scale

	local label = Kit.title({
		Text = text,
		TextColor3 = Kit.colors.gold,
		TextSize = 32,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(center.X, center.Y - 50),
		Size = UDim2.fromOffset(520, 80),
		ZIndex = 20,
		Parent = root,
	})
	task.delay(1.6, label.Destroy, label)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local info = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, info, { Position = UDim2.fromOffset(center.X, center.Y - 130) }):Play()

	local random = Random.new()
	for i = 1, 14 do
		local coin = Kit.make("Frame", {
			BackgroundColor3 = Kit.colors.gold,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(center.X, center.Y),
			Size = UDim2.fromOffset(26, 26),
			ZIndex = 19,
			Parent = root,
		}, { Kit.corner(13), Kit.stroke(Color3.fromRGB(150, 95, 10), 3) })
		local angle = math.rad(i / 14 * 360)
		local reach = random:NextNumber(70, 170)
		local x, y = center.X + math.cos(angle) * reach, center.Y + math.sin(angle) * reach
		local fly =
			TweenInfo.new(random:NextNumber(0.5, 0.9), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(coin, fly, { Position = UDim2.fromOffset(x, y) }):Play()
		TweenService
			:Create(
				coin,
				TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.7),
				{
					BackgroundTransparency = 1,
				}
			)
			:Play()
		task.delay(1.2, coin.Destroy, coin)
	end
end

local function card(parent: Instance, position: UDim2, size: UDim2): Frame
	return Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		Position = position,
		Size = size,
		Parent = parent,
	}, { Kit.corner(16), Kit.stroke() })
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
	local content, panel = Kit.panel(root, "Quests", Vector2.new(900, 570), close)

	local function claimButton(parent: Instance, props: Kit.Props, onClick: () -> ()): TextButton
		props.Parent = parent
		props.Color = Kit.colors.green
		props.Text = "Claim"
		props.TextSize = 30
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
	storyCard.BackgroundColor3 = Color3.fromRGB(36, 84, 148)
	Kit.title({
		Text = "Story",
		TextSize = 24,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.fromOffset(200, 28),
		Parent = storyCard,
	})
	do
		local v = {}
		v.title = text(storyCard, UDim2.fromOffset(16, 36), UDim2.new(1, -240, 0, 34), 28)
		v.hint = text(storyCard, UDim2.fromOffset(16, 70), UDim2.new(1, -240, 0, 24), 20, Kit.colors.soft)
		local bar, set = Kit.bar({
			Position = UDim2.fromOffset(16, 106),
			Size = UDim2.fromOffset(320, 30),
			Parent = storyCard,
		}, Kit.colors.glow)
		v.bar, v.setBar = bar, set
		v.reward = text(storyCard, UDim2.fromOffset(348, 100), UDim2.new(1, -572, 0, 44), 20, Kit.colors.gold)
		v.button = claimButton(storyCard, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(190, 90),
		}, function()
			claim(v.button, "claimQuest", { slot = "story" }, v.data and v.data.reward)
		end)
		views.story = v
	end

	-- hunts
	for i = 1, 3 do
		local v = {}
		local frame = card(content, UDim2.fromOffset((i - 1) * 290, 160), UDim2.fromOffset(280, 220))
		-- These limits are screen pixels, the UIScale of a phone does not shrink them; 8 keeps long quests whole.
		v.title = text(frame, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 52), 22)
		v.title.TextScaled = true
		Kit.make("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 8, Parent = v.title })
		local bar, set = Kit.bar({
			Position = UDim2.fromOffset(12, 62),
			Size = UDim2.new(1, -24, 0, 28),
			Parent = frame,
		}, Kit.colors.glow)
		v.bar, v.setBar = bar, set
		v.reward = text(frame, UDim2.fromOffset(12, 94), UDim2.new(1, -24, 0, 30), 20, Kit.colors.gold)
		v.reward.TextScaled = true
		Kit.make("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 8, Parent = v.reward })
		v.button = claimButton(frame, {
			Position = UDim2.fromOffset(12, 126),
			Size = UDim2.new(1, -24, 0, 86),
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
		local frame = card(content, UDim2.fromOffset(0, 390), UDim2.new(1, 0, 0, 100))
		Kit.title({
			Text = "Daily",
			TextSize = 24,
			TextColor3 = Kit.colors.glow,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(0, 90, 1, 0),
			Parent = frame,
		})
		daily.title = text(frame, UDim2.fromOffset(104, 6), UDim2.new(1, -324, 0, 30), 22)
		local bar, set = Kit.bar({
			Position = UDim2.fromOffset(104, 40),
			Size = UDim2.fromOffset(240, 28),
			Parent = frame,
		}, Kit.colors.glow)
		daily.bar, daily.setBar = bar, set
		daily.reward = text(frame, UDim2.fromOffset(356, 34), UDim2.new(1, -576, 0, 44), 20, Kit.colors.gold)
		daily.time = text(frame, UDim2.fromOffset(104, 70), UDim2.new(1, -324, 0, 24), 20, Kit.colors.soft)
		daily.button = claimButton(frame, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(190, 86),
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
			Kit.setButton(v.button, "Claim", Kit.colors.gray, false)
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
			Kit.setButton(v.button, "Claimed", Kit.colors.gray, false)
		elseif quest.done then
			Kit.setButton(v.button, "Claim", Kit.colors.green, true)
		else
			Kit.setButton(v.button, "Claim", Kit.colors.gray, false)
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
				Kit.setButton(views[i].button, "Swap", Kit.colors.blue, true)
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
