-- Swimming styles. The meshes have no bones, so life comes from how the whole body moves: a sway behind the nose,
-- a sideways wave, a roll into the turn, bursts of speed. One style per body shape, with exceptions per species.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Species = require(Shared.config.Species)

local Swim = {}

export type Style = {
	beat: number, -- tail beats, radians per second for a fish of 2 studs; bigger ones beat slower
	yaw: number, -- degrees of sway
	slide: number, -- sideways wave as a share of the length
	roll: number, -- degrees
	pitch: number, -- degrees of nodding, for wings and paddles
	lift: number, -- up and down wave as a share of the length
	pace: number, -- speed along the path
	burst: number, -- 0 = steady, 1 = nearly stops between bursts
	upright: boolean?, -- never points the nose up or down
	pulse: number?, -- jellyfish: how much the body squeezes with every beat
	ground: boolean?, -- lives on the floor
	sideways: boolean?, -- walks sideways, facing the glass
	rest: boolean?, -- stays in its place and only turns slowly
}

local function style(values: { [string]: any }): Style
	local result: any =
		{ beat = 7, yaw = 6, slide = 0.03, roll = 3, pitch = 0, lift = 0, pace = 1, burst = 0.4 }
	for key, value in values do
		result[key] = value
	end
	return result
end

local STYLES: { [string]: Style } = {
	fish = style({}),
	flat = style({ beat = 8, yaw = 7, burst = 0.6 }),
	eel = style({ beat = 4.5, yaw = 12, slide = 0.07, roll = 5, pace = 0.8, burst = 0.2 }),
	serpent = style({ beat = 3.5, yaw = 10, slide = 0.07, roll = 7, pace = 0.75, burst = 0.2 }),
	puffer = style({ beat = 5, yaw = 4, roll = 5, slide = 0.01, lift = 0.03, pace = 0.55, burst = 0.6 }),
	angler = style({ beat = 3.5, yaw = 5, roll = 3, lift = 0.02, pace = 0.45, burst = 0.8 }),
	shark = style({ beat = 4.5, yaw = 6, slide = 0.045, roll = 4, pace = 1.15, burst = 0.15 }),
	whale = style({
		beat = 2.2,
		yaw = 1,
		slide = 0,
		roll = 3,
		pitch = 5,
		lift = 0.03,
		pace = 0.6,
		burst = 0.15,
	}),
	ray = style({
		beat = 2.6,
		yaw = 1,
		slide = 0,
		roll = 9,
		pitch = 6,
		lift = 0.05,
		pace = 0.75,
		burst = 0.25,
	}),
	turtle = style({
		beat = 2.4,
		yaw = 2,
		slide = 0,
		roll = 6,
		pitch = 7,
		lift = 0.04,
		pace = 0.5,
		burst = 0.6,
	}),
	squid = style({
		beat = 3,
		yaw = 2,
		slide = 0,
		roll = 4,
		pitch = 4,
		lift = 0.02,
		pace = 0.8,
		burst = 0.85,
	}),
	jelly = style({
		beat = 2.4,
		yaw = 3,
		slide = 0,
		roll = 4,
		pitch = 3,
		lift = 0.06,
		pace = 0.22,
		burst = 0,
		upright = true,
		pulse = 0.07,
	}),
	seahorse = style({
		beat = 2.2,
		yaw = 5,
		slide = 0,
		roll = 3,
		pitch = 5,
		lift = 0.05,
		pace = 0.3,
		burst = 0.4,
		upright = true,
	}),
	crab = style({
		beat = 9,
		yaw = 2,
		slide = 0.008,
		roll = 2,
		lift = 0.006,
		pace = 0.4,
		burst = 1,
		upright = true,
		ground = true,
		sideways = true,
	}),
	star = style({ beat = 0.7, yaw = 14, slide = 0, roll = 7, lift = 0.02, upright = true, rest = true }),
}

local shrimp =
	style({ beat = 6, yaw = 3, slide = 0, roll = 3, pitch = 6, lift = 0.03, pace = 0.5, burst = 0.9 })
local EXCEPTIONS: { [string]: Style } = {
	PrismShrimp = shrimp,
	TanglePrawn = shrimp,
	-- a mudskipper: hops along the sand in short bursts
	SandSkipper = style({
		beat = 5,
		yaw = 6,
		slide = 0,
		roll = 2,
		pitch = 5,
		lift = 0.05,
		pace = 0.35,
		burst = 1,
		upright = true,
		ground = true,
	}),
	LampSnail = style({ beat = 1, yaw = 1, roll = 1, slide = 0, pace = 0.1, upright = true, ground = true }),
}

function Swim.style(speciesId: string): Style
	return EXCEPTIONS[speciesId] or STYLES[Species.defs[speciesId].look.shape] or STYLES.fish
end

-- A clock that speeds up and slows down, but never runs backwards.
function Swim.clock(self: Style, now: number, seed: number): number
	return now + math.sin(now * 0.9 + seed * 5) * self.burst / 0.9 * 0.95
end

-- The pose around the middle of the body, for a fish of this length.
function Swim.pose(self: Style, now: number, seed: number, length: number): CFrame
	local wave = Swim.clock(self, now, seed) * self.beat * math.sqrt(2 / math.max(length, 0.5)) + seed * 7
	local sway, late = math.sin(wave), math.sin(wave - 1.1)
	return CFrame.new(late * self.slide * length, math.sin(wave + 0.8) * self.lift * length, 0)
		* CFrame.Angles(
			math.rad(self.pitch) * late,
			math.rad(self.yaw) * sway,
			math.rad(self.roll) * math.sin(wave * 0.5 + seed)
		)
end

-- Size factor of a pulsing bell: narrow and tall while it pushes, wide and flat while it glides.
function Swim.pulse(self: Style, now: number, seed: number, length: number): Vector3
	local wave = now * self.beat * math.sqrt(2 / math.max(length, 0.5)) + seed * 7
	local squeeze = (self.pulse or 0) * math.sin(wave + 0.4 * math.sin(wave))
	return Vector3.new(1 + squeeze, 1 - squeeze * 0.7, 1 + squeeze)
end

return Swim
