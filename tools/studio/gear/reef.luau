-- Reef cutter: a fast launch. Smooth painted sides, varnished mahogany, polished metal, raked windscreen.
local M = Enum.Material

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

return function(kit: any, hull: any, props: any)
	kit:group("PlankA", { role = "main", material = M.Wood, smooth = 40 })
	kit:group("PlankB", { role = "main", material = M.Wood, shade = -0.05, smooth = 40 })
	kit:group("Tar", { role = "trim", material = M.Wood, shade = -0.25, smooth = 40 })
	kit:group("Rail", { role = "varnish", material = M.Wood })
	kit:group("Strake", { role = "steel", material = M.Metal })
	kit:group("Stem", { role = "varnish", material = M.Wood, shade = -0.2 })
	kit:group("DeckA", { role = "deck", material = M.Wood })
	kit:group("DeckB", { role = "deck", material = M.Wood, shade = -0.07 })
	kit:group("DeckEdge", { role = "varnish", material = M.Wood })
	kit:group("Frame", { role = "main", material = M.Wood, shade = -0.15 })
	kit:group("Console", { role = "varnish", material = M.Wood, shade = -0.08 })
	kit:group("Steel", { role = "steel", material = M.Metal })
	kit:group("Stripe", { role = "trim", material = M.Wood })
	kit:group("Rope", { role = "rope", material = M.Fabric })
	kit:group("Cushion", { role = "trim", material = M.Leather, shade = -0.2 })
	kit:group("Glass", { role = "glass", material = M.Glass, transparency = 0.6 })
	kit:group("Flame", { role = "glow", material = M.Neon })
	kit:group("Cowl", { role = "trim", material = M.Metal, smooth = 50 })
	kit:group("Dark", { role = "rubber", material = M.Metal, shade = 0.12 })
	kit:group("Dial", { role = "glass", material = M.Glass })
	local form = hull(kit, {
		width = 13,
		length = 26,
		bow = 9,
		planks = 5,
		lap = 0.02,
		rail = 1.15,
		bowRise = 1.5,
		sternRise = -0.1,
		rake = 4.2,
		keel = -1.8,
		stern = 0.88,
		full = 0.26,
		belly = 0.36,
		point = 1.75,
		bands = { "Tar" },
		strake = 0.8,
		strakeWidth = 0.16,
		railWidth = 0.6,
		railHeight = 0.16,
		post = 0.25,
		board = 0.62,
	})
	local deck = 1.3
	-- A narrow painted line under the rail.
	for _, side in { -1, 1 } do
		local line = {}
		for _, t in form.ts do
			table.insert(line, form.at(t, 0.93, side, 0.02))
		end
		kit:sweep("Stripe", line, 0.1, 0.2)
	end
	-- Console with raked windscreen.
	local z = -1.2
	kit:box("Console", v(4.4, 2.2, 1.3), CFrame.new(0, deck + 1.1, z))
	kit:box("Console", v(4.8, 0.2, 1.7), CFrame.new(0, deck + 2.25, z))
	kit:box("Steel", v(4.9, 0.08, 1.8), CFrame.new(0, deck + 0.14, z))
	kit:box(
		"Stem",
		v(3.6, 0.85, 0.12),
		CFrame.new(0, deck + 2.62, z + 0.35) * CFrame.Angles(math.rad(-28), 0, 0)
	)
	for i = -1, 1 do
		local dial = CFrame.new(i * 1.05, deck + 2.68, z + 0.42) * CFrame.Angles(math.rad(-28), 0, 0)
		kit:rod("Steel", dial * v(0, 0, -0.05), dial * v(0, 0, 0.06), 0.6)
		kit:rod("Dial", dial * v(0, 0, 0), dial * v(0, 0, 0.075), 0.48)
	end
	props.wheel(
		kit,
		CFrame.new(0, deck + 1.95, z + 1) * CFrame.Angles(math.rad(-22), 0, 0),
		1.7,
		"Stem",
		"Steel"
	)
	local foot, head = deck + 2.35, deck + 4.6
	local function pane(a: Vector3, b: Vector3, c: Vector3, d: Vector3)
		kit:quad("Glass", a, b, c, d, 0.08, v(0, 0, 1))
		kit:sweep("Steel", { a, b, c, d, a }, 0.11)
	end
	local lf, rf = v(-1.7, foot, z - 0.75), v(1.7, foot, z - 0.75)
	local lh, rh = v(-1.55, head, z + 0.35), v(1.55, head, z + 0.35)
	pane(lf, rf, rh, lh)
	pane(v(-2.5, foot, z + 0.75), lf, lh, v(-2.25, head - 0.15, z + 1.5))
	pane(rf, v(2.5, foot, z + 0.75), v(2.25, head - 0.15, z + 1.5), rh)
	-- Light arch behind the skipper.
	for _, side in { -1, 1 } do
		for _, dz in { 0, 1.1 } do
			kit:sweep("Steel", {
				v(side * 5.5, deck + 1.1, 4.2 + dz),
				v(side * 5.25, deck + 4.4, 4.9 + dz),
				v(side * 4.7, deck + 6, 5.3 + dz * 0.8),
				v(side * 3.6, deck + 6.7, 5.5 + dz * 0.7),
				v(0, deck + 6.95, 5.55 + dz * 0.6),
			}, 0.18)
		end
		for i = 0, 2 do
			local y = deck + 2 + i * 1.1
			kit:rod("Steel", v(side * 5.42, y, 4.45 + i * 0.2), v(side * 5.42, y, 5.5 + i * 0.2), 0.12)
		end
		props.cleat(kit, CFrame.new(side * 4.6, deck + 1.32, 12.8), "Steel")
		props.cleat(
			kit,
			CFrame.new(side * 2.4, deck + 0.06, -8.6) * CFrame.Angles(0, math.pi / 2, 0),
			"Steel"
		)
		-- Low locker benches along the sides.
		local at = CFrame.new(side * 3.5, deck, 7.2) * CFrame.Angles(0, -side * math.pi / 2, 0)
		kit:box("Console", v(3.6, 1.35, 2.1), at * CFrame.new(0, 0.68, 0))
		kit:box("Rail", v(3.8, 0.14, 2.3), at * CFrame.new(0, 1.42, 0))
		kit:box("Cushion", v(3.6, 0.32, 2.1), at * CFrame.new(0, 1.63, 0))
		kit:box("Steel", v(0.5, 0.12, 0.08), at * CFrame.new(0, 0.95, -1.08))
		kit:box(
			"Cushion",
			v(3.6, 1.15, 0.3),
			at * CFrame.new(0, 2.35, 1.2) * CFrame.Angles(math.rad(10), 0, 0)
		)
	end
	for _, side in { -1, 1 } do
		props.motor(kit, CFrame.new(side * 4, deck + 1.1, 13), "Cowl", "Steel", "Steel", "Dark")
	end
	props.lantern(kit, v(0, deck + 7.05, 5.95), 1.2, "Steel", "Glass", "Flame")
	-- Bow bench.
	kit:box("Console", v(2.6, 1.35, 2), CFrame.new(0, deck + 0.68, -5.6))
	kit:box("Rail", v(2.8, 0.14, 2.2), CFrame.new(0, deck + 1.42, -5.6))
	kit:box("Cushion", v(2.6, 0.32, 2), CFrame.new(0, deck + 1.63, -5.6))
	-- Bow rail in polished tube.
	for _, side in { -1, 1 } do
		local tube = {}
		for _, t in { 0.66, 0.72, 0.8, 0.88, 0.94, 0.985 } do
			local p = form.at(t, 1, side)
			table.insert(tube, p + v(-side * 0.15, if t < 0.68 then 0.1 else 0.95, 0))
		end
		kit:sweep("Steel", tube, 0.13)
		for _, t in { 0.72, 0.8, 0.88, 0.94 } do
			local p = form.at(t, 1, side) + v(-side * 0.15, 0, 0)
			kit:rod("Steel", p, p + v(0, 0.95, 0), 0.1)
		end
	end
	props.coil(kit, v(-1.9, deck, -8), 1.4, "Rope")
end
