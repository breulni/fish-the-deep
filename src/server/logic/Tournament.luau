-- The weekly heaviest fish contest. Pure: the time is an argument and the shared ranking is reached through a
-- store object { write(week, userId, score) -> ok, top(week, count) -> { { userId, score } }? }.
local Quests = require(script.Parent.Quests)

local Tournament = {}

Tournament.TOP = 50
Tournament.CACHE_SECONDS = 60
Tournament.WRITE_SECONDS = 30
Tournament.CLAIM_DELAY = 120 -- lets the last catches of a week reach the ranking before prizes are decided
Tournament.PARTICIPATION_KG = 1

-- { best rank in the tier, last rank in the tier, prize }
Tournament.PRIZES = {
	{ 1, 1, { coins = 20000, baits = { Radiant = 10 } } },
	{ 2, 3, { coins = 10000, baits = { Radiant = 6 } } },
	{ 4, 10, { coins = 5000, baits = { Radiant = 3 } } },
	{ 11, 50, { coins = 2000, baits = { Lucky = 3 } } },
}
Tournament.PARTICIPATION = { coins = 500, baits = { Lucky = 1 } }

local DAY = 86400

-- Weeks start on Monday 00:00 UTC (1 January 1970 was a Thursday).
function Tournament.week(now: number): number
	return math.floor((math.floor(now / DAY) + 3) / 7)
end

function Tournament.endsAt(week: number): number
	return ((week + 1) * 7 - 3) * DAY
end

-- Rankings store whole numbers: hundredths of a kilo.
function Tournament.score(weight: number): number
	return math.floor(weight * 100 + 0.5)
end

-- Moves the save to the current week, remembering the old result for its prize.
function Tournament.roll(data, now: number): boolean
	local saved, week = data.tournament, Tournament.week(now)
	if week <= saved.week then
		return false
	end
	if saved.best > 0 then
		saved.lastWeek, saved.lastBest = saved.week, saved.best
	end
	saved.week, saved.best, saved.species = week, 0, ""
	return true
end

-- Returns true when this fish is the new weekly best.
function Tournament.record(data, fish, now: number): boolean
	Tournament.roll(data, now)
	local saved = data.tournament
	if Tournament.week(now) ~= saved.week or not (fish.w > saved.best) then
		return false
	end
	saved.best, saved.species = fish.w, fish.s
	return true
end

-- Last week's result when its prize can still be claimed: { week, best }.
function Tournament.pending(data, now: number): any
	local saved, week = data.tournament, Tournament.week(now) - 1
	if now < Tournament.endsAt(week) + Tournament.CLAIM_DELAY or saved.claimedWeek >= week then
		return nil
	end
	local best = if saved.week == week then saved.best elseif saved.lastWeek == week then saved.lastBest else 0
	return if best > 0 then { week = week, best = best } else nil
end

function Tournament.prize(rank: number?, best: number): any
	local prize
	for _, tier in Tournament.PRIZES do
		if rank and rank >= tier[1] and rank <= tier[2] then
			prize = tier[3]
		end
	end
	if not prize and best >= Tournament.PARTICIPATION_KG then
		prize = Tournament.PARTICIPATION
	end
	return if prize then { coins = prize.coins, baits = table.clone(prize.baits) } else nil
end

-- week is the week the rank was looked up for, so a rank can never pay out for another week.
function Tournament.claim(data, week: number, rank: number?, now: number): (boolean, any)
	local pending = Tournament.pending(data, now)
	if not pending or pending.week ~= week then
		return false, "There is no prize to collect."
	end
	local reward = Tournament.prize(rank, pending.best)
	if not reward then
		return false, "Catch a fish of 1 kg or more to get a prize."
	end
	data.tournament.claimedWeek = week
	Quests.grant(data, reward)
	return true, { rank = rank, reward = reward }
end

-- The ranking: throttled writes and a cached top list, on top of the store.
function Tournament.board(store, clock: () -> number)
	local board = {}
	local here = {} -- [week][userId] = best score seen by this server
	local waiting = {} -- [userId][week] = score not written yet
	local lastWrite = {} -- [userId] = time of the last attempt
	local writing = {}
	local cache = {} -- [week] = { at, entries, reliable }

	-- force skips the pause, for players who leave.
	function board.flush(userId: number, force: boolean?)
		local scores = waiting[userId]
		if not scores or writing[userId] then
			return
		end
		if not force and lastWrite[userId] and clock() - lastWrite[userId] < Tournament.WRITE_SECONDS then
			return
		end
		writing[userId], lastWrite[userId] = true, clock()
		for week, score in table.clone(scores) do
			local ok, written = pcall(store.write, week, userId, score)
			-- A better fish may have arrived while the write was busy.
			if ok and written and scores[week] == score then
				scores[week] = nil
			end
		end
		writing[userId] = nil
		if not next(scores) then
			waiting[userId] = nil
		end
	end

	function board.submit(week: number, userId: number, score: number)
		here[week] = here[week] or {}
		if score <= (here[week][userId] or 0) then
			return
		end
		here[week][userId] = score
		waiting[userId] = waiting[userId] or {}
		waiting[userId][week] = score
		board.flush(userId)
	end

	function board.tick(force: boolean?)
		for userId in table.clone(waiting) do
			board.flush(userId, force)
		end
	end

	-- Returns entries { { userId, score } } best first, and whether they come from the shared store.
	function board.top(week: number): ({ any }, boolean)
		local entry = cache[week]
		if not entry then
			entry = { entries = {}, reliable = false }
			cache[week] = entry
		end
		if not entry.at or clock() - entry.at >= Tournament.CACHE_SECONDS then
			entry.at = clock() -- set first, so requests during the read do not read again
			local ok, list = pcall(store.top, week, Tournament.TOP)
			if ok and list then
				entry.entries, entry.reliable = list, true
			else
				entry.reliable = false
			end
		end
		local scores = {}
		for _, row in entry.entries do
			scores[row.userId] = row.score
		end
		for userId, score in here[week] or {} do
			scores[userId] = math.max(score, scores[userId] or 0)
		end
		local result = {}
		for userId, score in scores do
			table.insert(result, { userId = userId, score = score })
		end
		table.sort(result, function(a, b)
			if a.score ~= b.score then
				return a.score > b.score
			end
			return a.userId < b.userId
		end)
		while #result > Tournament.TOP do
			table.remove(result)
		end
		return result, entry.reliable
	end

	function board.rank(week: number, userId: number): (number?, boolean)
		local entries, reliable = board.top(week)
		for rank, row in entries do
			if row.userId == userId then
				return rank, reliable
			end
		end
		return nil, reliable
	end

	return board
end

return Tournament
