-- Schedule of day and night, rain and server events. Pure: time and random numbers come in as arguments.
local Shared = game:GetService("ReplicatedStorage").Shared
local Events = require(Shared.config.Events)
local Zones = require(Shared.config.Zones)

local Sky = {}

local DAY_PART = Events.DAY_SECONDS - Events.NIGHT_SECONDS -- daylight, 6:00 to 18:00
local START_PHASE = 45 -- a new server starts after sunrise, not in the orange dawn
local HOME_ZONE = "SunnyShallows"

-- A new server stays dry this long: the first minutes should show the sea in the sun.
local DRY_START = 300

export type Overrides = { night: boolean?, rain: boolean?, event: string? }

-- firstCycle: which night of the full moon cycle a server starts on, so short sessions also see one.
function Sky.new(now: number, firstCycle: number?)
	local past = START_PHASE + (firstCycle or 0) * Events.DAY_SECONDS
	return {
		origin = now - past,
		rainBlock = math.ceil((past + DRY_START) / Events.RAIN_BLOCK_SECONDS) - 1,
		raining = false,
		event = nil :: { id: string, zone: string, endsAt: number }?,
		lastEvent = nil :: string?,
		nextEventAt = now + Events.FIRST_EVENT_SECONDS,
		-- What the previous step reported, to notice what is new.
		was = { rain = false, fullMoon = false, endsAt = 0 },
	}
end

local function dayTime(sky, now: number, forced: boolean?)
	local elapsed = math.max(0, now - sky.origin)
	local cycle = math.floor(elapsed / Events.DAY_SECONDS)
	local phase = elapsed % Events.DAY_SECONDS
	local night = phase >= DAY_PART
	local clock
	if night then
		clock = (18 + (phase - DAY_PART) / Events.NIGHT_SECONDS * 12) % 24
	else
		clock = 6 + phase / DAY_PART * 12
	end
	local nextNightIn = if night then Events.DAY_SECONDS - phase + DAY_PART else DAY_PART - phase
	if forced ~= nil and forced ~= night then
		night = forced
		clock = if forced then 0 else 12
	end
	local fullMoon = night and cycle % Events.FULL_MOON_EVERY == Events.FULL_MOON_EVERY - 1
	return night, fullMoon, clock, nextNightIn
end

local function stepRain(sky, now: number, random: () -> number)
	local block = math.floor(math.max(0, now - sky.origin) / Events.RAIN_BLOCK_SECONDS)
	-- After a long stall there is no point in replaying every block.
	sky.rainBlock = math.max(sky.rainBlock, block - 4)
	while sky.rainBlock < block do
		sky.rainBlock += 1
		sky.raining = not sky.raining and random() < Events.RAIN_CHANCE
	end
end

-- Weighted by how many players are in each zone; an empty server gets the starting zone.
function Sky.pickZone(counts: { [string]: number }, random: () -> number): string
	local total = 0
	for _, zoneId in Zones.ORDER do
		total += math.max(0, counts[zoneId] or 0)
	end
	local roll = random() * total
	for _, zoneId in Zones.ORDER do
		roll -= math.max(0, counts[zoneId] or 0)
		if roll < 0 then
			return zoneId
		end
	end
	return HOME_ZONE
end

local function pickEvent(last: string?, random: () -> number): string
	local choices = {}
	for _, id in Events.ORDER do
		if id ~= last then
			table.insert(choices, id)
		end
	end
	return choices[math.clamp(math.floor(random() * #choices) + 1, 1, #choices)]
end

local function startEvent(sky, id: string, now: number, random: () -> number, counts)
	sky.event = { id = id, zone = Sky.pickZone(counts, random), endsAt = now + Events.defs[id].seconds }
	sky.lastEvent = id
end

local function stepEvent(sky, now: number, random: () -> number, counts, forced: string?)
	if sky.event and now >= sky.event.endsAt then
		sky.nextEventAt = sky.event.endsAt + Events.GAP_SECONDS
		sky.event = nil
	end
	if forced and Events.defs[forced] then
		startEvent(sky, forced, now, random, counts)
	elseif not sky.event and now >= sky.nextEventAt then
		startEvent(sky, pickEvent(sky.lastEvent, random), now, random, counts)
	end
end

-- Advances the schedule and returns what is true now. counts = { [zoneId] = players there }.
-- news lists what began since the previous step: "event", "fullMoon", "rain".
function Sky.step(sky, now: number, random: () -> number, counts: { [string]: number }, overrides: Overrides?)
	local forced: Overrides = overrides or {}
	stepRain(sky, now, random)
	stepEvent(sky, now, random, counts, forced.event)

	local night, fullMoon, clockTime, nextNightIn = dayTime(sky, now, forced.night)
	local rain = sky.raining
	if forced.rain ~= nil then
		rain = forced.rain
	end
	local event = sky.event
	local endsAt = if event then event.endsAt else 0

	local news = {}
	if event and endsAt ~= sky.was.endsAt then
		table.insert(news, "event")
	end
	if fullMoon and not sky.was.fullMoon then
		table.insert(news, "fullMoon")
	end
	if rain and not sky.was.rain then
		table.insert(news, "rain")
	end
	sky.was = { rain = rain, fullMoon = fullMoon, endsAt = endsAt }

	return {
		night = night,
		rain = rain,
		fullMoon = fullMoon,
		clockTime = clockTime,
		nextNightIn = math.ceil(nextNightIn),
		eventId = if event then event.id else nil,
		eventZone = if event then event.zone else nil,
		eventEndsAt = endsAt,
		news = news,
	}
end

return Sky
