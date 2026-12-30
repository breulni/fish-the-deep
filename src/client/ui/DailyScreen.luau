-- Daily gift: seven cards, today lit up. Opens by itself once per session when there is something to claim.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Kit = require(script.Parent.Kit)
local QuestsScreen = require(script.Parent.QuestsScreen)
local Store = require(script.Parent.Parent.Store)

local DailyScreen = {}

local ACCENT = Kit.accents.brass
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
	local content, panel = Kit.panel(root, "Daily gift", Vector2.new(1000, 490), close, ACCENT)

	local cards = {}
	for day = 1, 7 do
		local frame = Kit.card({
			Position = UDim2.fromOffset((day - 1) * 137 + 2, 12),
			Size = UDim2.fromOffset(130, 270),
			Parent = content,
		})
		local glow = Kit.glow({
			Position = UDim2.new(0.5, 0, 0, 86),
			Size = UDim2.new(1, 0, 0, 150),
			Parent = frame,
		}, ACCENT, 0.4)
		Kit.title({
			Text = "DAY " .. day,
			TextSize = 26,
			Position = UDim2.fromOffset(0, 8),
			Size = UDim2.new(1, 0, 0, 32),
			Parent = frame,
		})
		-- The last day is the chest, the other days are coins.
		local picture = Kit.icon(frame, if day == 7 then "daily" else "coin", 58, Kit.colors.gold)
		picture.AnchorPoint, picture.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0, 86)
		local coins = Kit.label({
			Text = "",
			FontFace = Kit.fontStrong,
			TextSize = 26,
			TextColor3 = Kit.colors.gold,
			Position = UDim2.fromOffset(0, 126),
			Size = UDim2.new(1, 0, 0, 32),
			Parent = frame,
		})
		local bait = Kit.label({
			Text = "",
			Position = UDim2.fromOffset(4, 160),
			Size = UDim2.new(1, -8, 0, 72),
			Parent = frame,
		})
		Kit.fit(bait, 20)
		local status = Kit.label({
			Text = "",
			FontFace = Kit.fontStrong,
			Position = UDim2.fromOffset(0, 234),
			Size = UDim2.new(1, 0, 0, 30),
			Parent = frame,
		})
		cards[day] = {
			frame = frame,
			stroke = frame:FindFirstChildOfClass("UIStroke"),
			glow = glow,
			picture = picture,
			coins = coins,
			bait = bait,
			status = status,
		}
	end

	local note = Kit.label({
		Text = "",
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(0, 292),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = content,
	})
	local claim
	claim = Kit.button({
		Text = "Claim",
		TextSize = 26,
		Kind = "primary",
		Accent = ACCENT,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 324),
		Size = UDim2.fromOffset(360, Kit.tall(66)),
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
			card.status.TextColor3 = if taken then Kit.colors.soft else ACCENT
			-- Days behind you sink into the glass, today stands in the light.
			local gone = taken and not today
			card.frame.BackgroundTransparency = if gone then 0.8 elseif today then 0.2 else 0.45
			card.glow.Visible = today
			card.stroke.Color = if today then ACCENT else Kit.colors.white
			card.stroke.Transparency = if today then 0.1 else 0.88
			card.coins.TextColor3 = if gone then Kit.colors.faint else Kit.colors.gold
			card.bait.TextColor3 = if gone then Kit.colors.faint else Kit.colors.white
			Kit.tintIcon(card.picture, card.coins.TextColor3)
		end
		Kit.setButton(claim, if canClaim then "Claim" else "Claimed", nil, canClaim)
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
