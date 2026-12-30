-- The daily gift and the daily quest.
return function(t)
	local shared = game:GetService("ReplicatedStorage").Shared
	local logic = game:GetService("ServerScriptService").Server.logic
	local Config = require(shared.config.Daily)
	local Daily = require(logic.Daily)
	local PlayerData = require(logic.PlayerData)
	local expect = t.expect

	local DAY = 86400
	local START = 20000 * DAY

	t.test("one gift per day, a clock going back never pays twice", function()
		local data = PlayerData.template()
		expect.truthy(Daily.claim(data, START + 10))
		expect.equal(data.coins, 200)
		expect.falsy(Daily.claim(data, START + 10))
		expect.falsy(Daily.claim(data, START + DAY - 1))
		expect.falsy(Daily.claim(data, START - 5 * DAY))
		expect.truthy(Daily.claim(data, START + DAY))
		expect.falsy(Daily.claim(data, START))
		expect.equal(data.daily.streak, 2)
	end)

	t.test("seven days, then it starts over; a missed day does not reset", function()
		local data = PlayerData.template()
		for step = 1, 7 do
			local ok, result = Daily.claim(data, START + step * 3 * DAY)
			expect.truthy(ok)
			expect.equal(result.day, step)
		end
		expect.equal(data.baits.Radiant, 3)
		local view = Daily.view(data, START + 21 * DAY)
		expect.equal(view.day, 7)
		expect.falsy(view.canClaim)
		view = Daily.view(data, START + 22 * DAY)
		expect.equal(view.day, 1)
		expect.truthy(view.canClaim)
		expect.equal(#view.rewards, 7)
	end)

	t.test("gift coins grow with the best zone and the config is never changed", function()
		local data = PlayerData.template()
		data.zones.CoralReef = true
		expect.equal(Daily.reward(data, 1).coins, Config.rewards[1].coins * 2)
		Daily.reward(data, 7).baits.Radiant = 99
		expect.equal(Config.rewards[7].baits.Radiant, 3)
	end)

	-- A day on which the quest is "catch 10".
	local day = 20000
	while day % #Config.quests ~= 0 do
		day += 1
	end
	local noon = day * DAY + DAY // 2
	local fish = { s = "PebbleMinnow", w = 0.3 }

	t.test("the quest is the same for everyone and changes every day", function()
		local a, b = PlayerData.template(), PlayerData.template()
		expect.equal(Daily.questView(a, noon).text, Daily.questView(b, noon).text)
		expect.truthy(Daily.questView(a, noon).text ~= Daily.questView(a, noon + DAY).text)
		expect.equal(Daily.questView(a, noon).endsAt, (day + 1) * DAY)
	end)

	t.test("finish and claim once", function()
		local data = PlayerData.template()
		expect.falsy(Daily.claimQuest(data, noon))
		for _ = 1, 30 do
			Daily.onCatch(data, fish, noon)
		end
		expect.equal(Daily.questView(data, noon).progress, 10)
		expect.truthy(Daily.claimQuest(data, noon))
		expect.falsy(Daily.claimQuest(data, noon))
		expect.truthy(Daily.questView(data, noon).claimed)
	end)

	t.test("midnight starts a new quest, also for a fish caught at that moment", function()
		local data = PlayerData.template()
		for _ = 1, 9 do
			Daily.onCatch(data, fish, noon)
		end
		local midnight = (day + 1) * DAY
		local view = Daily.questView(data, midnight)
		expect.equal(view.progress, 0)
		expect.falsy(view.claimed)
		Daily.onCatch(data, { s = "MintFin", w = 2 }, midnight)
		expect.equal(data.dailyQuest.day, day + 1)
		expect.equal(data.dailyQuest.progress, 1) -- tomorrow asks for uncommon or better
	end)

	t.test("a clock going back keeps the claimed state", function()
		local data = PlayerData.template()
		for _ = 1, 10 do
			Daily.onCatch(data, fish, noon)
		end
		Daily.claimQuest(data, noon)
		expect.falsy(Daily.claimQuest(data, noon - 3 * DAY))
		expect.truthy(Daily.questView(data, noon - 3 * DAY).claimed)
	end)

	t.test("sell quests count fish or coins", function()
		for offset, quest in Config.quests do
			local data = PlayerData.template()
			local now = (day + offset - 1) * DAY
			Daily.onSell(data, 3, 100, now)
			local expected = if quest.kind == "sell" then 3 elseif quest.kind == "earn" then 100 else 0
			expect.equal(data.dailyQuest.progress, expected)
		end
	end)

	t.test("a finished quest that was not collected before midnight still pays once", function()
		local data = PlayerData.template()
		for _ = 1, 10 do
			Daily.onCatch(data, fish, noon)
		end
		local coins, reward = data.coins, Daily.questReward(data)
		Daily.roll(data, (day + 1) * DAY)
		expect.equal(data.coins, coins + reward.coins)
		Daily.roll(data, (day + 1) * DAY)
		Daily.roll(data, (day + 2) * DAY)
		expect.equal(data.coins, coins + reward.coins)
	end)
end
