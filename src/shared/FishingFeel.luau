-- How the sounds of fishing follow what happens: distance of the throw, the reel, the pull on the line, the size of
-- the catch. Pure numbers in, volume and pitch out.
local FishingFeel = {}

local STRAIN_UP, STRAIN_DOWN = 1.1, 2.4 -- per second

-- A far throw lands softer and lower than one at your feet. far 0..1 also chooses between a light and a heavy plop.
function FishingFeel.plop(distance: number): (number, number, number)
	local far = math.clamp((distance - 12) / 50, 0, 1)
	return 1 - 0.35 * far, 1.12 - 0.27 * far, far
end

-- The reel turns while the player holds, faster as the fish comes in. Not holding is a slow, soft tick.
function FishingFeel.ratchet(holding: boolean, inside: boolean, meter: number): (number, number)
	local progress = math.clamp(meter, 0, 1)
	if holding then
		return if inside then 1 else 0.75, 0.95 + 0.5 * progress
	end
	return if inside then 0.45 else 0.2, 0.7 + 0.25 * progress
end

-- 0..1: builds up while the fish is outside the zone, drops quickly once it is back.
function FishingFeel.strain(old: number, inside: boolean, dt: number): number
	return math.clamp(old + (if inside then -STRAIN_DOWN else STRAIN_UP) * dt, 0, 1)
end

function FishingFeel.strainSound(strain: number): (number, number)
	return strain ^ 1.5, 0.85 + 0.45 * strain
end

-- Seconds between two ripples around the bobber: they come closer together the longer you wait. Only mood; the
-- client does not know when the bite comes.
function FishingFeel.ripple(waited: number, roll: number): (number, number)
	local tension = math.clamp(waited / 14, 0, 1)
	return (4.2 - 2.6 * tension) * (0.75 + 0.5 * roll), 0.5 + 0.5 * tension
end

-- size 0..1. Big fish sound heavier: louder and lower.
function FishingFeel.weight(size: number): (number, number)
	local heavy = math.clamp(size, 0, 1)
	return 0.55 + 0.45 * heavy, 1.2 - 0.42 * heavy
end

-- Water along the hull: silent when lying still, at top speed full and higher.
function FishingFeel.wash(speed: number, top: number): (number, number)
	local part = math.clamp(speed / math.max(top, 1), 0, 1.1)
	return if speed < 1.5 then 0 else math.min(part ^ 0.8, 1), 0.8 + 0.35 * part
end

-- An engine idles while somebody is at the wheel and climbs with the speed.
function FishingFeel.engine(speed: number, top: number, manned: boolean): (number, number)
	local part = math.clamp(speed / math.max(top, 1), 0, 1.1)
	if not manned and speed < 1.5 then
		return 0, 0.7
	end
	return 0.35 + 0.65 * math.min(part, 1), 0.7 + 0.6 * part
end

return FishingFeel
