-- The weekly heaviest fish contest.
return function(t)
	local logic = game:GetService("ServerScriptService").Server.logic
	local PlayerData = require(logic.PlayerData)
	local Tournament = require(logic.Tournament)
	local expect = t.expect

	local DAY = 86400
	local week = 2900
	local start = Tournament.endsAt(week - 1)
	local later = Tournament.endsAt(week) + Tournament.CLAIM_DELAY

	local function fish(w)
		return { s = "PebbleMinnow", w = w }
	end

	t.test("weeks run Monday to Monday in UTC", function()
		-- 1 January 2024 was a Monday.
		local monday = 1704067200
		expect.equal(Tournament.week(monday), Tournament.week(monday - 1) + 1)
		expect.equal(Tournament.week(monday + 7 * DAY - 1), Tournament.week(monday))
		expect.equal(Tournament.endsAt(Tournament.week(monday)), monday + 7 * DAY)
	end)

	t.test("only a better fish counts, and a new week keeps the old result", function()
		local data = PlayerData.template()
		expect.truthy(Tournament.record(data, fish(2), start))
		expect.falsy(Tournament.record(data, fish(1), start + 1))
		expect.falsy(Tournament.record(data, fish(2), start + 2))
		expect.truthy(Tournament.record(data, fish(0.5), Tournament.endsAt(week)))
		expect.equal(data.tournament.lastBest, 2)
		expect.equal(data.tournament.week, week + 1)
		expect.falsy(Tournament.record(data, fish(99), start)) -- clock went back
	end)

	t.test("prizes follow the final rank", function()
		expect.equal(Tournament.prize(1, 5).coins, 20000)
		expect.equal(Tournament.prize(3, 5).coins, 10000)
		expect.equal(Tournament.prize(4, 5).coins, 5000)
		expect.equal(Tournament.prize(50, 0.2).coins, 2000)
		expect.equal(Tournament.prize(51, 5).coins, 500)
		expect.equal(Tournament.prize(nil, 1).coins, 500)
		expect.equal(Tournament.prize(nil, 0.99), nil)
	end)

	t.test("last week's prize is claimed once, after the delay", function()
		local data = PlayerData.template()
		expect.falsy(Tournament.claim(data, week, 1, later))
		Tournament.record(data, fish(3), start)
		expect.equal(Tournament.pending(data, Tournament.endsAt(week)), nil)
		expect.falsy(Tournament.claim(data, week - 1, 1, later))
		local coins = data.coins
		expect.truthy(Tournament.claim(data, week, 1, later))
		expect.equal(data.coins, coins + 20000)
		expect.falsy(Tournament.claim(data, week, 1, later))
		Tournament.record(data, fish(1), later) -- rolling over does not open it again
		expect.falsy(Tournament.claim(data, week, 1, later))
	end)

	t.test("the prize survives a catch in the new week and expires after it", function()
		local data = PlayerData.template()
		Tournament.record(data, fish(3), start)
		Tournament.record(data, fish(1), later)
		expect.equal(Tournament.pending(data, later).best, 3)
		expect.equal(Tournament.pending(data, later + 7 * DAY).best, 1)
		expect.equal(Tournament.pending(data, later + 14 * DAY), nil)
	end)

	local function fakeStore()
		local store = { saved = {}, writes = 0, reads = 0, fail = false }
		function store.write(w, userId, score)
			store.writes += 1
			if store.fail then
				return false
			end
			store.saved[w] = store.saved[w] or {}
			store.saved[w][userId] = math.max(score, store.saved[w][userId] or 0)
			return true
		end
		function store.top(w)
			store.reads += 1
			if store.fail then
				error("no data store")
			end
			local list = {}
			for userId, score in store.saved[w] or {} do
				table.insert(list, { userId = userId, score = score })
			end
			return list
		end
		return store
	end

	t.test("writes only improvements and at most once per 30 s", function()
		local store, now = fakeStore(), 1000
		local board = Tournament.board(store, function()
			return now
		end)
		board.submit(week, 5, 100)
		board.submit(week, 5, 90)
		board.submit(week, 5, 100)
		expect.equal(store.writes, 1)
		board.submit(week, 5, 200)
		board.submit(week, 5, 300)
		board.tick()
		expect.equal(store.writes, 1)
		now += 30
		board.tick()
		expect.equal(store.writes, 2)
		expect.equal(store.saved[week][5], 300)
		now += 100
		board.tick()
		expect.equal(store.writes, 2)
		board.submit(week, 5, 400)
		board.submit(week, 5, 500)
		board.flush(5, true) -- leaving
		expect.equal(store.saved[week][5], 500)
	end)

	t.test("a failed write is tried again", function()
		local store, now = fakeStore(), 0
		local board = Tournament.board(store, function()
			return now
		end)
		store.fail = true
		board.submit(week, 5, 100)
		store.fail, now = false, 30
		board.tick()
		expect.equal(store.saved[week][5], 100)
	end)

	t.test("the top list is cached, ordered, capped and works without a store", function()
		local store, now = fakeStore(), 0
		store.saved[week] = {}
		for userId = 1, 60 do
			store.saved[week][userId] = userId
		end
		local board = Tournament.board(store, function()
			return now
		end)
		local entries, reliable = board.top(week)
		expect.truthy(reliable)
		expect.equal(#entries, 50)
		expect.equal(entries[1].userId, 60)
		board.top(week)
		expect.equal(store.reads, 1)
		board.submit(week, 99, 1000) -- visible at once
		expect.equal((board.rank(week, 99)), 1)
		now = 60
		board.top(week)
		expect.equal(store.reads, 2)

		store.fail, now = true, 0
		local offline = Tournament.board(store, function()
			return now
		end)
		offline.submit(week, -1, 250)
		local rank, sure = offline.rank(week, -1)
		expect.equal(rank, 1)
		expect.falsy(sure)
	end)
end
