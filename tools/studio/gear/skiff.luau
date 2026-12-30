-- Weathered fishing skiff: broad clinker planks, tar below the waterline, iron, rope and patches.
local M = Enum.Material

local function v(x, y, z)
	return Vector3.new(x, y, z)
end

return function(kit: any, hull: any, props: any)
	kit:group("PlankA", { role = "main", material = M.Wood, smooth = 25 })
	kit:group("PlankB", { role = "main", material = M.Wood, shade = -0.16, smooth = 25 })
	kit:group("Tar", { role = "tar", material = M.Wood, smooth = 25 })
	kit:group("Rail", { role = "trim", material = M.Wood })
	kit:group("Strake", { role = "trim", material = M.Wood, shade = -0.2 })
	kit:group("Stem", { role = "trim", material = M.Wood, shade = -0.3 })
	kit:group("DeckA", { role = "deck", material = M.Wood })
	kit:group("DeckB", { role = "deck", material = M.Wood, shade = -0.12 })
	kit:group("DeckEdge", { role = "deck", material = M.Wood, shade = -0.3 })
	kit:group("Frame", { role = "deck", material = M.Wood, shade = -0.35 })
	kit:group("Bench", { role = "deck", material = M.Wood, shade = -0.2 })
	kit:group("Iron", { role = "iron", material = M.CorrodedMetal })
	kit:group("Rope", { role = "rope", material = M.Fabric })
	kit:group("Canvas", { role = "canvas", material = M.Fabric, shade = -0.25 })
	kit:group("Glass", { role = "glass", material = M.Glass, transparency = 0.55 })
	kit:group("Flame", { role = "glow", material = M.Neon })
	local form = hull(kit, {
		width = 12,
		length = 24,
		bow = 7,
		planks = 5,
		lap = 0.17,
		rail = 1.15,
		bowRise = 1.7,
		sternRise = 0.25,
		rake = 2.6,
		keel = -1.7,
		stern = 0.9,
		full = 0.3,
		bands = { "Tar" },
		board = 0.95,
	})
	local deck = 1.3
	-- Repairs: odd boards nailed over the planks.
	for _, patch in { { 0.28, 0.8, 1, 1.9 }, { 0.62, 0.72, -1, 1.5 } } do
		local p, q =
			form.at(patch[1], patch[2], patch[3], 0.1), form.at(patch[1], patch[2] + 0.12, patch[3], 0.1)
		local up = (q - p).Unit
		local at = CFrame.fromMatrix((p + q) / 2, up:Cross(Vector3.zAxis).Unit, up)
			* CFrame.Angles(math.rad(4), 0, 0)
		kit:box("DeckB", v(0.12, 0.6, patch[4]), at)
		for _, z in { -0.4, 0.4 } do
			kit:rod("Iron", at * v(-0.1, 0, z * patch[4]), at * v(0.1, 0, z * patch[4]), 0.1)
		end
	end
	-- Steering stand and benches.
	props.stand(kit, -1.55, deck, "Bench", "Iron", "Glass", 1.2)
	props.wheel(kit, CFrame.new(0, deck + 2, -0.95) * CFrame.Angles(math.rad(-12), 0, 0), 2, "Stem", "Iron")
	props.bench(kit, CFrame.new(0, deck, 1.5), "Bench", "Canvas")
	props.bench(kit, CFrame.new(-3, deck, 6.5) * CFrame.Angles(0, math.pi / 2, 0), "Bench")
	props.bench(kit, CFrame.new(3, deck, 6.5) * CFrame.Angles(0, -math.pi / 2, 0), "Bench")
	props.bench(kit, CFrame.new(0, deck, -5), "Bench")
	-- Oars along the port side, resting on iron locks.
	props.oar(kit, v(-5.55, deck + 1.5, 9.4), v(-5.5, deck + 1.62, 0.4), "Rail")
	props.oar(kit, v(5.55, deck + 1.5, 9.8), v(5.5, deck + 1.62, 0.8), "Rail")
	for _, side in { -1, 1 } do
		for _, z in { 2.5, 8 } do
			kit:box("Iron", v(0.1, 0.5, 0.1), CFrame.new(side * 5.7, deck + 1.45, z))
			kit:box("Iron", v(0.4, 0.08, 0.12), CFrame.new(side * 5.55, deck + 1.36, z))
		end
		props.cleat(kit, CFrame.new(side * 4.3, deck + 1.55, 11.85), "Iron")
	end
	props.barrel(kit, CFrame.new(4.1, deck, -0.2), 2.2, "Bench", "Iron")
	props.coil(kit, v(-3.6, deck, -2.6), 1.7, "Rope")
	-- Rope over the bow with a small anchor, and a crooked lantern post.
	props.anchor(
		kit,
		CFrame.new(-2.1, deck + 0.35, -7.6) * CFrame.Angles(math.rad(-14), math.rad(52), math.rad(8)),
		2,
		"Iron"
	)
	kit:lathe(
		"Stem",
		CFrame.new(0, deck, -8.9) * CFrame.Angles(math.rad(86), 0, 0),
		{ { 0, 0.42 }, { 5.2, 0.26 } },
		3
	)
	kit:sweep(
		"Iron",
		{ v(0, deck + 5, -9.25), v(0, deck + 5.35, -9.6), v(0, deck + 5.35, -10.1), v(0, deck + 5.1, -10.35) },
		0.12
	)
	props.lantern(kit, v(0, deck + 3.65, -10.35), 1.5, "Iron", "Glass", "Flame")
	for i = 0, 2 do
		kit:sweep(
			"Rope",
			props.ring(
				CFrame.new(0, deck + 1.1 + i * 0.15, -8.98) * CFrame.Angles(math.pi / 2, 0, 0),
				0.24,
				8
			),
			0.13
		)
	end
end
