-- Limits how many sounds play at once, so a phone never has to mix more than it can. Knows only keys, priorities and
-- times; the client does the actual playing.
local VoicePool = {}

export type Pool = { max: number, voices: { [any]: { priority: number, since: number, ends: number } } }

function VoicePool.new(max: number): Pool
	return { max = max, voices = {} }
end

function VoicePool.release(pool: Pool, key: any)
	pool.voices[key] = nil
end

function VoicePool.count(pool: Pool, now: number): number
	local count = 0
	for key, voice in pool.voices do
		if voice.ends <= now then
			pool.voices[key] = nil
		else
			count += 1
		end
	end
	return count
end

-- Asks room for one sound of so many seconds (math.huge for a loop). Returns whether it may play and, when another
-- sound has to stop for it, the key of that one: the least important, and of those the oldest.
function VoicePool.ask(pool: Pool, key: any, priority: number, seconds: number, now: number): (boolean, any)
	local victim
	if not pool.voices[key] and VoicePool.count(pool, now) >= pool.max then
		local worst
		for other, voice in pool.voices do
			if
				not worst
				or voice.priority < worst.priority
				or (voice.priority == worst.priority and voice.since < worst.since)
			then
				victim, worst = other, voice
			end
		end
		if not worst or worst.priority > priority then
			return false, nil
		end
		pool.voices[victim] = nil
	end
	pool.voices[key] = { priority = priority, since = now, ends = now + seconds }
	return true, victim
end

return VoicePool
