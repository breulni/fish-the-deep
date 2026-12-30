-- Weekly heaviest fish: keeps the ranking in one OrderedDataStore per week and hands out last week's prizes.
-- Without data store access (an unpublished place) the ranking holds the players of this server.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Bus = require(Server.Bus)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)
local Tournament = require(Server.logic.Tournament)

local TournamentService = {}

local CHECK_SECONDS = 10

local function orderedStore(week: number)
	return DataStoreService:GetOrderedDataStore("Tournament_v1_" .. week)
end

local board = Tournament.board({
	write = function(week: number, userId: number, score: number): boolean
		local ok, err = pcall(function()
			orderedStore(week):UpdateAsync(tostring(userId), function(old)
				return if old and old >= score then nil else score
			end)
		end)
		if not ok and not RunService:IsStudio() then
			warn("[Tournament] write failed:", err)
		end
		return ok
	end,
	top = function(week: number, count: number)
		local ok, list = pcall(function()
			local result = {}
			for _, row in orderedStore(week):GetSortedAsync(false, count):GetCurrentPage() do
				local userId = tonumber(row.key)
				if userId then
					table.insert(result, { userId = userId, score = row.value })
				end
			end
			return result
		end)
		return if ok then list else nil
	end,
}, os.clock)

local ranks = {} -- [player] = { week, rank } looked up for the prize
local busy = {} -- [player] = true while a claim or lookup waits for the store
local names = {} -- [userId] = name

-- The rank of last week, or false when the store cannot tell right now.
local function lastRank(userId: number, week: number): (boolean, number?)
	local rank, reliable = board.rank(week, userId)
	-- In Studio there may be no store at all; a live game waits instead of guessing a rank.
	if not reliable and not RunService:IsStudio() then
		return false, nil
	end
	return true, rank
end

local function refreshPrize(player: Player)
	local data = Profiles.get(player)
	local pending = data and Tournament.pending(data, os.time())
	if not pending or busy[player] or ranks[player] and ranks[player].week == pending.week then
		return
	end
	busy[player] = true
	local ok, rank = lastRank(player.UserId, pending.week)
	busy[player] = nil
	if ok and player.Parent == Players then
		ranks[player] = { week = pending.week, rank = rank }
		Profiles.changed(player)
	end
end

local function view(data, _, player: Player)
	local now = os.time()
	local week = Tournament.week(now)
	local current = data.tournament.week == week
	local pending, known = Tournament.pending(data, now), ranks[player]
	return {
		week = week,
		endsAt = Tournament.endsAt(week),
		best = if current then data.tournament.best else 0,
		species = if current then data.tournament.species else "",
		prize = if pending
				and known
				and known.week == pending.week
			then Tournament.prize(known.rank, pending.best)
			else nil,
	}
end

local function nameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.DisplayName
	elseif not names[userId] then
		names[userId] = "Angler" -- never wait inside a request; the next refresh has the real name
		task.spawn(function()
			local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
			names[userId] = if ok then name else nil
		end)
	end
	return names[userId] or "Angler"
end

-- For the screen: { label = "2-3", coins, baits }
local prizeList = {}
for _, tier in Tournament.PRIZES do
	local label = if tier[1] == tier[2] then "#" .. tier[1] else `#{tier[1]}-{tier[2]}`
	table.insert(prizeList, { label = label, coins = tier[3].coins, baits = tier[3].baits })
end

local function getTournament(player: Player): (boolean, any)
	local data = Profiles.get(player)
	if not data then
		return false, "Still loading, one moment."
	end
	local now = os.time()
	if Tournament.roll(data, now) then
		Profiles.changed(player)
	end
	local week = Tournament.week(now)
	local entries, you = {}, { rank = nil :: number?, weight = data.tournament.best }
	for rank, row in (board.top(week)) do
		local other = Players:GetPlayerByUserId(row.userId)
		local save = other and Profiles.get(other)
		-- The store only holds weights, so the species is known for players in this server.
		local species = if save
				and save.tournament.week == week
				and Tournament.score(save.tournament.best) == row.score
			then save.tournament.species
			else nil
		entries[rank] = {
			rank = rank,
			userId = row.userId,
			name = nameOf(row.userId),
			weight = row.score / 100,
			species = species,
		}
		if row.userId == player.UserId then
			you.rank = rank
		end
	end
	return true, { entries = entries, endsAt = Tournament.endsAt(week), you = you, prizes = prizeList }
end

local function claim(player: Player): (boolean, any)
	local data = Profiles.get(player)
	local pending = data and Tournament.pending(data, os.time())
	if not pending then
		return false, "There is no prize to collect."
	elseif busy[player] then
		return false, "One moment."
	end
	busy[player] = true
	local known, rank = lastRank(player.UserId, pending.week)
	busy[player] = nil
	if not known then
		return false, "The ranking is not available. Try again in a minute."
	end
	data = Profiles.get(player) -- the lookup yields
	if not data then
		return false, "There is no prize to collect."
	end
	local ok, result = Tournament.claim(data, pending.week, rank, os.time())
	if ok then
		Profiles.changed(player)
	end
	return ok, result
end

local function submit(player: Player, data)
	local saved = data.tournament
	if saved.best > 0 then
		task.spawn(board.submit, saved.week, player.UserId, Tournament.score(saved.best))
	end
end

function TournamentService.start()
	Profiles.addView("tournamentView", view)
	Router.on("getTournament", getTournament)
	Router.on("claimTournament", claim)
	Bus.on("loaded", function(player)
		local data = Profiles.get(player)
		if data then
			Tournament.roll(data, os.time())
			-- Sends the best again in case an earlier server could not write it.
			submit(player, data)
			local saved = data.tournament
			if
				saved.lastBest > 0
				and saved.lastWeek == Tournament.week(os.time()) - 1
				and saved.claimedWeek < saved.lastWeek
			then
				task.spawn(board.submit, saved.lastWeek, player.UserId, Tournament.score(saved.lastBest))
			end
			task.spawn(refreshPrize, player)
		end
	end)
	Bus.on("catch", function(player, info)
		local data = Profiles.get(player)
		if data and Tournament.record(data, info.fish, os.time()) then
			submit(player, data)
			Profiles.changed(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		ranks[player], busy[player] = nil, nil
		board.flush(player.UserId, true)
	end)
	game:BindToClose(function()
		board.tick(true)
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			board.tick()
			for _, player in Players:GetPlayers() do
				local data = Profiles.get(player)
				if data and Tournament.roll(data, os.time()) then
					Profiles.changed(player)
				end
				task.spawn(refreshPrize, player)
			end
		end
	end)
end

return TournamentService
