-- Quiet card at the right edge: the story quest (or the closest hunt), and a Claim button when one is done.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local QuestsScreen = require(script.Parent.QuestsScreen)
local Store = require(script.Parent.Parent.Store)

local QuestTracker = {}

-- One reminder per session: the prize can only be collected at the board, and only for a week.
local function remindPrize(profile: any): boolean
	if profile and profile.tournamentView and profile.tournamentView.prize then
		Store.toast("You won a tournament prize! Get it at the Tournament board.", "good")
		return true
	end
	return false
end

-- A finished quest first (story before hunts), else the story, else the hunt that is nearest to done.
local function pick(quests: any): (any, any)
	if quests.story and quests.story.done then
		return quests.story, "story"
	end
	for slot, hunt in quests.hunts or {} do
		if hunt.done then
			return hunt, slot
		end
	end
	if quests.story then
		return quests.story, "story"
	end
	local best, bestSlot, bestRatio = nil, nil, -1
	for slot, hunt in quests.hunts or {} do
		local ratio = hunt.progress / math.max(hunt.goal, 1)
		if ratio > bestRatio then
			best, bestSlot, bestRatio = hunt, slot, ratio
		end
	end
	return best, bestSlot
end

function QuestTracker.start()
	local root, gui = Kit.screen("QuestTracker", 5)
	local holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 90),
		Size = UDim2.fromOffset(280, 200),
		Visible = false,
		Parent = root,
	})
	local card = Kit.button({
		Name = "Open",
		Text = "",
		Kind = "glass",
		Parent = holder,
	}, function()
		Store.set("screen", "Quests")
	end)
	local title = Kit.label({
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(16, 8),
		Parent = card,
	})
	local bar, setBar = Kit.bar({
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -12),
		Size = UDim2.new(1, -32, 0, 31),
		Parent = card,
	}, Kit.accents.ember)

	local quest, slot
	local claim
	claim = Kit.button({
		Name = "Claim",
		Text = "Claim",
		Kind = "primary",
		Accent = Kit.accents.ember,
		Visible = false,
		Parent = holder,
	}, function()
		if not quest then
			return
		end
		local reward = quest.reward
		if Api.try("claimQuest", { slot = slot }) then
			QuestsScreen.celebrate(root, title, "+" .. Format.commas(reward.coins or 0) .. " coins")
		end
	end)

	-- A mouse needs less room than a thumb.
	local touch = false
	local function layout()
		local text, button = if touch then 78 else 52, if touch then 86 else 54
		local height = if claim.Visible then text + 16 else text + 56
		title.TextSize = if touch then 22 else 19
		title.Size = UDim2.new(1, -32, 0, text)
		card.Size = UDim2.fromOffset(280, height)
		claim.TextSize = if touch then 26 else 22
		claim.Size = UDim2.fromOffset(280, button)
		claim.Position = UDim2.fromOffset(0, height + 6)
	end
	Kit.onInput(function(isTouch)
		touch = isTouch
		layout()
	end)

	local wasDone = false
	local function refresh()
		local profile = Store.get("profile")
		local quests = profile and profile.questsView
		if quests then
			quest, slot = pick(quests)
		else
			quest, slot = nil, nil
		end
		local fishing = Store.get("fishing")
		local fighting = fishing and (fishing.phase == "reel" or fishing.phase == "landing")
		-- The celebration lives in this gui too, so only the card is hidden.
		holder.Visible = quest ~= nil and not fighting and Store.get("screen") == nil
		if not quest then
			return
		end
		title.Text = quest.text
		local progress = math.min(quest.progress, quest.goal)
		setBar(
			progress / math.max(quest.goal, 1),
			Format.short(progress) .. " / " .. Format.short(quest.goal)
		)
		claim.Visible = quest.done
		bar.Visible = not quest.done
		layout()
		if quest.done and not wasDone then
			Kit.popIn(claim)
		end
		wasDone = quest.done
	end

	gui.Enabled = true
	local reminded = false
	Store.on("profile", function(profile)
		reminded = reminded or remindPrize(profile)
		refresh()
	end)
	Store.on("fishing", refresh)
	Store.on("screen", refresh)
	refresh()
end

return QuestTracker
