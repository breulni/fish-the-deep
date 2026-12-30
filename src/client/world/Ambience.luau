-- Keeps track of the zone this player is in and fades the light and water to its look, the time and the weather.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Look = require(script.Parent.Look)
local Store = require(script.Parent.Parent.Store)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local Ambience = {}

local TICK = 0.25
local SMOOTHING = 0.15 -- part of the remaining difference covered per tick, about 3 seconds to settle
local rgb = Color3.fromRGB

local FALLBACK = {
	ambient = rgb(120, 135, 160),
	outdoor = rgb(140, 160, 185),
	brightness = 2.4,
	fogColor = rgb(190, 225, 245),
	fogDensity = 0.25,
	haze = 1,
	waterColor = rgb(40, 180, 190),
	waterTransparency = 0.6,
	tint = rgb(255, 255, 255),
	saturation = 0.1,
	contrast = 0.05,
	bloom = 0.4,
	darkness = 0,
}

local looks = {} -- [zoneId] = module table, or false when there is none

local function lookFor(zoneId: string, deep: boolean): any
	if looks[zoneId] == nil then
		local folder = Shared.config:FindFirstChild("ambience")
		local module = folder and folder:FindFirstChild(zoneId)
		local ok, result = false, nil
		if module then
			ok, result = pcall(require, module)
		end
		looks[zoneId] = if ok and type(result) == "table" then result else false
	end
	local set = looks[zoneId]
	local look = set and ((deep and set.deep) or set.surface)
	if not look then
		return FALLBACK
	end
	local full = table.clone(FALLBACK)
	for key, value in look do
		full[key] = value
	end
	return full
end

local function mix(a: any, b: any, alpha: number): any
	if typeof(a) == "Color3" then
		return a:Lerp(b, alpha)
	end
	return a + (b - a) * alpha
end

local function blend(look, key: string, value: any, alpha: number)
	look[key] = mix(look[key], value, alpha)
end

-- Moonlight: blue and dim, but the ambient stays high enough to read the world on a phone.
local function atNight(look, strength: number, fullMoon: boolean)
	blend(look, "ambient", if fullMoon then rgb(115, 130, 175) else rgb(85, 100, 150), strength * 0.85)
	blend(look, "outdoor", if fullMoon then rgb(140, 160, 210) else rgb(95, 115, 170), strength * 0.85)
	blend(look, "brightness", math.min(look.brightness, if fullMoon then 1.8 else 1.2), strength)
	blend(look, "fogColor", if fullMoon then rgb(55, 75, 125) else rgb(28, 40, 82), strength * 0.85)
	blend(look, "waterColor", rgb(12, 34, 78), strength * 0.55)
	blend(look, "tint", rgb(205, 218, 255), strength * 0.6)
	blend(look, "bloom", look.bloom + 0.25, strength)
end

local function inRain(look, strength: number, night: boolean)
	blend(look, "fogColor", if night then rgb(50, 60, 80) else rgb(125, 137, 150), strength * 0.65)
	blend(look, "waterColor", rgb(55, 85, 100), strength * 0.4)
	blend(look, "tint", rgb(212, 222, 232), strength * 0.7)
	look.brightness *= 1 - 0.3 * strength
	look.saturation -= 0.2 * strength
	look.fogDensity = math.min(1, look.fogDensity + 0.08 * strength)
	look.haze = math.min(10, look.haze + 1.5 * strength)
end

local function targetLook(zone, state): (any, number?)
	local look = table.clone(lookFor(zone.id, zone.deep))
	if zone.deep then
		return look, 0
	end
	local sun = 1 - math.clamp(look.darkness, 0, 1)
	if state.night then
		atNight(look, sun, state.fullMoon)
	end
	if state.rain then
		inRain(look, sun, state.night)
	end
	-- A zone that ignores the sun completely also keeps its sky dark.
	return look, if look.darkness >= 0.9 then 0 else nil
end

local function position(): Vector3
	local character = Players.LocalPlayer.Character
	local root = character and character.PrimaryPart
	return if root then root.Position else workspace.CurrentCamera.CFrame.Position
end

local function trackZone()
	local zoneId, _, deep = Zones.at(position())
	local zone = Store.get("zone")
	-- Out of bounds keeps the last zone.
	if zoneId and (not zone or zone.id ~= zoneId or zone.deep ~= deep) then
		Store.set("zone", { id = zoneId, deep = deep == true })
	end
end

local function setClock(target: number, instant: boolean)
	local difference = (target - Lighting.ClockTime + 12) % 24 - 12
	if instant or math.abs(difference) > 1 then
		Lighting.ClockTime = target
	else
		Lighting.ClockTime = (Lighting.ClockTime + difference * 0.5) % 24
	end
end

local current -- the look on screen, smoothed towards the target

local function update()
	trackZone()
	local zone = Store.get("zone") or { id = Zones.ORDER[1], deep = false }
	local look, fixedClock = targetLook(zone, WorldState.read())
	local folder = WorldState.folder()
	local clock = fixedClock or (folder and folder:GetAttribute("ClockTime")) or 12
	setClock(clock, current == nil)

	if not current then
		current = look
		Look.apply(current)
		return
	end
	local changed = false
	for key, value in look do
		local old = current[key]
		if old ~= value then
			local new = mix(old, value, SMOOTHING)
			-- Snap once the step gets too small to see, so a settled look costs nothing.
			if type(value) == "number" and math.abs(new - value) < 0.005 then
				new = value
			elseif typeof(value) == "Color3" then
				local gap = math.abs(new.R - value.R) + math.abs(new.G - value.G) + math.abs(new.B - value.B)
				if gap < 0.01 then
					new = value
				end
			end
			current[key] = new
			changed = true
		end
	end
	if changed then
		local info = TweenInfo.new(TICK, Enum.EasingStyle.Linear)
		for _, target in Look.targets(current) do
			TweenService:Create(target[1], info, { [target[2]] = target[3] }):Play()
		end
	end
end

function Ambience.start()
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn("[Ambience]", err)
			end
			task.wait(TICK)
		end
	end)
end

return Ambience
