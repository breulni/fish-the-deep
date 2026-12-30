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
	return Look.complete(look or {})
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

-- How far the sun is into its golden hour, and how far night has fallen, both 0 to 1.
local function golden(clock: number): number
	return math.max(1 - math.abs(clock - 17.5) / 1.8, 1 - math.abs(clock - 6.3) / 1.6, 0)
end

local function nightfall(clock: number): number
	return math.clamp(if clock > 12 then (clock - 17.9) / 0.8 else (6.2 - clock) / 0.8, 0, 1)
end

-- Low sun: copper haze, long glitter on the water and lit clouds.
local function atGoldenHour(look, strength: number)
	blend(look, "ambient", rgb(66, 56, 66), strength * 0.8)
	blend(look, "outdoor", rgb(116, 92, 94), strength * 0.8)
	blend(look, "brightness", math.min(look.brightness, 2.7), strength)
	blend(look, "fogColor", rgb(238, 182, 134), strength * 0.85)
	blend(look, "fogDecay", rgb(124, 80, 88), strength * 0.85)
	blend(look, "glare", 0.9, strength)
	blend(look, "cloudColor", rgb(255, 208, 178), strength)
	blend(look, "tint", rgb(255, 238, 218), strength * 0.8)
	blend(look, "rays", 0.14, strength)
end

-- Moonlight: blue and dim, but the ambient stays high enough to read the world on a phone.
local function atNight(look, strength: number, fullMoon: boolean)
	blend(look, "ambient", if fullMoon then rgb(66, 78, 112) else rgb(46, 56, 86), strength * 0.9)
	blend(look, "outdoor", if fullMoon then rgb(92, 110, 158) else rgb(64, 80, 122), strength * 0.9)
	blend(look, "brightness", math.min(look.brightness, if fullMoon then 2.6 else 1.9), strength)
	blend(look, "fogColor", if fullMoon then rgb(70, 92, 138) else rgb(46, 64, 102), strength * 0.9)
	blend(look, "fogDecay", rgb(20, 28, 54), strength * 0.9)
	blend(look, "glare", 0, strength)
	blend(look, "cloudColor", if fullMoon then rgb(128, 144, 184) else rgb(84, 98, 134), strength)
	blend(look, "clouds", math.min(look.clouds, 0.5), strength)
	blend(look, "waterColor", rgb(8, 26, 48), strength * 0.6)
	blend(look, "tint", rgb(216, 227, 255), strength * 0.7)
	blend(look, "bloom", look.bloom + 0.2, strength)
	blend(look, "rays", 0.02, strength)
end

local function inRain(look, strength: number, night: number)
	blend(look, "ambient", rgb(82, 86, 92):Lerp(rgb(40, 46, 62), night), strength * 0.9)
	blend(look, "outdoor", rgb(126, 131, 138):Lerp(rgb(56, 66, 90), night), strength * 0.9)
	blend(look, "fogColor", rgb(128, 138, 148):Lerp(rgb(44, 54, 74), night), strength * 0.8)
	blend(look, "fogDecay", rgb(74, 84, 98):Lerp(rgb(20, 26, 42), night), strength * 0.8)
	blend(look, "waterColor", rgb(40, 58, 60), strength * 0.6)
	blend(look, "tint", rgb(238, 242, 244), strength * 0.7)
	blend(look, "clouds", 0.92, strength)
	blend(look, "cloudDensity", 0.95, strength)
	blend(look, "cloudColor", rgb(120, 128, 140):Lerp(rgb(48, 56, 74), night), strength)
	look.brightness *= 1 - 0.5 * strength
	look.saturation -= 0.12 * strength
	look.fogDensity = math.min(1, look.fogDensity + 0.1 * strength)
	look.haze = math.min(10, look.haze + 1.5 * strength)
	look.glare *= 1 - strength
	look.rays *= 1 - strength
end

local function targetLook(zone, state, clock: number): (any, number?)
	local look = table.clone(lookFor(zone.id, zone.deep))
	if zone.deep then
		look.clouds, look.rays, look.glare = 0, 0, 0
		return look, 0
	end
	local sun = 1 - math.clamp(look.darkness, 0, 1)
	local night = nightfall(clock)
	atGoldenHour(look, sun * golden(clock) * (1 - night))
	atNight(look, sun * night, state.fullMoon)
	if state.rain then
		inRain(look, sun, night)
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
	local folder = WorldState.folder()
	local time = folder and folder:GetAttribute("ClockTime") or 12
	local look, fixedClock = targetLook(zone, WorldState.read(), time)
	local clock = fixedClock or time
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
			if target[1][target[2]] ~= target[3] then
				TweenService:Create(target[1], info, { [target[2]] = target[3] }):Play()
			end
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
