-- Decides what a place should sound like: which layers, which music, which room. Pure, so tests can check every
-- combination of zone, time and weather. Time and chance come in as arguments.
local Sounds = require(script.Parent.config.Sounds)

local SoundScape = {}

SoundScape.MAX_LAYERS = 6
SoundScape.MUSIC_FADE = 5
local FIRST_MUSIC, MUSIC_AFTER_MOVE = 6, 9
local SILENCE = { 50, 120 } -- seconds of only ambience between two pieces

export type Place = {
	zoneId: string?,
	deep: boolean?,
	hall: boolean?,
	night: boolean?,
	rain: boolean?,
	event: string?,
	underwater: boolean?,
}

function SoundScape.placeId(where: Place): string
	if where.hall then
		return "Hall"
	end
	local id = where.zoneId or "SunnyShallows"
	if where.deep and Sounds.places[id .. "Deep"] then
		return id .. "Deep"
	end
	return if Sounds.places[id] then id else "SunnyShallows"
end

-- The game has rain but no storm of its own: rain at night, or out on the trench, sounds like one.
function SoundScape.weather(where: Place): string
	if not where.rain or where.deep then
		return "clear"
	elseif where.hall then
		return "indoors"
	end
	return if where.night or where.zoneId == "MidnightTrench" then "storm" else "rain"
end

local function scene(where: Place): any
	local place = Sounds.places[SoundScape.placeId(where)]
	return if where.night and place.night then place.night else place.day
end

local function atLeast(layers: { [string]: number }, name: string, strength: number)
	layers[name] = math.max(layers[name] or 0, strength)
end

-- Layer name -> strength 0..1, never more than MAX_LAYERS.
function SoundScape.layers(where: Place): { [string]: number }
	local layers = {}
	local weather = SoundScape.weather(where)
	local wet = weather == "rain" or weather == "storm"
	for name, strength in scene(where).layers do
		if not (wet and Sounds.layers[name].fair) then
			layers[name] = strength
		end
	end
	if weather == "indoors" then
		layers.rainWindow = 1
	elseif weather == "rain" then
		layers.rain = 1
		atLeast(layers, "wind", 0.5)
	elseif weather == "storm" then
		layers.storm = 1
		if not layers.howl then
			atLeast(layers, "wind", 1)
		end
		atLeast(layers, "openSea", 0.8)
		layers.marina = nil
	end
	if where.underwater then
		layers.underwater = 1
	end

	local order = {}
	for name in layers do
		table.insert(order, name)
	end
	table.sort(order, function(a, b)
		if layers[a] ~= layers[b] then
			return layers[a] > layers[b]
		end
		return a < b
	end)
	for index = SoundScape.MAX_LAYERS + 1, #order do
		layers[order[index]] = nil
	end
	return layers
end

-- Names out of Sounds.details that may sound here.
function SoundScape.details(where: Place): { string }
	local result = {}
	local weather = SoundScape.weather(where)
	if where.underwater then
		return { "whaleFar" }
	end
	for _, name in scene(where).details do
		if weather == "clear" or weather == "indoors" or not Sounds.details[name].fair then
			table.insert(result, name)
		end
	end
	if where.event == "GiantShadow" and not where.hall and not table.find(result, "whale") then
		table.insert(result, "whale")
	end
	return result
end

function SoundScape.music(where: Place): string
	return scene(where).music
end

function SoundScape.space(where: Place): string
	return if where.underwater then "underwater" else Sounds.places[SoundScape.placeId(where)].space
end

function SoundScape.between(range: { number }, roll: number): number
	return range[1] + (range[2] - range[1]) * math.clamp(roll, 0, 1)
end

-- Offset from the player (flat) with the height above the water in Y.
function SoundScape.spot(detail: any, turn: number, far: number, high: number): Vector3
	local angle, distance = turn * math.pi * 2, SoundScape.between(detail.away, far)
	return Vector3.new(
		math.cos(angle) * distance,
		SoundScape.between(detail.up, high),
		math.sin(angle) * distance
	)
end

-- Music comes and goes: one piece, then a long stretch of only the sea. Moving to another place ends the piece;
-- nightfall does not, the night piece follows by itself.
function SoundScape.newMusic(now: number): any
	return { place = nil, track = nil, ends = 0, next = now + FIRST_MUSIC }
end

-- Returns "play" with the track, "stop", or nil when nothing changes.
function SoundScape.stepMusic(state: any, where: Place, now: number, roll: number): (string?, string?)
	local place = SoundScape.placeId(where)
	if state.track then
		if state.place ~= place then
			state.track, state.next = nil, now + MUSIC_AFTER_MOVE
			return "stop", nil
		elseif now >= state.ends then
			state.track, state.next = nil, now + SoundScape.between(SILENCE, roll)
			return "stop", nil
		end
	elseif now >= state.next then
		local track = SoundScape.music(where)
		state.track, state.place, state.ends = track, place, now + Sounds.files[track].seconds
		return "play", track
	end
	return nil, nil
end

-- The n nearest of { distance, range, ... } that can be heard at all.
function SoundScape.nearest(candidates: { any }, n: number): { any }
	local heard = {}
	for _, item in candidates do
		if item.distance < item.range then
			table.insert(heard, item)
		end
	end
	table.sort(heard, function(a, b)
		return a.distance < b.distance
	end)
	for index = #heard, n + 1, -1 do
		heard[index] = nil
	end
	return heard
end

return SoundScape
