-- The six rods. Pieces of the grip hang on the Handle (its front is -Z); pieces of segment 1..4 of the blank are made
-- around the middle of that segment, so they bend along. Lengths are those of RodModels.
local M = Enum.Material

local Rods = {}

Rods.LENGTH =
	{ Wooden = 5.6, Coral = 6.1, Tidecaller = 6.6, Kelpweave = 7.1, Trenchlight = 7.6, AbyssCrown = 8.1 }
local SEGMENTS = 4

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function ring(at: CFrame, radius: number, count: number): { Vector3 }
	local points = {}
	for i = 0, count do
		local a = i / count * math.pi * 2
		table.insert(points, at * v(math.cos(a) * radius, math.sin(a) * radius, 0))
	end
	return points
end

-- Round shape along the rod: profile = { { z, diameter }, ... } from back (+Z) to front.
local function turned(kit: any, group: string, profile: { { number } }, steps: number?)
	local first = profile[1][1]
	local along = {}
	for _, point in profile do
		table.insert(along, { first - point[1], point[2] })
	end
	kit:lathe(group, CFrame.new(0, 0, first), along, steps)
end

local function spiral(
	kit: any,
	group: string,
	z0: number,
	z1: number,
	d0: number,
	d1: number,
	turns: number,
	thick,
	start
)
	local points, count = {}, math.ceil(math.abs(turns) * 6)
	for i = 0, count do
		local k = i / count
		local a, r = (start or 0) + k * turns * math.pi * 2, (d0 + (d1 - d0) * k) / 2
		table.insert(points, v(math.cos(a) * r, math.sin(a) * r, z0 + (z1 - z0) * k))
	end
	kit:sweep(group, points, thick, thick)
end

-- The tapering blank with line guides underneath. o = { from, to (diameters), blank, guide, wrap, each(i, half, d0, d1) }
local function blank(kit: any, id: string, o: any)
	local long = (Rods.LENGTH[id] - 0.7) / SEGMENTS
	local function thick(i: number): number
		return o.from + (o.to - o.from) * i / SEGMENTS
	end
	for i = 1, SEGMENTS do
		kit:on(i)
		local d0, d1, half = thick(i - 1), thick(i), long / 2
		if o.knots then
			-- Bamboo: thicker rings where the leaves once grew.
			local profile = { { half, d0 } }
			for k = 1, 3 do
				local z = half - long * (k - 0.5) / 3
				local d = d0 + (d1 - d0) * (k - 0.5) / 3
				table.insert(profile, { z + 0.05, d * 0.96 })
				table.insert(profile, { z + 0.015, d * 1.28 })
				table.insert(profile, { z - 0.015, d * 1.28 })
				table.insert(profile, { z - 0.05, d * 0.96 })
			end
			table.insert(profile, { -half, d1 })
			turned(kit, o.blank, profile, 1)
		else
			turned(kit, o.blank, { { half, d0 }, { -half, d1 } }, 2)
		end
		-- One guide near the front of each segment; the last one is the tip ring.
		local z = if i == SEGMENTS then -half + 0.02 else -half * 0.45
		local size = 0.15 - i * 0.026
		local d = d0 + (d1 - d0) * 0.72
		turned(
			kit,
			o.wrap,
			{ { z + 0.17, d * 1.12 }, { z + 0.15, d * 1.26 }, { z - 0.05, d * 1.26 }, { z - 0.07, d * 1.12 } },
			1
		)
		local center = v(0, -d / 2 - size - 0.015, z)
		kit:sweep(o.guide, ring(CFrame.new(center), size, 8), 0.034, 0.034)
		for _, side in { -1, 1 } do
			kit:rod(
				o.guide,
				v(side * 0.02, -d * 0.45, z + 0.14),
				center + v(side * size * 0.75, size * 0.45, 0),
				0.026
			)
		end
		if o.each then
			o.each(i, half, d0, d1)
		end
	end
	kit:on(0)
end

local SEAT = -0.72 -- the reel hangs here, just in front of the hand

-- Drum with one wide spool: the oldest kind of reel.
local function drum(kit: any, d: number, side: string, rim: string, line: string, knob: string)
	local y = -d / 2 - 0.2
	local function disc(group: string, x0: number, x1: number, size: number)
		kit:rod(group, v(x0, y, SEAT), v(x1, y, SEAT), size)
	end
	disc(line, -0.1, 0.1, d * 0.8)
	for _, s in { -1, 1 } do
		disc(rim, s * 0.1, s * 0.145, d)
		disc(side, s * 0.1, s * 0.16, d * 0.86)
		disc(rim, s * 0.1, s * 0.18, d * 0.3)
	end
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		kit:rod(
			rim,
			v(0.1, y + math.sin(a) * d * 0.31, SEAT + math.cos(a) * d * 0.31),
			v(0.17, y + math.sin(a) * d * 0.31, SEAT + math.cos(a) * d * 0.31),
			0.07
		)
	end
	for _, s in { -1, 1 } do
		local at = v(0.16, y + s * d * 0.33, SEAT + s * 0.1)
		kit:rod(rim, at, at + v(0.05, 0, 0), 0.08)
		kit:lathe(
			knob,
			CFrame.new(at + v(0.04, 0, 0)) * CFrame.Angles(0, -math.pi / 2, 0),
			{ { 0, 0.07 }, { 0.09, 0.12 }, { 0.2, 0.1 } },
			1
		)
	end
	kit:box(rim, v(0.12, 0.2, 0.16), CFrame.new(0, -0.18, SEAT))
	kit:box(rim, v(0.12, 0.05, 0.62), CFrame.new(0, -0.115, SEAT))
end

-- Multiplier: two side plates, bars between them, a crank with a star drag on the right.
local function multiplier(
	kit: any,
	d: number,
	wide: number,
	plate: string,
	rim: string,
	line: string,
	knob: string
)
	local y, w = -d / 2 - 0.17, wide / 2
	local function disc(group: string, x0: number, x1: number, size: number)
		kit:rod(group, v(x0, y, SEAT), v(x1, y, SEAT), size)
	end
	disc(line, -w, w, d * 0.66)
	for _, s in { -1, 1 } do
		disc(rim, s * w, s * (w + 0.05), d)
		disc(plate, s * (w + 0.05), s * (w + 0.11), d * 0.9)
		disc(plate, s * (w + 0.11), s * (w + 0.15), d * 0.62)
		disc(rim, s * w * 0.86, s * w * 0.9, d * 0.82)
	end
	for _, a in { 35, 145, 215, 325 } do
		local p = v(0, y + math.sin(math.rad(a)) * d * 0.44, SEAT + math.cos(math.rad(a)) * d * 0.44)
		kit:rod(rim, p - v(w, 0, 0), p + v(w, 0, 0), 0.045)
	end
	-- Star drag and crank.
	local hub = v(w + 0.15, y - d * 0.06, SEAT)
	kit:rod(rim, hub, hub + v(0.16, 0, 0), 0.09)
	for i = 0, 2 do
		kit:box(
			rim,
			v(0.035, d * 0.42, 0.055),
			CFrame.new(hub + v(0.06, 0, 0)) * CFrame.Angles(i * math.pi / 3, 0, 0)
		)
	end
	local tail, head = hub + v(0.15, d * 0.14, -d * 0.1), hub + v(0.17, -d * 0.42, d * 0.3)
	kit:beam(rim, tail, head, 0.035, 0.09)
	kit:lathe(
		knob,
		CFrame.new(head) * CFrame.Angles(0, -math.pi / 2, 0),
		{ { 0, 0.07 }, { 0.08, 0.13 }, { 0.2, 0.14 }, { 0.26, 0.09 } },
		1
	)
	kit:box(rim, v(0.14, 0.12, 0.2), CFrame.new(0, -0.17, SEAT))
	kit:box(rim, v(0.13, 0.05, 0.7), CFrame.new(0, -0.125, SEAT))
end

-- Seat for the reel: a tube with two hoods that clamp the foot.
local function clamp(kit: any, tube: string, metal: string)
	turned(kit, tube, { { -0.4, 0.21 }, { -1.08, 0.2 } }, 1)
	turned(kit, metal, { { -0.38, 0.27 }, { -0.42, 0.29 }, { -0.5, 0.27 } }, 1)
	turned(kit, metal, { { -0.94, 0.26 }, { -1, 0.29 }, { -1.1, 0.27 }, { -1.14, 0.2 } }, 1)
end

function Rods.Wooden(kit: any)
	kit:group("Blank", { role = "main", material = M.Wood })
	kit:group("Grip", { role = "cork", material = M.Wood, shade = -0.35 })
	kit:group("Cord", { role = "rope", material = M.Fabric, coarse = true })
	kit:group("Wrap", { role = "leather", material = M.Fabric })
	kit:group("Fitting", { role = "trim", material = M.Metal })
	kit:group("Drum", { role = "leather", material = M.Wood, shade = 0.12 })
	kit:group("Line", { role = "line", material = M.Fabric })
	turned(
		kit,
		"Grip",
		{ { 1, 0.2 }, { 0.96, 0.27 }, { 0.84, 0.27 }, { 0.78, 0.2 }, { -0.5, 0.2 }, { -1.05, 0.17 } },
		1
	)
	-- Cord wound tightly around the grip.
	for i = 0, 15 do
		turned(
			kit,
			"Cord",
			{ { 0.62 - i * 0.066, 0.25 }, { 0.6 - i * 0.066, 0.275 }, { 0.565 - i * 0.066, 0.25 } },
			1
		)
	end
	for _, z in { -0.47, -0.98 } do
		turned(kit, "Fitting", { { z, 0.25 }, { z - 0.09, 0.25 } }, 1)
	end
	drum(kit, 0.6, "Drum", "Fitting", "Line", "Drum")
	blank(
		kit,
		"Wooden",
		{ from = 0.165, to = 0.07, knots = true, blank = "Blank", guide = "Fitting", wrap = "Wrap" }
	)
end

function Rods.Coral(kit: any)
	kit:group("Blank", { role = "main", material = M.Metal })
	kit:group("Inlay", { role = "glow", material = M.Marble })
	kit:group("Cork", { role = "cork", material = M.Sand })
	kit:group("Fitting", { role = "trim", material = M.Metal })
	kit:group("Plate", { role = "main", material = M.Metal, shade = -0.2 })
	kit:group("Wrap", { role = "main", material = M.Fabric, shade = -0.45 })
	kit:group("Line", { role = "line", material = M.Fabric })
	turned(
		kit,
		"Cork",
		{ { 1, 0.24 }, { 0.95, 0.31 }, { 0.8, 0.31 }, { 0.6, 0.25 }, { 0.1, 0.27 }, { -0.4, 0.23 } },
		2
	)
	turned(kit, "Fitting", { { 1.08, 0.2 }, { 1.05, 0.26 }, { 0.98, 0.26 } }, 1)
	clamp(kit, "Plate", "Fitting")
	turned(kit, "Cork", { { -1.12, 0.24 }, { -1.3, 0.25 }, { -1.5, 0.17 } }, 2)
	multiplier(kit, 0.52, 0.34, "Plate", "Fitting", "Line", "Cork")
	blank(kit, "Coral", {
		from = 0.15,
		to = 0.055,
		blank = "Blank",
		guide = "Fitting",
		wrap = "Wrap",
		each = function(i, half, d0, d1)
			if i <= 2 then
				-- Veins of shell set into the composite.
				spiral(kit, "Inlay", half * 0.8, -half * 0.25, d0 * 0.93, d1 * 0.98, 1.6, 0.035, i)
				spiral(kit, "Inlay", half * 0.8, -half * 0.25, d0 * 0.93, d1 * 0.98, -1.1, 0.026, i + 2)
			end
		end,
	})
end

function Rods.Tidecaller(kit: any)
	kit:group("Blank", { role = "main", material = M.Metal })
	kit:group("Grip", { role = "leather", material = M.Leather })
	kit:group("Fitting", { role = "trim", material = M.Metal })
	kit:group("Plate", { role = "main", material = M.Metal, shade = -0.25 })
	kit:group("Wrap", { role = "main", material = M.Fabric, shade = -0.5 })
	kit:group("Gem", { role = "glow", material = M.Glass })
	kit:group("Line", { role = "line", material = M.Fabric })
	turned(kit, "Grip", { { 0.95, 0.3 }, { 0.8, 0.31 }, { 0.6, 0.25 }, { 0.1, 0.27 }, { -0.4, 0.24 } }, 2)
	spiral(kit, "Fitting", 0.6, -0.36, 0.26, 0.25, 5, 0.022)
	turned(kit, "Fitting", { { 1.16, 0.24 }, { 1.12, 0.31 }, { 0.98, 0.33 }, { 0.93, 0.31 } }, 1)
	turned(kit, "Gem", { { 1.24, 0.1 }, { 1.2, 0.18 }, { 1.14, 0.2 } }, 1)
	clamp(kit, "Plate", "Fitting")
	turned(kit, "Grip", { { -1.14, 0.24 }, { -1.5, 0.23 }, { -1.72, 0.17 } }, 2)
	multiplier(kit, 0.6, 0.42, "Plate", "Fitting", "Line", "Grip")
	blank(kit, "Tidecaller", {
		from = 0.155,
		to = 0.055,
		blank = "Blank",
		guide = "Fitting",
		wrap = "Wrap",
		each = function(i, half, d0)
			turned(kit, "Fitting", { { half, d0 * 1.2 }, { half - 0.12, d0 * 1.2 }, { half - 0.16, d0 } }, 1)
			if i == 1 then
				-- A wave that runs around the foot of the blank.
				for k = 0, 2 do
					spiral(
						kit,
						"Fitting",
						half - 0.35 - k * 0.13,
						half - 0.6 - k * 0.13,
						d0 * 1.02,
						d0,
						1,
						0.03,
						k * 1.4
					)
				end
			end
		end,
	})
end

function Rods.Kelpweave(kit: any)
	kit:group("Blank", { role = "main", material = M.Fabric, shade = -0.35 })
	kit:group("WeaveA", { role = "main", material = M.Fabric })
	kit:group("WeaveB", { role = "glow", material = M.Fabric, shade = -0.25 })
	kit:group("Grip", { role = "leather", material = M.Leather })
	kit:group("Fitting", { role = "trim", material = M.Metal })
	kit:group("Drum", { role = "leather", material = M.Wood })
	kit:group("Wrap", { role = "rope", material = M.Fabric })
	kit:group("Line", { role = "line", material = M.Fabric })
	turned(kit, "Grip", { { 1, 0.25 }, { 0.9, 0.31 }, { 0.75, 0.27 }, { 0.2, 0.27 }, { -0.4, 0.24 } }, 2)
	spiral(kit, "Wrap", 0.72, -0.38, 0.27, 0.25, 4, 0.03)
	spiral(kit, "Wrap", 0.72, -0.38, 0.27, 0.25, -4, 0.03)
	turned(kit, "Fitting", { { 1.14, 0.14 }, { 1.1, 0.26 }, { 1.02, 0.29 }, { 0.96, 0.27 } }, 1)
	clamp(kit, "Drum", "Fitting")
	turned(kit, "Grip", { { -1.12, 0.24 }, { -1.55, 0.18 } }, 2)
	drum(kit, 0.72, "Drum", "Fitting", "Line", "Drum")
	blank(kit, "Kelpweave", {
		from = 0.13,
		to = 0.05,
		blank = "Blank",
		guide = "Fitting",
		wrap = "Fitting",
		each = function(i, half, d0, d1)
			-- Three strands twisted around a core; they never cross, which keeps the triangles down.
			for k = 0, 2 do
				local strand = if k == 2 then "WeaveB" else "WeaveA"
				local wide = 0.062 - i * 0.007
				spiral(kit, strand, half, -half, d0 + 0.005, d1 + 0.005, 1.4, wide, k * math.pi * 2 / 3)
			end
			turned(
				kit,
				"Fitting",
				{ { half, d0 * 1.45 }, { half - 0.13, d0 * 1.45 }, { half - 0.18, d0 * 1.2 } },
				1
			)
		end,
	})
end

function Rods.Trenchlight(kit: any)
	kit:group("Blank", { role = "main", material = M.Metal })
	kit:group("Grip", { role = "rubber", material = M.Leather })
	kit:group("Fitting", { role = "trim", material = M.Metal })
	kit:group("Plate", { role = "main", material = M.Metal, shade = 0.06 })
	kit:group("Wrap", { role = "trim", material = M.Metal, shade = -0.3 })
	kit:group("Line", { role = "line", material = M.Fabric })
	kit:group("Glass", { role = "glass", material = M.Glass, transparency = 0.55 })
	kit:group("Flame", { role = "glow", material = M.Neon })
	turned(kit, "Grip", { { 1.05, 0.28 }, { 0.95, 0.31 }, { 0.6, 0.26 }, { 0.1, 0.28 }, { -0.4, 0.25 } }, 1)
	for i = 0, 8 do
		turned(kit, "Grip", { { 0.56 - i * 0.1, 0.295 }, { 0.51 - i * 0.1, 0.295 } }, 1)
	end
	turned(kit, "Fitting", { { 1.18, 0.22 }, { 1.15, 0.3 }, { 1.02, 0.32 } }, 1)
	clamp(kit, "Plate", "Fitting")
	-- Long machined foregrip with flutes.
	turned(kit, "Plate", { { -1.14, 0.25 }, { -1.9, 0.23 }, { -2, 0.17 } }, 1)
	for i = 0, 5 do
		local a = i * math.pi / 3
		kit:box(
			"Grip",
			v(0.03, 0.05, 0.6),
			CFrame.new(0, 0, -1.52) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.115, 0)
		)
	end
	-- Diver's lamp on a bracket above the seat.
	local lamp = CFrame.new(0, 0.33, -0.86)
	kit:box("Fitting", v(0.07, 0.2, 0.16), CFrame.new(0, 0.17, -0.72))
	kit:lathe("Plate", lamp * CFrame.new(0, 0, 0.26), { { 0, 0.12 }, { 0.05, 0.2 }, { 0.2, 0.22 } }, 1)
	kit:lathe("Glass", lamp * CFrame.new(0, 0, 0.06), { { 0, 0.18 }, { 0.2, 0.18 }, { 0.26, 0.1 } }, 1)
	kit:lathe("Flame", lamp * CFrame.new(0, 0, 0.06), { { 0, 0.08 }, { 0.15, 0.08 } }, 1)
	kit:lathe("Fitting", lamp * CFrame.new(0, 0, -0.1), { { 0, 0.22 }, { 0.03, 0.22 } }, 1)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3 + math.pi / 6
		local p = v(math.cos(a) * 0.105, math.sin(a) * 0.105, 0)
		kit:rod("Fitting", lamp * (p + v(0, 0, 0.08)), lamp * (p + v(0, 0, -0.12)), 0.025)
	end
	kit:lamp((lamp * CFrame.new(0, 0, -0.05)).Position)
	multiplier(kit, 0.66, 0.46, "Plate", "Fitting", "Line", "Grip")
	blank(kit, "Trenchlight", {
		from = 0.16,
		to = 0.055,
		blank = "Blank",
		guide = "Fitting",
		wrap = "Wrap",
		each = function(_, half, d0)
			turned(kit, "Fitting", { { half, d0 * 1.22 }, { half - 0.05, d0 * 1.22 } }, 1)
			turned(kit, "Fitting", { { half - 0.1, d0 * 1.18 }, { half - 0.13, d0 * 1.18 } }, 1)
		end,
	})
end

function Rods.AbyssCrown(kit: any)
	kit:group("Blank", { role = "main", material = M.Marble })
	kit:group("Grip", { role = "leather", material = M.Leather, shade = -0.45 })
	kit:group("Fitting", { role = "trim", material = M.Metal })
	kit:group("Plate", { role = "main", material = M.Marble })
	kit:group("Gem", { role = "glow", material = M.Glass })
	kit:group("Line", { role = "line", material = M.Fabric })
	turned(kit, "Grip", { { 0.86, 0.27 }, { 0.6, 0.26 }, { 0.1, 0.29 }, { -0.4, 0.25 } }, 2)
	spiral(kit, "Fitting", 0.78, -0.38, 0.27, 0.26, 3, 0.03)
	spiral(kit, "Fitting", 0.78, -0.38, 0.27, 0.26, -3, 0.03)
	-- Pommel: a cut stone held by four claws.
	turned(kit, "Fitting", { { 1.08, 0.24 }, { 1.02, 0.33 }, { 0.94, 0.34 }, { 0.86, 0.3 } }, 1)
	turned(kit, "Gem", { { 1.32, 0.07 }, { 1.22, 0.22 }, { 1.12, 0.26 }, { 1.05, 0.2 } }, 1)
	for i = 0, 3 do
		local a = i * math.pi / 2
		local x, y = math.cos(a), math.sin(a)
		kit:sweep(
			"Fitting",
			{ v(x * 0.14, y * 0.14, 1.04), v(x * 0.15, y * 0.15, 1.15), v(x * 0.1, y * 0.1, 1.26) },
			0.035,
			0.035
		)
	end
	clamp(kit, "Plate", "Fitting")
	turned(kit, "Grip", { { -1.14, 0.25 }, { -1.5, 0.24 } }, 1)
	-- The crown opens around the foot of the blank.
	turned(kit, "Fitting", { { -1.5, 0.27 }, { -1.56, 0.32 }, { -1.64, 0.3 }, { -1.68, 0.22 } }, 1)
	for i = 0, 5 do
		local a = i * math.pi / 3
		local tall = if i % 2 == 0 then 0.42 else 0.26
		local base, out = v(math.cos(a), math.sin(a), 0), if i % 2 == 0 then 0.21 else 0.18
		kit:sweep("Fitting", {
			base * 0.14 + v(0, 0, -1.6),
			base * (out - 0.01) + v(0, 0, -1.6 - tall * 0.5),
			base * out + v(0, 0, -1.6 - tall),
		}, 0.05, 0.03)
		if i % 2 == 0 then
			kit:lathe(
				"Gem",
				CFrame.new(base * out + v(0, 0, -1.58 - tall)),
				{ { 0, 0.05 }, { 0.04, 0.09 }, { 0.12, 0.03 } },
				1
			)
		end
	end
	multiplier(kit, 0.72, 0.5, "Plate", "Fitting", "Line", "Grip")
	blank(kit, "AbyssCrown", {
		from = 0.165,
		to = 0.055,
		blank = "Blank",
		guide = "Fitting",
		wrap = "Fitting",
		each = function(i, half, d0, d1)
			turned(kit, "Fitting", {
				{ half, d0 * 1.2 },
				{ half - 0.03, d0 * 1.34 },
				{ half - 0.1, d0 * 1.34 },
				{ half - 0.14, d0 * 1.2 },
			}, 1)
			if i <= 3 then
				spiral(kit, "Fitting", half - 0.14, -half * 0.3, d0 * 0.98, d1, 1.4, 0.024, i)
			end
		end,
	})
end

return Rods
