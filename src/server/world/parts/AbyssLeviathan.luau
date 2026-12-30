-- The landmark of the deep: the fossil of an ancient leviathan, half swallowed by one colossal clear crystal.
local AbyssKit = require(script.Parent.AbyssKit)

local AbyssLeviathan = {}

-- Spine from the neck to the tip of the tail, relative to the middle of the lake.
local SPINE = {
	Vector3.new(-50, 33, -80),
	Vector3.new(-38, 46, -96),
	Vector3.new(-14, 57, -108),
	Vector3.new(18, 57, -112),
	Vector3.new(48, 44, -110),
	Vector3.new(74, 22, -100),
	Vector3.new(94, 2, -84),
	Vector3.new(104, -9, -66),
	Vector3.new(100, 3, -48),
	Vector3.new(88, 20, -40),
}
local LAST = #SPINE - 0.001

local function along(t: number): Vector3
	local index = math.clamp(math.floor(t), 1, #SPINE - 1)
	local f = t - index
	local a = SPINE[math.max(index - 1, 1)]
	local b, c = SPINE[index], SPINE[index + 1]
	local d = SPINE[math.min(index + 2, #SPINE)]
	return 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ^ 3)
end

-- Bone size along the spine: slim neck, broad chest, thin tail.
local function girth(t: number): number
	local chest = math.exp(-((t - 3.6) / 2.1) ^ 2)
	return math.max(0.62 + 0.95 * chest - math.max(t - 6, 0) * 0.13, 0.26)
end

-- Calls place(name, frame, scale) for every bone.
local function skeleton(origin: Vector3, place: (string, CFrame, number) -> ())
	local t, count = 1, 0
	while t < #SPINE do
		local at, ahead = along(t), along(math.min(t + 0.08, LAST))
		local size = girth(t)
		-- front (-Z of the bone) points to the head
		local frame = CFrame.lookAt(origin + at, origin + at * 2 - ahead)
		count += 1
		local settle =
			CFrame.Angles(math.sin(count * 1.7) * 0.05, math.sin(count * 2.9) * 0.05, math.sin(count) * 0.07)
		place("Vertebra", frame * settle, size)
		if t > 1.9 and t < 5.6 and count % 2 == 0 then
			local long = size * (0.62 + 0.42 * math.sin(math.pi * (t - 1.5) / 4.6))
			for _, side in { 0, math.pi } do
				local sway = CFrame.Angles(math.sin(count + side) * 0.06, side, 0)
				if not (count % 14 == 0 and side == 0) then -- a rib that broke off long ago
					place("Rib", frame * CFrame.new(0, -size, 0) * sway * CFrame.new(size * 3, 0, 0), long)
				end
			end
		end
		local walked = 0
		while walked < size * 6.3 and t < #SPINE do
			local from = along(t)
			t += 0.02
			walked += (along(math.min(t, LAST)) - from).Magnitude
		end
	end
	local neck = origin + SPINE[1]
	local gaze = CFrame.lookAt(neck, neck + Vector3.new(-0.62, -0.3, 0.86))
	place("Skull", gaze * CFrame.new(0, -1, -18) * CFrame.Angles(0, 0, 0.1), 1.3)
end

function AbyssLeviathan.build(folder, origin: Vector3)
	skeleton(origin, function(name, frame, scale)
		AbyssKit.bone(folder, name, frame, scale)
		-- Terrain water only mirrors the sky, so the still lake gets its reflection as a copy under the surface.
		if frame.Position.Y > origin.Y + 6 then
			local image = AbyssKit.bone(folder, name, AbyssKit.reflect(frame, origin.Y), scale)
			image.CastShadow = false
			image.Material = Enum.Material.Neon -- no light reaches it down there
			image.Color = Color3.fromRGB(104, 94, 100)
		end
	end)
	-- the great crystal around the ribs
	local block = CFrame.new(origin + Vector3.new(20, -40, -118)) * CFrame.Angles(0.02, 0.3, -0.06)
	local clear = { scale = 6.4, stretch = 0.49, tone = "quartz", clear = 0.66, hollow = true }
	AbyssKit.crystal(folder, "Point", block, clear)
end

return AbyssLeviathan
