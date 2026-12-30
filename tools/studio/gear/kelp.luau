-- Forest trawler: heavy bulwarks, roofed helm, bronze lamps, a gantry with blocks and nets at the stern.
local M = Enum.Material

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

return function(kit: any, hull: any, props: any)
	kit:group("PlankA", { role = "main", material = M.Wood, smooth = 28 })
	kit:group("PlankB", { role = "main", material = M.Wood, shade = -0.14, smooth = 28 })
	kit:group("Tar", { role = "tar", material = M.Wood, smooth = 28 })
	kit:group("Rail", { role = "trim", material = M.Wood })
	kit:group("Strake", { role = "trim", material = M.Wood, shade = -0.25 })
	kit:group("Stem", { role = "trim", material = M.Wood, shade = -0.35 })
	kit:group("DeckA", { role = "deck", material = M.Wood })
	kit:group("DeckB", { role = "deck", material = M.Wood, shade = -0.1 })
	kit:group("DeckEdge", { role = "deck", material = M.Wood, shade = -0.35 })
	kit:group("Frame", { role = "main", material = M.Wood, shade = -0.35 })
	kit:group("House", { role = "main", material = M.WoodPlanks, shade = 0.05 })
	kit:group("Post", { role = "trim", material = M.Wood, shade = -0.1 })
	kit:group("Roof", { role = "canvas", material = M.WoodPlanks, shade = -0.35 })
	kit:group("Bench", { role = "trim", material = M.Wood, shade = -0.2 })
	kit:group("Iron", { role = "iron", material = M.CorrodedMetal })
	kit:group("Bronze", { role = "brass", material = M.Metal })
	kit:group("Rope", { role = "rope", material = M.Fabric })
	kit:group("Net", { role = "net", material = M.Fabric })
	kit:group("Rubber", { role = "rubber", material = M.Slate })
	kit:group("Canvas", { role = "canvas", material = M.Fabric, shade = -0.25 })
	kit:group("Glass", { role = "glass", material = M.Glass, transparency = 0.65 })
	kit:group("Flame", { role = "glow", material = M.Neon })
	kit:group("Dial", { role = "glass", material = M.Glass })
	local form = hull(kit, {
		width = 14.5,
		length = 28,
		bow = 9,
		planks = 5,
		lap = 0.09,
		rail = 1.35,
		bowRise = 2.7,
		sternRise = 0.5,
		rake = 3,
		keel = -2.1,
		stern = 0.9,
		full = 0.24,
		belly = 0.37,
		point = 2.1,
		bands = { "Tar" },
		strake = 0.78,
		strakeWidth = 0.36,
		railWidth = 0.75,
		railHeight = 0.26,
		post = 1,
		board = 0.95,
		frames = 10,
	})
	local deck = 1.3
	-- Second rubbing strake and iron straps on the bow.
	for _, side in { -1, 1 } do
		local low = {}
		for _, t in form.ts do
			table.insert(low, form.at(t, 0.58, side, 0.08))
		end
		kit:sweep("Strake", low, 0.28, 0.28)
		for _, t in { 0.93, 0.965 } do
			local strap = {}
			for _, s in { 0.45, 0.6, 0.75, 0.9, 0.98 } do
				table.insert(strap, form.at(t, s, side, 0.06))
			end
			kit:sweep("Iron", strap, 0.3, 0.1)
		end
		-- Hawse pipe and old tyres as fenders.
		local eye = form.at(0.88, 0.86, side, 0.05)
		kit:rod("Bronze", eye - v(side * 0.15, 0, 0), eye + v(side * 0.16, 0, -0.08), 0.7)
		kit:rod("Rubber", eye - v(side * 0.1, 0, 0), eye + v(side * 0.2, 0, -0.1), 0.42)
		for _, t in { 0.16, 0.46 } do
			local p = form.at(t, 0.66, side, 0.32)
			local out = v(side, 0, 0)
			kit:rod("Rubber", p - out * 0.24, p + out * 0.2, 1.35)
			kit:rod("Rubber", p - out * 0.15, p + out * 0.12, 1.65)
			kit:rod("Iron", p, p + out * 0.21, 0.75)
			kit:rod("Rope", p + v(0, 0.6, 0), form.at(t, 1, side, 0.12) + v(0, 0.1, 0), 0.12)
		end
	end

	-- Helm house: open at the back, low walls, windows in front.
	local x, front, back = 3.7, -2.7, 4.2
	local eave = deck + 7.3
	for _, side in { -1, 1 } do
		for _, z in { front, back } do
			kit:box("Post", v(0.4, 7.3, 0.4), CFrame.new(side * x, deck + 3.65, z))
		end
		kit:box("Post", v(0.3, 0.35, back - front), CFrame.new(side * x, eave - 0.2, (front + back) / 2))
		kit:box("House", v(0.22, 2.6, 2.6), CFrame.new(side * x, deck + 1.3, front + 1.4))
		kit:box("Post", v(0.36, 0.18, 2.9), CFrame.new(side * x, deck + 2.68, front + 1.4))
		kit:box("Post", v(0.28, 4.3, 0.24), CFrame.new(side * x, deck + 4.9, front + 2.75))
		kit:box("Glass", v(0.08, 4, 2.3), CFrame.new(side * x, deck + 4.8, front + 1.4))
		kit:beam("Post", v(side * x, eave - 1.4, back), v(side * x, eave - 0.3, back - 1.3), 0.22, 0.22)
	end
	kit:box("House", v(x * 2, 2.6, 0.24), CFrame.new(0, deck + 1.3, front))
	kit:box("Post", v(x * 2 + 0.3, 0.2, 0.42), CFrame.new(0, deck + 2.7, front))
	kit:box("Post", v(x * 2, 0.35, 0.3), CFrame.new(0, eave - 0.2, front))
	for _, sx in { -1.25, 1.25 } do
		kit:box("Post", v(0.22, 4.4, 0.24), CFrame.new(sx, deck + 4.9, front))
	end
	kit:box("Glass", v(x * 2 - 0.4, 4.1, 0.08), CFrame.new(0, deck + 4.85, front))
	-- Cambered roof with rafters.
	local function camber(rx: number): number
		return eave + 0.75 - (rx / 5) ^ 2 * 0.75
	end
	for i = -5, 4 do
		local a, b = v(i, camber(i), 0), v(i + 1, camber(i + 1), 0)
		local mid = (a + b) / 2 + v(0, 0.12, (front + back) / 2)
		kit:box(
			"Roof",
			v((b - a).Magnitude - 0.015, 0.2, back - front + 1.9),
			CFrame.fromMatrix(mid, (b - a).Unit, v(0, 0, 1):Cross((b - a).Unit))
		)
	end
	for _, z in { front - 0.85, back + 0.85 } do
		local edge = {}
		for i = -5, 5 do
			table.insert(edge, v(i, camber(i), z))
		end
		kit:sweep("Post", edge, 0.2, 0.42)
	end
	for _, side in { -1, 1 } do
		kit:box(
			"Post",
			v(0.22, 0.4, back - front + 1.9),
			CFrame.new(side * 5, eave - 0.02, (front + back) / 2)
		)
	end
	-- Chimney behind the ridge.
	kit:lathe("Iron", CFrame.new(1.9, eave + 0.5, 3) * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, 0.95 },
		{ 0.25, 0.95 },
		{ 0.26, 0.72 },
		{ 2.2, 0.72 },
		{ 2.21, 0.86 },
		{ 2.4, 0.86 },
	}, 1)
	kit:lathe(
		"Iron",
		CFrame.new(1.9, eave + 3.1, 3) * CFrame.Angles(math.pi / 2, 0, 0),
		{ { 0, 1.25 }, { 0.35, 0.3 } },
		4
	)
	kit:rod("Iron", v(1.9, eave + 2.8, 3), v(1.9, eave + 3.2, 3), 0.16)

	props.stand(kit, -1.1, deck, "Bench", "Bronze", "Dial", 1.7)
	props.wheel(
		kit,
		CFrame.new(0, deck + 2.1, -0.45) * CFrame.Angles(math.rad(-10), 0, 0),
		2.3,
		"Stem",
		"Bronze"
	)
	props.bench(kit, CFrame.new(0, deck, -6.4), "Bench", "Canvas")
	for _, side in { -1, 1 } do
		props.bench(
			kit,
			CFrame.new(side * 4.25, deck, 8.2) * CFrame.Angles(0, -side * math.pi / 2, 0),
			"Bench",
			"Canvas"
		)
		props.cleat(kit, CFrame.new(side * 5, deck + 2, 13.8), "Bronze")
	end
	props.bench(kit, CFrame.new(0, deck, 2), "Bench", "Canvas")

	-- Lamps: one hangs inside the house, two under the eaves in front.
	kit:rod("Iron", v(0, eave + 0.7, 0.6), v(0, eave - 0.35, 0.6), 0.08)
	props.lantern(kit, v(0, eave - 1.6, 0.6), 1.3, "Bronze", "Glass", "Flame")
	for _, side in { -1, 1 } do
		kit:box("Iron", v(0.1, 0.1, 0.9), CFrame.new(side * 4.4, eave - 0.05, front - 1.2))
		props.lantern(kit, v(side * 4.4, eave - 1.6, front - 1.5), 1.5, "Bronze", "Glass", "Flame")
	end

	-- Gantry over the stern with two blocks and a net hung up to dry.
	local gy, gz = deck + 7.2, 12.4
	for _, side in { -1, 1 } do
		kit:beam("Post", v(side * 5.9, deck, 12.9), v(side * 4.9, gy, gz), 0.42, 0.42)
		kit:beam("Post", v(side * 5.95, deck + 0.4, 10.4), v(side * 5.15, gy - 1.6, gz + 0.05), 0.28, 0.28)
		kit:rod("Bronze", v(side * 5.1, gy - 0.02, gz), v(side * 4.6, gy - 0.02, gz), 0.62)
		kit:rod("Rope", v(side * 2.6, gy - 0.1, gz), v(side * 2.6, gy - 0.75, gz), 0.1)
		props.block(kit, CFrame.new(side * 2.6, gy - 1.1, gz), 0.75, "Stem", "Bronze")
		kit:rod("Rope", v(side * 2.6, gy - 1.4, gz), v(side * 5.6, deck + 1.7, 12.6), 0.09)
	end
	kit:rod("Post", v(-5.4, gy, gz), v(5.4, gy, gz), 0.42)
	for i = -10, 10 do
		local nx = i * 0.2
		local hang = 0.75 + 0.35 * math.sin(i * 1.7) + 0.3 * (1 - (i / 10) ^ 2)
		kit:rod("Net", v(nx, gy + 0.18, gz), v(nx + 0.12 * math.sin(i * 2.3), gy - hang, gz + 0.16), 0.13)
	end
	props.crate(
		kit,
		CFrame.new(-5.1, deck, 5.4) * CFrame.Angles(0, 0.08, 0),
		v(1.7, 1.5, 1.9),
		"DeckB",
		"Bench"
	)
	props.crate(
		kit,
		CFrame.new(5.1, deck, 5.3) * CFrame.Angles(0, -0.12, 0),
		v(1.6, 1.3, 1.7),
		"DeckB",
		"Bench"
	)
	props.buoy(
		kit,
		CFrame.new(-3.9, deck + 1.5, -0.95) * CFrame.Angles(0, math.pi / 2, 0),
		1.7,
		"Canvas",
		"Bronze"
	)
	props.anchor(
		kit,
		CFrame.new(3.2, deck + 0.4, -8.6) * CFrame.Angles(math.rad(-15), math.rad(-52), 0),
		2.6,
		"Iron"
	)
	props.coil(kit, v(-3, deck, -8.2), 1.8, "Rope")
end
