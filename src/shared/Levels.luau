-- Fisher level. data.xp is experience inside the current level.
local Levels = {}

Levels.MAX = 60

function Levels.need(level: number): number
	return math.floor(20 * level ^ 1.55 / 5 + 0.5) * 5
end

-- Returns the new level and xp after a gain.
function Levels.add(level: number, xp: number, gain: number): (number, number)
	xp += gain
	while level < Levels.MAX and xp >= Levels.need(level) do
		xp -= Levels.need(level)
		level += 1
	end
	if level >= Levels.MAX then
		xp = 0
	end
	return level, xp
end

return Levels
