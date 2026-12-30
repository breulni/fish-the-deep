-- Weekly heaviest fish: the rule, time left, your best fish, the top 50 and the prize to collect.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local FishIcon = require(script.Parent.FishIcon)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local QuestsScreen = require(script.Parent.QuestsScreen)
local Species = require(Shared.config.Species)
local Store = require(script.Parent.Parent.Store)

local TournamentScreen = {}

local ROWS = 50
local REFRESH = 30
local MEDALS = { Kit.colors.gold, Color3.fromRGB(215, 225, 240), Color3.fromRGB(230, 150, 90) }

function TournamentScreen.start()
	local root, gui = Kit.screen("Tournament", 20)
	gui.Enabled = false
	local function close()
		Store.set("screen", nil)
	end
	Kit.backdrop({ Parent = root }).Activated:Connect(close)
	local content, panel = Kit.panel(root, "Tournament", Vector2.new(1000, 570), close)

	local function text(y: number, height: number, size: number, color: Color3?): TextLabel
		return Kit.label({
			Text = "",
			TextSize = size,
			TextColor3 = color or Kit.colors.white,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(370, height),
			Parent = content,
		})
	end

	text(0, 60, 24).Text = "Catch the heaviest fish this week to win."
	local timer = text(62, 30, 24, Kit.colors.glow)

	local bestCard = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		Position = UDim2.fromOffset(0, 100),
		Size = UDim2.fromOffset(370, 180),
		Parent = content,
	}, { Kit.corner(16), Kit.stroke() })
	local iconSlot = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6, 30),
		Size = UDim2.fromOffset(160, 140),
		Parent = bestCard,
	})
	Kit.title({
		Text = "Your best fish",
		TextSize = 24,
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = bestCard,
	})
	local function bestText(y: number, height: number, size: number, color: Color3?): TextLabel
		return Kit.label({
			Text = "",
			TextSize = size,
			TextColor3 = color or Kit.colors.white,
			Position = UDim2.fromOffset(170, y),
			Size = UDim2.fromOffset(192, height),
			Parent = bestCard,
		})
	end
	local bestName = bestText(36, 52, 22)
	local bestWeight = bestText(92, 36, 30, Kit.colors.gold)
	local bestRank = bestText(134, 30, 22, Kit.colors.soft)

	local prizes = text(288, 104, 20, Kit.colors.soft)
	local claim
	claim = Kit.button({
		Text = "Claim prize",
		TextSize = 30,
		Color = Kit.colors.green,
		Position = UDim2.fromOffset(0, 398),
		Size = UDim2.fromOffset(370, 88),
		Visible = false,
		Parent = content,
	}, function()
		local profile = Store.get("profile")
		local view = profile and profile.tournamentView
		local prize = view and view.prize
		if prize and Api.try("claimTournament") then
			QuestsScreen.celebrate(root, claim, "+" .. QuestsScreen.rewardText(prize))
		end
	end)

	local list = Kit.scroll({
		Position = UDim2.fromOffset(386, 0),
		Size = UDim2.new(1, -386, 1, 0),
		Parent = content,
	})
	Kit.make(
		"UIListLayout",
		{ Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }
	)
	local status = Kit.label({
		Text = "Loading...",
		TextSize = 24,
		TextColor3 = Kit.colors.soft,
		Size = UDim2.new(1, -16, 0, 60),
		Parent = list,
	})

	local rows = {}
	local function row(index: number)
		if rows[index] then
			return rows[index]
		end
		local frame = Kit.make("Frame", {
			BackgroundColor3 = Kit.colors.paperDark,
			Size = UDim2.new(1, -16, 0, 44),
			LayoutOrder = index,
			Parent = list,
		}, { Kit.corner(10) })
		local function column(position: UDim2, size: UDim2, align: Enum.TextXAlignment): TextLabel
			return Kit.label({
				TextSize = 22,
				TextXAlignment = align,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextWrapped = false,
				Position = position,
				Size = size,
				Parent = frame,
			})
		end
		rows[index] = {
			frame = frame,
			rank = column(UDim2.fromOffset(10, 0), UDim2.new(0, 52, 1, 0), Enum.TextXAlignment.Left),
			name = column(UDim2.fromOffset(66, 0), UDim2.new(1, -212, 1, 0), Enum.TextXAlignment.Left),
			weight = column(UDim2.new(1, -140, 0, 0), UDim2.new(0, 128, 1, 0), Enum.TextXAlignment.Right),
		}
		return rows[index]
	end

	local board = nil -- last answer of getTournament
	local shownIcon = ""

	local function refresh()
		local profile = Store.get("profile")
		local view = profile and profile.tournamentView
		local you = board and board.you
		local species = view and Species.defs[view.species] and view.species or ""
		if species ~= shownIcon then
			shownIcon = species
			Kit.clear(iconSlot)
			if species ~= "" then
				FishIcon.new({ Size = UDim2.fromScale(1, 1), Parent = iconSlot }, species)
			end
		end
		local weight = view and view.best or 0
		bestName.Text = if species ~= "" then Species.defs[species].name else "No fish yet this week"
		bestWeight.Text = if weight > 0 then Format.weight(weight) else ""
		bestRank.Text = if you and you.rank then "Rank #" .. you.rank else ""

		local prize = view and view.prize
		claim.Visible = prize ~= nil
		local lines = {}
		for _, entry in board and board.prizes or {} do
			table.insert(lines, entry.label .. ": " .. QuestsScreen.rewardText(entry))
		end
		prizes.Text = if prize
			then "Your prize for last week:\n" .. QuestsScreen.rewardText(prize)
			elseif #lines > 0 then table.concat(lines, "\n")
			else "When the week ends, the best anglers win coins and bait."
	end

	local function countdown()
		local profile = Store.get("profile")
		local view = profile and profile.tournamentView
		local endsAt = board and board.endsAt or view and view.endsAt
		timer.Text = if endsAt then "Ends in " .. QuestsScreen.timeLeft(endsAt) else ""
	end

	local function fillList()
		local entries = board and board.entries or {}
		status.Visible = #entries == 0
		status.Text = if board then "Nobody has a fish yet. Be the first!" else "Loading..."
		for index = 1, math.max(#rows, math.min(#entries, ROWS)) do
			local entry = entries[index]
			local v = row(index)
			v.frame.Visible = entry ~= nil and index <= ROWS
			if entry then
				local mine = entry.userId == game:GetService("Players").LocalPlayer.UserId
				v.rank.Text = "#" .. entry.rank
				v.rank.TextColor3 = MEDALS[entry.rank] or Kit.colors.soft
				v.name.Text = entry.name
				v.weight.Text = Format.weight(entry.weight)
				v.frame.BackgroundColor3 = if mine then Kit.colors.blue else Kit.colors.paperDark
			end
		end
	end

	local session = 0
	Store.on("profile", function()
		if gui.Enabled then
			refresh()
		end
	end)
	Store.observe("screen", function(screen)
		local open = screen == "Tournament"
		if open == gui.Enabled then
			return
		end
		gui.Enabled = open
		session += 1
		if not open then
			return
		end
		local mine = session
		refresh()
		fillList()
		countdown()
		Kit.popIn(panel)
		task.spawn(function()
			while mine == session do
				local ok, result = Api.request("getTournament")
				if mine ~= session then
					return
				end
				if ok then
					board = result
					refresh()
					fillList()
				elseif not board then
					status.Text = if type(result) == "string" then result else "Try again later."
				end
				task.wait(if ok then REFRESH else 5)
			end
		end)
		while mine == session do
			countdown()
			task.wait(1)
		end
	end)
end

return TournamentScreen
