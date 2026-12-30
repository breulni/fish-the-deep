-- The 7 day gift and the daily quest. Pure: the time (os.time) is always an argument. A day is a UTC day.
-- A missed day costs nothing: the next gift is simply the next one in the row.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.config.Daily)
local Quests = require(script.Parent.Quests)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)

local Daily = {}

local DAY = 86400

function Daily.dayNumber(now: number): number
	return math.floor(now / DAY)
end

local function scale(data): any
	return Zones.defs[Quests.bestZone(data)]
end

function Daily.reward(data, step: number)
	local base = Config.rewards[step]
	return {
		coins = base.coins * scale(data).value,
		baits = if base.baits then table.clone(base.baits) else nil,
	}
end

-- A clock that goes back never opens a gift again.
function Daily.canClaim(data, now: number): boolean
	return Daily.dayNumber(now) > data.daily.lastDay
end

-- The gift that can be claimed now, or the one claimed today.
function Daily.step(data, now: number): number
	local claimed = data.daily.streak
	if not Daily.canClaim(data, now) then
		claimed -= 1
	end
	return math.max(claimed, 0) % #Config.rewards + 1
end

function Daily.claim(data, now: number): (boolean, any)
	if not Daily.canClaim(data, now) then
		return false, "Come back tomorrow for your next gift."
	end
	local step = Daily.step(data, now)
	local reward = Daily.reward(data, step)
	data.daily.lastDay = Daily.dayNumber(now)
	data.daily.streak += 1
	return true, { day = step, reward = reward, level = Quests.grant(data, reward) }
end

function Daily.view(data, now: number)
	local rewards = {}
	for step = 1, #Config.rewards do
		rewards[step] = Daily.reward(data, step)
	end
	return {
		canClaim = Daily.canClaim(data, now),
		day = Daily.step(data, now),
		streak = data.daily.streak,
		rewards = rewards,
	}
end

-- Daily quest ----------------------------------------------------------------

function Daily.quest(day: number): any
	return Config.quests[day % #Config.quests + 1]
end

-- The day the saved progress should belong to; never earlier than what is saved.
local function questDay(data, now: number): number
	return math.max(Daily.dayNumber(now), data.dailyQuest.day)
end

-- Starts a fresh quest on a new day. Returns true when something was reset.
function Daily.roll(data, now: number): boolean
	local day = questDay(data, now)
	if day == data.dailyQuest.day then
		return false
	end
	-- A finished quest that was not collected before midnight still pays.
	local old = data.dailyQuest
	if old.day > 0 and not old.claimed and old.progress >= Daily.quest(old.day).goal then
		Quests.grant(data, Daily.questReward(data))
	end
	data.dailyQuest.day = day
	data.dailyQuest.progress = 0
	data.dailyQuest.claimed = false
	return true
end

local function advance(data, now: number, amount: (any) -> number): boolean
	Daily.roll(data, now)
	local saved = data.dailyQuest
	local quest = Daily.quest(saved.day)
	local add = amount(quest)
	if add <= 0 or saved.progress >= quest.goal then
		return false
	end
	saved.progress = math.min(quest.goal, saved.progress + add)
	return true
end

function Daily.onCatch(data, fish, now: number): boolean
	return advance(data, now, function(quest)
		if quest.kind ~= "catch" then
			return 0
		end
		local rank = Rarity.defs[Species.defs[fish.s].rarity].rank
		local good = (not quest.rarity or rank >= Rarity.defs[quest.rarity].rank)
			and (not quest.minKg or fish.w >= quest.minKg)
		return if good then 1 else 0
	end)
end

function Daily.onSell(data, count: number, coins: number, now: number): boolean
	return advance(data, now, function(quest)
		return if quest.kind == "sell" then count elseif quest.kind == "earn" then coins else 0
	end)
end

function Daily.questReward(data)
	local zone = scale(data)
	return {
		coins = Config.QUEST_COINS * zone.value,
		xp = math.floor(Config.QUEST_XP * zone.xp + 0.5),
		baits = table.clone(Config.QUEST_BAITS),
	}
end

function Daily.questView(data, now: number)
	local day, saved = questDay(data, now), data.dailyQuest
	local quest = Daily.quest(day)
	local fresh = day ~= saved.day
	local progress = if fresh then 0 else math.min(saved.progress, quest.goal)
	return {
		text = quest.text,
		progress = progress,
		goal = quest.goal,
		reward = Daily.questReward(data),
		done = progress >= quest.goal,
		claimed = not fresh and saved.claimed,
		endsAt = (day + 1) * DAY,
	}
end

function Daily.claimQuest(data, now: number): (boolean, any)
	Daily.roll(data, now)
	local saved = data.dailyQuest
	if saved.claimed then
		return false, "You already have today's reward."
	elseif saved.progress < Daily.quest(saved.day).goal then
		return false, "This quest is not done yet."
	end
	saved.claimed = true
	local reward = Daily.questReward(data)
	return true, { reward = reward, level = Quests.grant(data, reward) }
end

return Daily
