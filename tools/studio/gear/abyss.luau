-- Expedition ship for the abyss: iron-banded black oak, gilded trim, portholes, a mast with a furled sail and
-- a brass and glass canopy over the helm.
local M = Enum.Material

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

return function(kit: any, hull: any, props: any)
	kit:group("PlankA", { role = "main", material = M.Wood, smooth = 28 })
	kit:group("PlankB", { role = "main", material = M.Wood, shade = 0.06, smooth = 28 })
	kit:group("Tar", { role = "tar", material = M.Wood, smooth = 28 })
	kit:group("Rail", { role = "varnish", material = M.Wood })
	kit:group("Strake", { role = "trim", material = M.Metal })
	kit:group("Stem", { role = "varnish", material = M.Wood, shade = -0.35 })
	kit:group("DeckA", { role = "deck", material = M.Wood })
	kit:group("DeckB", { role = "deck", material = M.Wood, shade = -0.1 })
	kit:group("DeckEdge", { role = "varnish", material = M.Wood, shade = -0.2 })
	kit:group("Frame", { role = "main", material = M.Wood, shade = 0.12 })
	kit:group("Gilt", { role = "trim", material = M.Metal })
	kit:group("Iron", { role = "iron", material = M.Metal })
	kit:group("Panel", { role = "varnish", material = M.Wood, shade = -0.15 })
	kit:group("Mast", { role = "varnish", material = M.Wood, shade = 0.1 })
	kit:group("Sail", { role = "canvas", material = M.Fabric })
	kit:group("Rope", { role = "rope", material = M.Fabric, shade = -0.4 })
	kit:group("Port", { role = "glow", material = M.Glass })
	kit:group("Glass", { role = "glass", material = M.Glass, transparency = 0.7 })
	kit:group("Flame", { role = "glow", material = M.Neon })
	kit:group("Dial", { role = "glass", material = M.Glass })
	local form = hull(kit, {
		width = 16,
		length = 30,
		bow = 11,
		planks = 5,
		lap = 0.08,
		rail = 1.5,
		bowRise = 3.4,
		sternRise = 1.3,
		rake = 4.4,
		keel = -2.3,
		stern = 0.88,
		full = 0.24,
		belly = 0.37,
		point = 1.9,
		bands = { "Tar" },
		strake = 0.93,
		strakeWidth = 0.22,
		railWidth = 0.8,
		railHeight = 0.24,
		post = 1.6,
		board = 0.8,
		frames = 10,
	})
	local deck = 1.3
	for _, side in { -1, 1 } do
		-- Gilded moulding, iron bands with rivets, portholes.
		local low = {}
		for _, t in form.ts do
			table.insert(low, form.at(t, 0.72, side, 0.07))
		end
		kit:sweep("Gilt", low, 0.16, 0.2)
		for i, t in { 0.04, 0.22, 0.4, 0.58, 0.74, 0.88 } do
			local band = {}
			for _, s in { 0.45, 0.63, 0.8, 0.97 } do
				table.insert(band, form.at(t, s, side, 0.06))
			end
			kit:sweep("Iron", band, 0.42, 0.12)
			for _, s in { 0.56, 0.8 } do
				kit:box(
					"Iron",
					v(0.16, 0.16, 0.16),
					CFrame.new(form.at(t, s, side, 0.12)) * CFrame.Angles(0.8, 0, 0.8)
				)
			end
			if i < 6 then
				local p = form.at(t + 0.09, 0.83, side)
				local n = form.at(t + 0.09, 0.83, side, 1) - p
				local along = (form.at(t + 0.1, 0.83, side) - form.at(t + 0.08, 0.83, side)).Unit
				local out = along:Cross(Vector3.yAxis).Unit
				out = if out:Dot(n) < 0 then -out else out
				kit:rod("Gilt", p - out * 0.1, p + out * 0.18, 0.78)
				kit:rod("Port", p, p + out * 0.2, 0.52)
			end
		end
		-- Curved bow ornament.
		local curl = {}
		for _, t in { 0.8, 0.86, 0.91, 0.95, 0.985 } do
			table.insert(curl, form.at(t, 0.86 + (t - 0.8) * 0.5, side, 0.1))
		end
		kit:sweep("Gilt", curl, 0.2, 0.3)
	end
	-- The stem ends in a gilded scroll that curls back over the bow.
	local tip = form.at(1, 1, 0)
	local head = tip + v(0, 1.35, -0.75)
	local scroll = { tip + v(0, 0.3, -0.1) }
	for i = 0, 13 do
		local a = math.rad(-125) - i / 13 * math.rad(520)
		local r = 0.85 * (1 - i / 17)
		table.insert(scroll, head + v(0, 0.75 + math.sin(a) * r, 0.5 + math.cos(a) * r))
	end
	kit:sweep("Gilt", scroll, 0.36, 0.22)

	-- Helm under a canopy of brass and glass.
	local x, front, back = 3.4, -2.3, 5
	local eave = deck + 7
	for _, side in { -1, 1 } do
		for _, z in { front, back } do
			kit:lathe("Panel", CFrame.new(side * x, deck, z) * CFrame.Angles(math.pi / 2, 0, 0), {
				{ 0, 0.62 },
				{ 0.3, 0.62 },
				{ 0.32, 0.36 },
				{ 1.4, 0.44 },
				{ 6.4, 0.34 },
			}, 1)
			for _, y in { 0.4, 2.7, 6.4 } do
				kit:rod("Gilt", v(side * x, deck + y, z), v(side * x, deck + y + 0.22, z), 0.56)
			end
		end
		kit:box(
			"Panel",
			v(0.34, 0.42, back - front + 1),
			CFrame.new(side * x, eave - 0.1, (front + back) / 2)
		)
		kit:box(
			"Gilt",
			v(0.4, 0.12, back - front + 1.1),
			CFrame.new(side * x, eave + 0.16, (front + back) / 2)
		)
		kit:box("Panel", v(0.2, 2.4, 2.2), CFrame.new(side * x, deck + 1.2, front + 1.2))
		kit:box("Gilt", v(0.34, 0.14, 2.4), CFrame.new(side * x, deck + 2.46, front + 1.2))
	end
	kit:box("Panel", v(x * 2, 2.4, 0.22), CFrame.new(0, deck + 1.2, front))
	kit:box("Gilt", v(x * 2 + 0.2, 0.14, 0.4), CFrame.new(0, deck + 2.46, front))
	for _, sx in { -2.05, 0, 2.05 } do
		kit:box("Gilt", v(1.5, 1.5, 0.06), CFrame.new(sx, deck + 1.25, front - 0.11))
		kit:box("Panel", v(1.34, 1.34, 0.1), CFrame.new(sx, deck + 1.25, front - 0.12))
	end
	-- Barrel vault: five ribs with glass between them.
	local function vault(a: number, z: number): Vector3
		return v(-math.cos(a) * (x + 0.05), eave + 0.2 + math.sin(a) * 1.5, z)
	end
	for r = 0, 3 do
		local z = front - 0.4 + (back - front + 0.8) * r / 3
		local rib = {}
		for i = 0, 8 do
			table.insert(rib, vault(i / 8 * math.pi, z))
		end
		kit:sweep("Gilt", rib, 0.18, 0.2)
	end
	for i = 0, 7 do
		local a, b = i / 8 * math.pi, (i + 1) / 8 * math.pi
		local z0, z1 = front - 0.4, back + 0.4
		local p, q = (vault(a, 0) + vault(b, 0)) / 2, (vault(b, 0) - vault(a, 0))
		kit:box(
			"Glass",
			v(q.Magnitude, 0.06, z1 - z0),
			CFrame.fromMatrix(p + v(0, 0, (z0 + z1) / 2), q.Unit, v(0, 0, 1):Cross(q.Unit))
		)
	end
	for _, a in { 0.25, 0.5, 0.75 } do
		kit:rod("Gilt", vault(a * math.pi, front - 0.4), vault(a * math.pi, back + 0.4), 0.13)
	end

	props.stand(kit, -0.6, deck, "Panel", "Gilt", "Dial", 2.2)
	props.wheel(
		kit,
		CFrame.new(0, deck + 2.25, 0.05) * CFrame.Angles(math.rad(-10), 0, 0),
		2.6,
		"Mast",
		"Gilt"
	)

	-- Mast before the helm, stepped in an iron collar, with a yard and a furled sail.
	local mz, height = -3.6, 17
	kit:lathe("Mast", CFrame.new(0, deck, mz) * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, 0.85 },
		{ 1, 0.8 },
		{ 11, 0.62 },
		{ height, 0.34 },
	}, 2)
	for _, y in { 0, 3.2, 8.6, 12.4 } do
		kit:rod("Iron", v(0, deck + y, mz), v(0, deck + y + 0.35, mz), 0.98 - y * 0.014)
	end
	kit:lathe("Gilt", CFrame.new(0, deck + height, mz) * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, 0.55 },
		{ 0.2, 0.3 },
		{ 0.45, 0.6 },
		{ 0.8, 0.5 },
		{ 1.3, 0.06 },
	}, 3)
	local yard = deck + 12.2
	kit:lathe("Mast", CFrame.new(-6.4, yard, mz - 0.55) * CFrame.Angles(0, -math.pi / 2, 0), {
		{ 0, 0.2 },
		{ 5, 0.42 },
		{ 7.8, 0.42 },
		{ 12.8, 0.2 },
	}, 3)
	for i = 0, 15 do
		local sx = -5.6 + i * 0.7
		local fat = 0.85 + 0.16 * math.sin(i * 2.1) - math.abs(i - 7.5) * 0.045
		kit:rod(
			"Sail",
			v(sx, yard - 0.42 - 0.05 * math.sin(i * 1.3), mz - 0.6),
			v(sx + 0.72, yard - 0.42 - 0.05 * math.sin(i * 1.3 + 1.3), mz - 0.6),
			fat
		)
		if i % 3 == 1 then
			kit:sweep(
				"Rope",
				props.ring(CFrame.new(sx, yard - 0.3, mz - 0.58) * CFrame.Angles(0, math.pi / 2, 0), 0.52, 10),
				0.09
			)
		end
	end
	-- Stays and shrouds with ratlines.
	local masthead = v(0, deck + 15.6, mz)
	kit:rod("Rope", masthead, tip + v(0, 0.5, 0.4), 0.1)
	for _, side in { -1, 1 } do
		kit:rod("Rope", masthead, v(side * 6.6, deck + 2.6, 14.4), 0.1)
		local feet = { form.at(0.5, 1, side), form.at(0.555, 1, side), form.at(0.61, 1, side) }
		local top = v(side * 0.25, deck + 12.6, mz)
		for _, foot in feet do
			kit:rod("Rope", foot + v(-side * 0.1, 0, 0), top, 0.11)
			kit:box("Iron", v(0.16, 0.7, 0.16), CFrame.new(foot + v(-side * 0.1, 0.25, 0)))
		end
		for i = 1, 7 do
			local k = i / 9
			-- just outside the shrouds: pieces that cross cost many triangles
			local out = v(side * 0.1, 0, 0)
			kit:rod("Rope", feet[1]:Lerp(top, k) + out, feet[3]:Lerp(top, k) + out, 0.07)
		end
		props.cleat(kit, CFrame.new(side * 5.4, form.top(0) + 0.2, 14.8), "Gilt")
		-- Stern lamp posts.
		kit:lathe(
			"Gilt",
			CFrame.new(side * 6.6, form.top(0) + 0.1, 14.5) * CFrame.Angles(math.pi / 2, 0, 0),
			{
				{ 0, 0.5 },
				{ 0.2, 0.24 },
				{ 1.1, 0.2 },
				{ 1.3, 0.5 },
				{ 1.4, 0.7 },
			},
			1
		)
	end
	kit:rod("Gilt", v(0, eave + 1.6, -1), v(0, eave + 0.6, -1), 0.1)
	props.lantern(kit, v(0, eave - 0.9, -1), 1.6, "Gilt", "Glass", "Flame")
	for _, side in { -1, 1 } do
		props.lantern(kit, v(side * 6.6, form.top(0) + 1.5, 14.5), 2.1, "Gilt", "Glass", "Flame")
	end
	-- Low chests by the rail, a capstan on the foredeck.
	for _, side in { -1, 1 } do
		local at = CFrame.new(side * 6, deck, 3.4)
		kit:box("Panel", v(1.5, 1.2, 2.6), at * CFrame.new(0, 0.6, 0))
		kit:rod("Panel", at * v(0, 1.2, -1.3), at * v(0, 1.2, 1.3), 1.48)
		for _, z in { -0.95, 0.95 } do
			kit:box("Gilt", v(1.56, 1.2, 0.2), at * CFrame.new(0, 0.6, z))
			kit:rod("Gilt", at * v(0, 1.2, z - 0.1), at * v(0, 1.2, z + 0.1), 1.56)
		end
		kit:box("Gilt", v(0.1, 0.4, 0.4), at * CFrame.new(-side * 0.78, 1.1, 0))
	end
	kit:lathe("Panel", CFrame.new(0, deck, -9.6) * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, 1.7 },
		{ 0.25, 1.7 },
		{ 0.26, 0.95 },
		{ 1.3, 0.8 },
		{ 1.8, 1.05 },
	}, 3)
	kit:rod("Gilt", v(0, deck + 1.8, -9.6), v(0, deck + 2.1, -9.6), 1.35)
	props.coil(kit, v(-2.6, deck, -8.4), 1.7, "Rope")
	props.anchor(
		kit,
		CFrame.new(2.9, deck + 0.4, -8.7) * CFrame.Angles(math.rad(-14), math.rad(-50), 0),
		3,
		"Iron"
	)
end
