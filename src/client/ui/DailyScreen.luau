-- Daily gift: seven cards, today lit up. Opens by itself once per session when there is something to claim.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Kit = require(script.Parent.Kit)
local QuestsScreen = require(script.Parent.QuestsScreen)
local Store = require(script.Parent.Parent.Store)

local DailyScreen = {}

local CATCHES_FIRST = 3
local CALM_SECONDS = 3 -- lets the catch card have its moment

local function nextMidnight(): number
	local now = workspace:GetServerTimeNow()
	return now - now % 86400 + 86400
end

local function openOnce()
	local calm = 0
	while true do
		task.wait(1)
		if Store.get("screen") == "Daily" then
			return
		end
		local profile = Store.get("profile")
		local fishing = Store.get("fishing")
		local ready = profile
			and profile.dailyView
			and profile.dailyView.canClaim
			and profile.stats.catches >= CATCHES_FIRST
			and Store.get("screen") == nil
			and not Store.get("cardOpen")
			and (not fishing or fishing.phase == "idle")
		calm = if ready then calm + 1 else 0
		if calm >= CALM_SECONDS then
			Store.set("screen", "Daily")
			return
		end
	end
end

function DailyScreen.start()
	local root, gui = Kit.screen("Daily", 20)
	gui.Enabled = false
	local function close()
		Store.set("screen", nil)
	end
	Kit.backdrop({ Parent = root }).Activated:Connect(close)
	local content, panel = Kit.panel(root, "Daily", Vector2.new(1000, 490), close)

	local cards = {}
	for day = 1, 7 do
		local frame = Kit.make("Frame", {
			BackgroundColor3 = Kit.colors.paperDark,
			Position = UDim2.fromOffset((day - 1) * 137 + 2, 12),
			Size = UDim2.fromOffset(130, 270),
			Parent = content,
		}, { Kit.corner(16) })
		local stroke = Kit.stroke()
		stroke.Parent = frame
		Kit.title({
			Text = "Day " .. day,
			TextSize = 26,
			Position = UDim2.fromOffset(0, 8),
			Size = UDim2.new(1, 0, 0, 32),
			Parent = frame,
		})
		local coinSize = if day == 7 then 72 else 58
		Kit.make("Frame", {
			BackgroundColor3 = Kit.colors.gold,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 86),
			Size = UDim2.fromOffset(coinSize, coinSize),
			Parent = frame,
		}, { Kit.corner(36), Kit.stroke(Color3.fromRGB(150, 95, 10), 5) })
		local coins = Kit.title({
			Text = "",
			TextSize = 26,
			TextColor3 = Kit.colors.gold,
			Position = UDim2.fromOffset(0, 128),
			Size = UDim2.new(1, 0, 0, 32),
			Parent = frame,
		})
		local bait = Kit.label({
			Text = "",
			TextSize = 20,
			Position = UDim2.fromOffset(6, 164),
			Size = UDim2.new(1, -12, 0, 68),
			Parent = frame,
		})
		local status = Kit.title({
			Text = "",
			TextSize = 22,
			Position = UDim2.fromOffset(0, 234),
			Size = UDim2.new(1, 0, 0, 30),
			Parent = frame,
		})
		cards[day] = { frame = frame, stroke = stroke, coins = coins, bait = bait, status = status }
	end

	local note = Kit.label({
		Text = "",
		TextSize = 24,
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(0, 292),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = content,
	})
	local claim
	claim = Kit.button({
		Text = "Claim",
		TextSize = 34,
		Color = Kit.colors.green,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 312 + 10),
		Size = UDim2.fromOffset(360, 88),
		Parent = content,
	}, function()
		local profile = Store.get("profile")
		local view = profile and profile.dailyView
		if not view or not view.canClaim then
			return
		end
		local reward = view.rewards[view.day]
		if Api.try("claimDaily") then
			QuestsScreen.celebrate(root, claim, "+" .. QuestsScreen.rewardText(reward))
		end
	end)

	local canClaim = false
	local function countdown()
		note.Text = if canClaim
			then "Your gift is ready!"
			else "Come back tomorrow: " .. QuestsScreen.timeLeft(nextMidnight())
	end

	local function refresh()
		local profile = Store.get("profile")
		local view = profile and profile.dailyView
		canClaim = view ~= nil and view.canClaim
		for day, card in cards do
			local reward = view and view.rewards[day]
			local today = view ~= nil and day == view.day
			local taken = view ~= nil and (day < view.day or (today and not view.canClaim))
			card.coins.Text = if reward then Format.short(reward.coins or 0) else ""
			local lines = {}
			for _, id in Gear.BAITS do
				local amount = reward and reward.baits and reward.baits[id]
				if amount and amount > 0 then
					table.insert(lines, amount .. " " .. Gear.baits[id].name)
				end
			end
			card.bait.Text = table.concat(lines, "\n")
			card.status.Text = if taken then "Claimed" elseif today then "Today" else ""
			card.status.TextColor3 = if taken then Kit.colors.green else Kit.colors.gold
			card.frame.BackgroundColor3 = if today
				then Color3.fromRGB(46, 108, 180)
				elseif day == 7 then Color3.fromRGB(92, 62, 150)
				else Kit.colors.paperDark
			card.frame.BackgroundTransparency = if taken and not today then 0.45 else 0
			card.stroke.Color = if today then Kit.colors.gold else Kit.colors.ink
			card.stroke.Thickness = if today then 6 else 3
		end
		Kit.setButton(
			claim,
			if canClaim then "Claim" else "Claimed",
			if canClaim then Kit.colors.green else Kit.colors.gray,
			canClaim
		)
		countdown()
	end

	Store.on("profile", function()
		if gui.Enabled then
			refresh()
		end
	end)
	Store.observe("screen", function(screen)
		local open = screen == "Daily"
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
			countdown()
		end
	end)
	task.spawn(openOnce)
end

return DailyScreen
