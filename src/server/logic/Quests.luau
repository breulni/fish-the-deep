-- Story quests and the three repeatable hunts. Pure: progress comes in through onCatch and onSell, chance as a
-- function returning 0..1.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.config.Quests)
local Format = require(Shared.Format)
local FishMath = require(Shared.FishMath)
local Gear = require(Shared.config.Gear)
local PlayerData = require(script.Parent.PlayerData)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)

local Quests = {}

type Random = () -> number

local KINDS = { "rarity", "species", "mutation", "sell", "heavy" }

local function rank(rarityId: string): number
	return Rarity.defs[rarityId].rank
end

function Quests.unlockedZones(data): { string }
	local list = {}
	for _, zoneId in Zones.ORDER do
		if data.zones[zoneId] then
			table.insert(list, zoneId)
		end
	end
	return list
end

function Quests.bestZone(data): string
	local list = Quests.unlockedZones(data)
	return list[#list] or Zones.ORDER[1]
end

-- Pays a reward { coins, xp?, baits? }. Returns the new level after a level up.
function Quests.grant(data, reward): number?
	PlayerData.addCoins(data, reward.coins or 0)
	for baitId, amount in reward.baits or {} do
		PlayerData.addBait(data, baitId, amount)
	end
	return if reward.xp then PlayerData.addXp(data, reward.xp) else nil
end

local function copyReward(reward)
	return {
		coins = reward.coins,
		xp = reward.xp,
		baits = if reward.baits then table.clone(reward.baits) else nil,
	}
end

-- Story --------------------------------------------------------------------

local function foundSpecies(data): number
	local count = 0
	for speciesId in data.index do
		if Species.defs[speciesId] then
			count += 1
		end
	end
	return count
end

local function fullPage(data): boolean
	for _, zoneId in Zones.ORDER do
		if data.pages[zoneId] then
			return true
		end
		local complete = true
		for _, speciesId in Species.byZone[zoneId] do
			if not data.index[speciesId] then
				complete = false
				break
			end
		end
		if complete then
			return true
		end
	end
	return false
end

local state: { [string]: (any, any) -> number } = {
	rod = function(data, def)
		return if data.rods[def.rod] then 1 else 0
	end,
	bag = function(data)
		return data.bag
	end,
	boat = function(data)
		return if next(data.boats) then 1 else 0
	end,
	zone = function(data, def)
		return if data.zones[def.zone] then 1 else 0
	end,
	level = function(data)
		return data.level
	end,
	species = foundSpecies,
	page = function(data)
		return if fullPage(data) then 1 else 0
	end,
}

local function storyQuest(data): any
	return Config.story[data.quests.story]
end

local function storyProgress(data, def): number
	local value = if state[def.kind] then state[def.kind](data, def) else data.quests.progress
	return math.clamp(value, 0, def.goal)
end

-- Hunts ----------------------------------------------------------------------

local function pickOne(list, random: Random)
	return list[math.min(#list, 1 + math.floor(random() * #list))]
end

local function nice(value: number): number
	local step = math.max(5, 10 ^ (math.floor(math.log10(math.max(value, 1))) - 1))
	return math.max(5, math.floor(value / step + 0.5) * step)
end

-- Average coins of one catch in a zone up to a rarity. Secrets never count: they would inflate every reward.
local function catchValue(zoneId: string, top: string?): number
	local sum = 0
	local odds = FishMath.odds(zoneId)
	for _, id in Rarity.ORDER do
		if rank(id) <= rank(top or "legendary") then
			local def = Rarity.defs[id]
			sum += odds[id] / 100 * (def.valueMin + def.valueMax) / 2
		end
	end
	return sum * Zones.defs[zoneId].value
end

local function heaviestRod(data): number
	local best = Gear.rods.Wooden.maxWeight
	for rodId in data.rods do
		if Gear.rods[rodId] then
			best = math.max(best, Gear.rods[rodId].maxWeight)
		end
	end
	return best
end

-- Chance that one catch in this zone weighs more than kg, without luck or special conditions.
function Quests.heavyChance(zoneId: string, rodMax: number, kg: number): number
	local odds, total = FishMath.odds(zoneId), 0
	for _, rarityId in Rarity.ORDER do
		local sum, count = 0, 0
		for _, speciesId in Species.byZone[zoneId] do
			local def = Species.defs[speciesId]
			if def.rarity == rarityId and not def.when then
				local top = math.clamp(rodMax, def.min + (def.max - def.min) * 0.15, def.max)
				local ratio = math.clamp((kg - def.min) / (top - def.min), 0, 1)
				sum += 1 - ratio ^ (1 / 1.8)
				count += 1
			end
		end
		if count > 0 then
			total += odds[rarityId] / 100 * sum / count
		end
	end
	return total
end

local function chanceAtLeast(zoneId: string, rarityId: string): number
	local odds, total = FishMath.odds(zoneId), 0
	for _, id in Rarity.ORDER do
		if rank(id) >= rank(rarityId) then
			total += odds[id] / 100
		end
	end
	return total
end

-- Species up to epic that are not in the book yet, the easier ones first.
local function missingSpecies(data): { string }
	local easy, epic = {}, {}
	for _, zoneId in Quests.unlockedZones(data) do
		for _, speciesId in Species.byZone[zoneId] do
			local level = rank(Species.defs[speciesId].rarity)
			if not data.index[speciesId] and level <= rank("epic") then
				table.insert(if level < rank("epic") then easy else epic, speciesId)
			end
		end
	end
	return if #easy > 0 then easy else epic
end

local function huntZone(data, random: Random): string
	local list = Quests.unlockedZones(data)
	-- Half of the hunts send the player to the newest water.
	return if random() < 0.5 then list[#list] else pickOne(list, random)
end

local build: { [string]: (any, Random) -> (any?, number?) } = {
	rarity = function(data, random)
		local choices = { "common", "uncommon", "rare" }
		if data.stats.catches >= Config.EPIC_AFTER then
			table.insert(choices, "epic")
		end
		local zoneId, rarityId = huntZone(data, random), pickOne(choices, random)
		local goal = Config.RARITY_GOALS[rarityId]
		return { zone = zoneId, rarity = rarityId, goal = goal }, goal / chanceAtLeast(zoneId, rarityId)
	end,
	species = function(data, random)
		local missing = missingSpecies(data)
		if #missing == 0 then
			return nil
		end
		local speciesId = pickOne(missing, random)
		local def, same = Species.defs[speciesId], 0
		for _, id in Species.byZone[def.zone] do
			if Species.defs[id].rarity == def.rarity then
				same += 1
			end
		end
		return { zone = def.zone, species = speciesId, goal = 1 },
			same / (FishMath.odds(def.zone)[def.rarity] / 100)
	end,
	mutation = function(data)
		if data.stats.catches < Config.MUTATION_AFTER then
			return nil
		end
		return { goal = 1 }, Config.HUNT_MAX_EFFORT
	end,
	sell = function(data, random)
		local casts = 8 + math.floor(random() * 9)
		-- Epic and better are kept by default, so the goal only counts on what "sell all" sells.
		return { goal = nice(catchValue(Quests.bestZone(data), "rare") * casts) }, casts
	end,
	heavy = function(data, random)
		local zoneId, rodMax = Quests.bestZone(data), heaviestRod(data)
		local target = 0.18 + 0.17 * random()
		-- The biggest weight that still passes often enough.
		local low, high = 0, rodMax
		for _ = 1, 30 do
			local middle = (low + high) / 2
			if Quests.heavyChance(zoneId, rodMax, middle) >= target then
				low = middle
			else
				high = middle
			end
		end
		local kg = if low >= 10 then math.floor(low) else math.floor(low * 10) / 10
		-- Counts in any water; "near" only tells the player where it works well.
		return { near = zoneId, weight = kg, goal = 3 }, 3 / target
	end,
}

local function huntText(hunt): (string, string?)
	local zone = hunt.zone and Zones.defs[hunt.zone]
	if hunt.kind == "rarity" then
		if hunt.rarity == "common" then
			return `Catch {hunt.goal} fish in {zone.name}`
		end
		local name = string.lower(Rarity.defs[hunt.rarity].name)
		return `Catch {hunt.goal} {name} or better fish in {zone.name}`
	elseif hunt.kind == "species" then
		local def = Species.defs[hunt.species]
		local when = if def.when == "night"
			then ", only at night"
			elseif def.when == "rain" then ", only in the rain"
			elseif def.when == "fullMoon" then ", only at full moon"
			else ""
		return `Catch {Format.article(def.name)}`, `{zone.name}{when}`
	elseif hunt.kind == "mutation" then
		return "Catch a mutated fish", "Lucky Bait doubles the chance."
	elseif hunt.kind == "sell" then
		return `Sell fish for {Format.commas(hunt.goal)} coins`
	end
	return `Catch {hunt.goal} fish heavier than {hunt.weight} kg`,
		`Try {Zones.defs[hunt.near or Zones.ORDER[1]].name}.`
end

local function validHunt(data, hunt): boolean
	return type(hunt) == "table"
		and build[hunt.kind] ~= nil
		and type(hunt.goal) == "number"
		and type(hunt.progress) == "number"
		and type(hunt.coins) == "number"
		and (hunt.zone == nil or data.zones[hunt.zone] == true and Zones.defs[hunt.zone] ~= nil)
		and (hunt.species == nil or Species.defs[hunt.species] ~= nil)
		and (hunt.rarity == nil or Rarity.defs[hunt.rarity] ~= nil)
end

local function makeHunt(data, kind: string, random: Random): any
	local hunt, effort = build[kind](data, random)
	if not hunt then
		return nil
	end
	effort = math.min(effort :: number, Config.HUNT_MAX_EFFORT)
	local zoneId = hunt.zone or Quests.bestZone(data)
	hunt.kind = kind
	hunt.progress = 0
	hunt.coins = nice(catchValue(zoneId) * effort * Config.HUNT_SHARE)
	hunt.xp = nice(effort * 3 * Zones.defs[zoneId].xp)
	if kind == "mutation" then
		hunt.baits = { Radiant = 2 }
	elseif kind == "species" then
		hunt.baits = { Lucky = 2 }
	elseif hunt.rarity == "epic" then
		hunt.baits = { Radiant = 1 }
	elseif random() < 0.35 then
		hunt.baits = { Lucky = 1 }
	end
	return hunt
end

-- A new hunt for one slot, of another kind than the other slots and, when possible, than the one it replaces.
local function newHunt(data, slot: number, previous: any, random: Random): any
	local taken = {}
	for index, hunt in data.quests.hunts do
		if index ~= slot then
			taken[hunt.kind] = true
		end
	end
	local open = {}
	for _, kind in KINDS do
		if not taken[kind] then
			table.insert(open, kind)
		end
	end
	local order = table.clone(open)
	local previousKind = previous and previous.kind
	local at = table.find(order, previousKind)
	if at then
		table.remove(order, at)
	end
	local hunt
	while not hunt and #order > 0 do
		local kind = pickOne(order, random)
		hunt = makeHunt(data, kind, random)
		table.remove(order, table.find(order, kind) :: number)
	end
	if not hunt then
		-- Only the old kind is left: ask for something else of that kind.
		for _ = 1, 8 do
			hunt = makeHunt(data, previousKind, random)
			if hunt and huntText(hunt) ~= huntText(previous) then
				break
			end
		end
	end
	data.quests.huntCount += 1
	hunt.id = data.quests.huntCount
	return hunt
end

-- Fills empty or broken hunt slots. Returns true when something changed.
function Quests.ensure(data, random: Random): boolean
	local hunts, changed = data.quests.hunts, false
	for slot = 1, Config.HUNT_SLOTS do
		if hunts[slot] ~= nil and not validHunt(data, hunts[slot]) then
			hunts[slot] = nil
		end
	end
	for slot = 1, Config.HUNT_SLOTS do
		if not hunts[slot] then
			hunts[slot] = newHunt(data, slot, nil, random)
			changed = true
		end
	end
	return changed
end

-- Progress -------------------------------------------------------------------

local function catchMatches(want, fish, zoneId: string): boolean
	local def = Species.defs[fish.s]
	return (want.zone == nil or want.zone == zoneId)
		and (want.species == nil or want.species == fish.s)
		and (want.rarity == nil or rank(def.rarity) >= rank(want.rarity))
		and (want.weight == nil or fish.w > want.weight)
end

local function advance(data, amounts: (any) -> number): boolean
	local changed = false
	local def = storyQuest(data)
	if def and not state[def.kind] then
		local amount = amounts(def)
		if amount > 0 and data.quests.progress < def.goal then
			data.quests.progress = math.min(def.goal, data.quests.progress + amount)
			changed = true
		end
	end
	for _, hunt in data.quests.hunts do
		local amount = if hunt then amounts(hunt) else 0
		if amount > 0 and hunt.progress < hunt.goal then
			hunt.progress = math.min(hunt.goal, hunt.progress + amount)
			changed = true
		end
	end
	return changed
end

function Quests.onCatch(data, fish, zoneId: string): boolean
	return advance(data, function(want)
		if want.kind == "mutation" then
			return if fish.m then 1 else 0
		end
		if
			want.kind == "catch"
			or want.kind == "rarity"
			or want.kind == "species"
			or want.kind == "heavy"
		then
			return if catchMatches(want, fish, zoneId) then 1 else 0
		end
		return 0
	end)
end

function Quests.onSell(data, count: number, coins: number): boolean
	return advance(data, function(want)
		if want.kind == "earn" then
			return coins
		elseif want.kind == "sell" then
			-- A story "sell" counts fish, a hunt "sell" counts coins.
			return if want.id then coins else count
		end
		return 0
	end)
end

-- View and claim -------------------------------------------------------------

local function storyView(data): any
	local def = storyQuest(data)
	if not def then
		return nil
	end
	local progress = storyProgress(data, def)
	return {
		id = "story" .. data.quests.story,
		text = def.text,
		hint = def.hint,
		progress = progress,
		goal = def.goal,
		reward = copyReward(def.reward),
		done = progress >= def.goal,
	}
end

local function huntView(hunt): any
	local text, hint = huntText(hunt)
	return {
		id = "hunt" .. hunt.id,
		text = text,
		hint = hint,
		progress = hunt.progress,
		goal = hunt.goal,
		reward = copyReward(hunt),
		done = hunt.progress >= hunt.goal,
	}
end

function Quests.view(data): any
	local hunts = {}
	for slot, hunt in data.quests.hunts do
		if validHunt(data, hunt) then
			hunts[slot] = huntView(hunt)
		end
	end
	return { story = storyView(data), hunts = hunts }
end

-- slot is "story" or 1, 2, 3 and comes straight from the client. Returns { reward, level? }.
function Quests.claim(data, slot: any, random: Random): (boolean, any)
	if slot == "story" then
		local quest = storyView(data)
		if not quest then
			return false, "You finished every story quest."
		elseif not quest.done then
			return false, "This quest is not done yet."
		end
		data.quests.story += 1
		data.quests.progress = 0
		return true, { reward = quest.reward, level = Quests.grant(data, quest.reward) }
	end
	if slot ~= 1 and slot ~= 2 and slot ~= 3 then
		return false, "Unknown quest."
	end
	local hunt = data.quests.hunts[slot]
	if not hunt or not validHunt(data, hunt) then
		return false, "Unknown quest."
	elseif hunt.progress < hunt.goal then
		return false, "This quest is not done yet."
	end
	local reward = copyReward(hunt)
	local level = Quests.grant(data, reward)
	data.quests.hunts[slot] = newHunt(data, slot, hunt, random)
	return true, { reward = reward, level = level }
end

-- Replaces a hunt the player does not like, so a rare species or full moon can never block a slot for days.
function Quests.swap(data, slot: any, now: number, random: Random): (boolean, any)
	if slot ~= 1 and slot ~= 2 and slot ~= 3 then
		return false, "Unknown quest."
	end
	local hunt = data.quests.hunts[slot]
	if not hunt or not validHunt(data, hunt) then
		return false, "Unknown quest."
	elseif hunt.progress >= hunt.goal then
		return false, "This quest is done. Claim it!"
	end
	local wait = data.quests.swapAt + Config.SWAP_SECONDS - now
	if wait > 0 then
		return false, `You can swap again in {Format.time(math.min(wait, Config.SWAP_SECONDS))}.`
	end
	data.quests.swapAt = now
	data.quests.hunts[slot] = newHunt(data, slot, hunt, random)
	return true
end

return Quests
