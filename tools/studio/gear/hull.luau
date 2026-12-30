-- Lofts a planked hull that fits the boat specs in BoatModels: bow at -Z, deck at 1.3, water at -0.4.
-- o = { width, length, bow, planks, lap (how far a plank steps out), rail, bowRise, sternRise, rake, keel, stern (width
-- of the stern, 0..1), full (0.2 round .. 1 straight sides), bends (joints in the bow), belly (height of the bottom
-- plank, 0..1), bands = { [plank] = group }, post (how far the stem stands above the rail) }
local DECK = 1.3
local OPENING = 2.5 -- half the gap in the stern where people step aboard

return function(kit: any, o: any)
	local L, W = o.length, o.width
	local bends = o.bends or 5
	local flat = 1 - o.bow / L * 1.08 -- from here on the hull narrows to the bow

	local function half(t: number): number
		if t < 0.35 then
			return W / 2 * (1 - (1 - o.stern) * (1 - t / 0.35) ^ 2)
		elseif t <= flat then
			return W / 2
		end
		local u = (t - flat) / (1 - flat)
		return math.max(W / 2 * (1 - u ^ (o.point or 1.9)), 0.12)
	end
	local function top(t: number): number
		local rise = if t > 0.45
			then ((t - 0.45) / 0.55) ^ 2 * o.bowRise
			else ((0.45 - t) / 0.45) ^ 2 * o.sternRise
		return DECK + o.rail + rise
	end
	local function bottom(t: number): number
		local lift = if t > 0.7 then ((t - 0.7) / 0.3) ^ 2 * 0.7 else 0
		return o.keel + lift + (if t < 0.2 then ((0.2 - t) / 0.2) ^ 2 * 0.5 else 0)
	end
	-- s runs from the keel (0) to the rail (1).
	local function at(t: number, s: number, side: number, out: number?): Vector3
		local w, y0, y1 = half(t), bottom(t), top(t)
		local vee = if t > flat then ((t - flat) / (1 - flat)) ^ 1.2 else 0
		local shape = o.full + (1.05 - o.full) * vee
		local x = w * s ^ shape
		local front = -L / 2 + o.rake * (1 - s) ^ 1.5
		local z = L / 2 + (front - L / 2) * t
		return Vector3.new(side * (x + (out or 0)), y0 + (y1 - y0) * s, z)
	end
	-- The s where the hull has a certain height.
	local function level(t: number, y: number): number
		return math.clamp((y - bottom(t)) / (top(t) - bottom(t)), 0, 1)
	end
	-- A point on the deck, `inset` studs from the inside of the planks, measured square to them.
	local function border(t: number, inset: number): Vector3
		local p, q = at(t, level(t, DECK), 1), at(t - 0.02, level(t - 0.02, DECK), 1)
		local slope = (q.X - p.X) / (q.Z - p.Z)
		return Vector3.new(math.max(p.X - (inset + 0.2) * math.sqrt(1 + slope * slope), 0), DECK, p.Z)
	end
	local ts = {}
	-- The middle is nearly straight, so most of the joints sit where the hull bends towards the bow.
	for _, t in { 0, 0.2, 0.4 } do
		table.insert(ts, t)
	end
	for i = 0, bends do
		table.insert(ts, flat + (1 - flat) * (1 - (1 - i / bends) ^ 1.3))
	end
	-- Heights of the plank seams. The first plank is the whole bottom, which stays under water.
	local belly = o.belly or 0.3
	local function seam(j: number): number
		return if j == 0 then 0 else belly + (1 - belly) * (j - 1) / (o.planks - 1)
	end

	for j = 1, o.planks do
		local group = o.bands and o.bands[j] or (if j % 2 == 0 then "PlankA" else "PlankB")
		local s0, s1 = seam(j - 1), math.min(seam(j) + (if j == 1 then 0.03 else 0.012), 1)
		local step = if j == 1 then 2 else 1 -- the bottom is hardly ever seen
		for _, side in { -1, 1 } do
			for i = 1, #ts - step, step do
				local t0, t1 = ts[i], ts[i + step]
				local fade0, fade1 = math.clamp((1 - t0) * 6, 0, 1), math.clamp((1 - t1) * 6, 0, 1)
				local a = at(t0, s0, side, o.lap * fade0)
				local b = at(t1, s0, side, o.lap * fade1)
				local c = at(t1, s1, side)
				local d = at(t0, s1, side)
				local inward = Vector3.new(-side, 0.35, 0.2)
				kit:quad(group, a, b, c, d, 0.2, inward)
			end
		end
	end

	-- Gunwale, a rubbing strake under it and an inner rail.
	for _, side in { -1, 1 } do
		local rail, strake, inner = {}, {}, {}
		for _, t in ts do
			table.insert(rail, at(t, 1, side) + Vector3.new(-side * 0.1, 0.06, 0))
			table.insert(strake, at(t, o.strake or 0.86, side, 0.04))
			local p = border(math.max(t, 0.02), 0.24)
			if p.X > 0.1 then
				table.insert(inner, Vector3.new(side * p.X, DECK + 0.08, p.Z))
			end
		end
		kit:sweep("Rail", rail, o.railWidth or 0.55, o.railHeight or 0.2)
		kit:sweep("Strake", strake, o.strakeWidth or 0.24, o.strakeWidth or 0.24)
		kit:sweep("DeckEdge", inner, 0.5, 0.16)
	end

	-- Stem post along the front, with a head that stands above the rail; keel underneath.
	local stem = {}
	for i = 0, 8 do
		local s = i / 8
		table.insert(stem, at(1, s, 0) + Vector3.new(0, 0, -0.02))
	end
	table.insert(stem, stem[#stem] + (stem[#stem] - stem[#stem - 1]).Unit * (o.post or 0.7))
	kit:sweep("Stem", stem, 0.42, 0.55)
	local keel = {}
	for i = 0, 6 do
		table.insert(keel, at(i / 6, 0, 0) - Vector3.new(0, 0.12, 0))
	end
	kit:sweep("Stem", keel, 0.4, 0.4)

	-- Transom: closed below the deck, above it only beside the opening.
	local back = Vector3.new(0, 0, -1)
	local rows = 6
	local function edge(y: number): number
		-- where the stern has this height
		return half(0) * level(0, y) ^ o.full
	end
	local low = bottom(0)
	for r = 1, rows do
		local y0, y1 = low + (DECK - low) * (r - 1) / rows, low + (DECK - low) * r / rows
		local x0, x1 = edge(y0), edge(y1)
		local z = L / 2 - 0.02 - (r % 2) * 0.05
		local g = if r % 2 == 0 then "PlankA" else "PlankB"
		local x = math.min(x0, x1)
		kit:box(g, Vector3.new(x * 2, y1 - y0, 0.25), CFrame.new(0, (y0 + y1) / 2, z - 0.125))
		for _, side in { -1, 1 } do
			local p, q = Vector3.new(side * x, y0, z), Vector3.new(side * x, y1, z)
			local r1 = if x1 > x0 then Vector3.new(side * x1, y1, z) else Vector3.new(side * x0, y0, z)
			kit:tri(g, p, q, r1, 0.25, back)
		end
	end
	for _, side in { -1, 1 } do
		local z, y1 = L / 2 - 0.02, top(0)
		kit:quad(
			"PlankA",
			Vector3.new(side * OPENING, DECK, z),
			Vector3.new(side * edge(DECK), DECK, z),
			Vector3.new(side * half(0), y1, z),
			Vector3.new(side * OPENING, y1, z),
			0.25,
			back
		)
		kit:beam(
			"Rail",
			Vector3.new(side * (OPENING - 0.05), y1 + 0.06, z - 0.1),
			Vector3.new(side * (half(0) + 0.05), y1 + 0.06, z - 0.1),
			0.55,
			o.railHeight or 0.2
		)
		kit:box(
			"Stem",
			Vector3.new(0.35, y1 - DECK + 0.25, 0.45),
			CFrame.new(side * OPENING, (DECK + y1) / 2, z - 0.1)
		)
	end
	kit:box("Stem", Vector3.new(OPENING * 2 + 0.3, 0.14, 0.5), CFrame.new(0, DECK + 0.05, L / 2 - 0.18))

	-- Deck planks, each cut to the outline.
	local function inside(z: number): number
		for t = 0.02, 1, 0.02 do
			local p = border(t, 0.05)
			if p.Z <= z then
				return p.X
			end
		end
		return 0
	end
	local board = o.board or 0.85
	local count = math.floor(W / board)
	for i = 0, count do
		local x = (i - count / 2) * board
		local reach = math.abs(x) + board / 2
		local front = nil
		for z = -L / 2 + 0.4, 0, 0.15 do
			if inside(z) >= reach then
				front = z
				break
			end
		end
		if front then
			local rear = L / 2 - 0.3
			while rear > 0 and inside(rear) + 0.15 < reach do
				rear -= 0.3
			end
			-- two boards end to end, never at the same place
			local cut = front + (rear - front) * (0.35 + 0.3 * ((i * 7) % 5) / 4)
			local y = DECK - 0.03 + 0.012 * ((i * 5) % 3)
			local g = if i % 3 == 0 then "DeckA" else "DeckB"
			local g2 = if i % 4 == 1 then "DeckA" else "DeckB"
			kit:box(
				g,
				Vector3.new(board - 0.05, 0.12, cut - front - 0.04),
				CFrame.new(x, y, (front + cut) / 2)
			)
			kit:box(g2, Vector3.new(board - 0.05, 0.12, rear - cut), CFrame.new(x, y, (cut + rear) / 2))
		end
	end

	-- Frames against the inside of the bulwark.
	for i = 1, (o.frames or 9) do
		local t = 0.03 + (i - 1) / ((o.frames or 9) - 1) * 0.72
		for _, side in { -1, 1 } do
			local foot, head = at(t, level(t, DECK), side, -0.36), at(t, 0.97, side, -0.36)
			foot = Vector3.new(foot.X, DECK, foot.Z)
			kit:beam("Frame", foot, head, 0.28, 0.32)
		end
	end
	return { at = at, ts = ts, half = half, top = top, bottom = bottom }
end
