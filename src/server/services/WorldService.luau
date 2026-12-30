-- Runs the sky: writes time, weather and event to ReplicatedStorage.WorldState and announces what begins.
-- Studio only: set ForceEvent (event id), ForceNight or ForceRain (boolean) on that folder to test.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Shared = ReplicatedStorage.Shared
local Events = require(Shared.config.Events)
local Net = require(Server.Net)
local Profiles = require(Server.Profiles)
local Sky = require(Server.logic.Sky)
local Zones = require(Shared.config.Zones)

local WorldService = {}

local COLORS = {
	event = Color3.fromRGB(72, 236, 228),
	fullMoon = Color3.fromRGB(255, 240, 180),
	rain = Color3.fromRGB(150, 195, 255),
}

-- Created on require, so it exists before any service reads it.
local folder = Instance.new("Folder")
folder.Name = "WorldState"
folder:SetAttribute("Night", false)
folder:SetAttribute("Rain", false)
folder:SetAttribute("FullMoon", false)
folder:SetAttribute("ClockTime", 8)
folder:SetAttribute("NextNightIn", 0)
folder:SetAttribute("EventEndsAt", 0)
folder.Parent = ReplicatedStorage

local random = Random.new()
local function roll(): number
	return random:NextNumber()
end

local sky = Sky.new(workspace:GetServerTimeNow(), random:NextInteger(0, Events.FULL_MOON_EVERY - 1))

-- Only players who may fish in their zone count, so an event never lands where nobody can use it.
local function zoneCounts(): { [string]: number }
	local counts = {}
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		local character = player.Character
		local root = character and character.PrimaryPart
		if data and root then
			local zoneId = Zones.at(root.Position)
			if zoneId and data.zones[zoneId] then
				counts[zoneId] = (counts[zoneId] or 0) + 1
			end
		end
	end
	return counts
end

local function overrides(): Sky.Overrides
	if not RunService:IsStudio() then
		return {}
	end
	local night, rain = folder:GetAttribute("ForceNight"), folder:GetAttribute("ForceRain")
	local event = folder:GetAttribute("ForceEvent")
	if event ~= nil then
		folder:SetAttribute("ForceEvent", nil)
	end
	return {
		night = if type(night) == "boolean" then night else nil,
		rain = if type(rain) == "boolean" then rain else nil,
		event = if type(event) == "string" then event else nil,
	}
end

local function announce(kind: string, view)
	local text
	if kind == "event" then
		text = string.format(Events.defs[view.eventId].text, Zones.defs[view.eventZone].name)
	elseif kind == "fullMoon" then
		text = "A full moon rises! Rare fish are easier to find."
	else
		text = "Rain brings Rain Ribbons to the surface!"
	end
	Net.broadcast("announce", { text = text, color = COLORS[kind] })
end

local function tick()
	local view = Sky.step(sky, workspace:GetServerTimeNow(), roll, zoneCounts(), overrides())
	folder:SetAttribute("ClockTime", view.clockTime)
	folder:SetAttribute("NextNightIn", view.nextNightIn)
	folder:SetAttribute("FullMoon", view.fullMoon)
	folder:SetAttribute("Night", view.night)
	folder:SetAttribute("Rain", view.rain)
	folder:SetAttribute("EventZone", view.eventZone)
	folder:SetAttribute("EventEndsAt", view.eventEndsAt)
	folder:SetAttribute("EventId", view.eventId)
	for _, kind in view.news do
		announce(kind, view)
	end
end

function WorldService.start()
	tick()
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(tick)
			if not ok then
				warn("[WorldService]", err)
			end
		end
	end)
end

return WorldService
