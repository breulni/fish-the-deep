-- Upright seahorses, looking ahead with a curled tail.
local V = Vector3.new
local rgb = Color3.fromRGB

local function horse(b: any, lid: Color3?)
	b.hull(V(0, -0.02, 0.02), V(0.27, 0.4, 0.3))
	b.ball(V(0, -0.02, 0.02), V(0.27, 0.4, 0.3), b.main)
	b.ball(V(0, -0.04, -0.05), V(0.22, 0.34, 0.2), b.second)
	b.ball(V(0, 0.17, 0.0), V(0.18, 0.24, 0.18), b.main)
	b.ball(V(0, 0.29, -0.05), V(0.27, 0.27, 0.3), b.main)
	b.rod(V(0, 0.25, -0.14), V(0, 0.22, -0.34), 0.085, b.main)
	b.disc(V(0, 0.22, -0.345), 0.11, 0.045, V(0, -0.15, -1), b.second)
	b.eyes(V(0.095, 0.32, -0.12), 0.15, V(0.8, 0.05, -0.6), lid)
	-- curling tail
	local path = {
		V(0, -0.2, 0.06),
		V(0, -0.32, 0.07),
		V(0, -0.41, 0.0),
		V(0, -0.41, -0.1),
		V(0, -0.33, -0.13),
		V(0, -0.29, -0.07),
	}
	for i, at in path do
		b.ball(at, 0.17 - i * 0.017, if i % 2 == 0 then b.second else b.main, { tail = true })
	end
end

local species = {}

-- crescent moon on its head and spring-loaded to jump for the real one
function species.MoonHopper(b)
	horse(b)
	local moon = rgb(255, 240, 150)
	local arc = { V(0, 0.56, 0.02), V(0, 0.53, -0.08), V(0, 0.45, -0.12), V(0, 0.4, -0.04) }
	for i = 1, #arc - 1 do
		b.rod(arc[i], arc[i + 1], if i == 2 then 0.065 else 0.045, moon, { neon = true })
	end
	b.tri(V(0, 0.08, 0.13), V(0, -0.14, 0.14), V(0, 0.02, 0.34), 0.03, b.second, { glow = true })
	for _, x in { 1, -1 } do
		-- bent hopping legs
		b.rod(V(x * 0.11, -0.13, 0.02), V(x * 0.2, -0.22, -0.13), 0.04, b.second)
		b.rod(V(x * 0.2, -0.22, -0.13), V(x * 0.18, -0.38, -0.04), 0.035, b.second)
		b.ball(V(x * 0.18, -0.38, -0.07), V(0.07, 0.05, 0.14), b.second)
	end
end

function species.FernDragonet(b)
	horse(b)
	local leaf = rgb(72, 150, 70)
	local function frond(base: Vector3, tip: Vector3, color: Color3)
		local along = tip - base
		local across = Vector3.new(0, -along.Z, along.Y).Unit * 0.065
		b.tri(base, base + along * 0.5 + across, tip, 0.028, color)
		b.tri(base, base + along * 0.5 - across, tip, 0.028, color)
	end
	frond(V(0, 0.4, -0.05), V(0, 0.54, 0.12), leaf)
	frond(V(0, 0.2, 0.08), V(0, 0.34, 0.33), b.second)
	frond(V(0, 0.02, 0.14), V(0, 0.07, 0.43), leaf)
	frond(V(0, -0.15, 0.11), V(0, -0.22, 0.36), b.second)
	for _, x in { 1, -1 } do
		-- opinionated eyebrows
		b.rod(V(x * 0.11, 0.42, -0.22), V(x * 0.19, 0.46, -0.08), 0.032, b.black)
	end
end

function species.StarfallSeahorse(b)
	horse(b)
	local star = b.second
	local function sparkle(at: Vector3, r: number)
		for _, turn in { 0, 60, 120 } do
			local d = V(0, math.cos(math.rad(turn)), math.sin(math.rad(turn))) * r
			b.rod(at - d, at + d, r * 0.34, star, { glow = true })
		end
	end
	sparkle(V(0, 0.49, -0.02), 0.1)
	-- freckles that used to be stars
	for _, spot in { V(0.13, 0.02, 0.05), V(0.11, -0.11, 0.08) } do
		for _, x in { 1, -1 } do
			b.ball(V(spot.X * x, spot.Y, spot.Z), 0.04, star, { glow = true })
		end
	end
	-- comet tail streaming off its back
	b.tri(V(0, 0.19, 0.08), V(0, 0.05, 0.14), V(0, 0.28, 0.46), 0.028, star, { glow = true, t = 0.15 })
	b.tri(V(0, 0.04, 0.15), V(0, -0.08, 0.14), V(0, 0.04, 0.4), 0.024, b.main, { t = 0.1 })
	b.ball(V(0, 0.3, 0.45), 0.07, star, { glow = true })
end

return function(b: any)
	species[b.id](b)
end
