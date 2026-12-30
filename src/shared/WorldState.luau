-- Time, weather and event of this server, replicated as attributes on ReplicatedStorage.WorldState.
-- WorldService writes them; everyone else only reads. Late joiners get them for free.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldState = {}

export type State = {
	night: boolean,
	rain: boolean,
	fullMoon: boolean,
	eventId: string?,
	eventZone: string?,
	eventEndsAt: number, -- workspace:GetServerTimeNow()
}

function WorldState.folder(): Instance?
	return ReplicatedStorage:FindFirstChild("WorldState")
end

function WorldState.read(): State
	local folder = WorldState.folder()
	local function get(name)
		return if folder then folder:GetAttribute(name) else nil
	end
	return {
		night = get("Night") == true,
		rain = get("Rain") == true,
		fullMoon = get("Night") == true and get("FullMoon") == true,
		eventId = get("EventId"),
		eventZone = get("EventZone"),
		eventEndsAt = get("EventEndsAt") or 0,
	}
end

return WorldState
