-- The island, its village and the islets around the pier.
local Props = require(script.Parent.ShallowsProps)
local WorldKit = require(script.Parent.Parent.WorldKit)

local Land = {}

local DECK = 3
local SAND = Color3.fromRGB(250, 218, 150)
local DARK = Color3.fromRGB(96, 62, 46)
local WHITE = Color3.fromRGB(250, 250, 245)

local folder: Instance
local center: Vector3

local function at(x: number, y: number, z: number): Vector3
	return center + Vector3.new(x, y, z)
end

local function facing(x: number, z: number, towardX: number, towardZ: number): CFrame
	return CFrame.lookAt(at(x, DECK, z), at(towardX, DECK, towardZ))
end

local function disc(x: number, z: number, radius: number, top: number, color: Color3, bottom: number?)
	local low = bottom or -8
	Props.pole(folder, CFrame.new(at(x, (top + low) / 2, z)), top - low, radius * 2, color, true).Material =
		Enum.Material.Sand
end

local function island()
	-- x, z, radius; stacked rings make a low poly beach that swimmers can walk up
	local lobes = { { 0, 158, 58 }, { -48, 152, 36 }, { 48, 172, 36 }, { 0, 200, 44 } }
	local rings = {
		{ 0, DECK - 0.1, SAND },
		{ 4, 2.1, Color3.fromRGB(246, 210, 140) },
		{ 8, 1.3, Color3.fromRGB(240, 200, 128) },
		{ 12, 0.5, Color3.fromRGB(226, 184, 116) },
		{ 16, -0.6, Color3.fromRGB(214, 186, 128) },
		{ 28, -4.5, Color3.fromRGB(190, 205, 160) },
	}
	for index, lobe in lobes do
		for _, ring in rings do
			disc(lobe[1], lobe[2], lobe[3] + ring[1], ring[2] - index * 0.02, ring[3])
		end
	end
	for _, patch in { { 0, 192, 30 }, { -46, 160, 24 }, { 46, 180, 24 } } do
		Props.pole(
			folder,
			CFrame.new(at(patch[1], DECK - 0.2, patch[2])),
			0.3 + patch[3] / 500,
			patch[3] * 2,
			Color3.fromRGB(112, 200, 84)
		).Material =
			Enum.Material.Grass
	end
	for index = 0, 11 do
		local stone = CFrame.new(at(math.sin(index * 1.7) * 1.2, DECK - 0.1, 108 + index * 5.4))
		Props.pole(folder, stone, 0.2, 4.6, Color3.fromRGB(214, 172, 120))
	end
end

local function lighthouse()
	local base = at(-6, DECK, 222)
	disc(-6, 222, 14, DECK + 1.6, Color3.fromRGB(160, 160, 168))
	for index = 1, 6 do
		local color = if index % 2 == 0 then WHITE else Color3.fromRGB(230, 72, 66)
		Props.pole(folder, CFrame.new(base + Vector3.new(0, index * 7 - 2, 0)), 7, 14.5 - index, color, true)
	end
	Props.pole(folder, CFrame.new(base + Vector3.new(0, 44.6, 0)), 1, 11, DARK)
	local lamp =
		Props.pole(folder, CFrame.new(base + Vector3.new(0, 47.5, 0)), 5, 6, Color3.fromRGB(255, 224, 120))
	lamp.Material = Enum.Material.Neon
	WorldKit.light(lamp, Color3.fromRGB(255, 220, 130), 40, 1.5)
	for index, width in { 9, 6, 3 } do
		Props.pole(
			folder,
			CFrame.new(base + Vector3.new(0, 49.5 + index * 1.5, 0)),
			1.5,
			width,
			Color3.fromRGB(230, 72, 66)
		)
	end
end

local function village()
	local huts = {
		{ -50, 144, Color3.fromRGB(255, 208, 92), Color3.fromRGB(226, 78, 72) },
		{ -38, 184, Color3.fromRGB(120, 208, 220), Color3.fromRGB(240, 130, 60) },
		{ 50, 154, Color3.fromRGB(255, 150, 160), Color3.fromRGB(70, 120, 200) },
		{ 44, 192, Color3.fromRGB(160, 216, 130), Color3.fromRGB(180, 90, 190) },
		{ 20, 208, Color3.fromRGB(245, 240, 225), Color3.fromRGB(46, 160, 150) },
	}
	for _, hut in huts do
		Props.hut(folder, facing(hut[1], hut[2], 0, 130), hut[3], hut[4])
	end
	lighthouse()
	local palms = {
		{ -36, 108, 17, 1.2 },
		{ 37, 106, 15, -1.3 },
		{ -68, 130, 19, 2.2 },
		{ -76, 162, 14, 1.4 },
		{ 70, 146, 16, -2.1 },
		{ 74, 182, 19, -1.2 },
		{ -58, 188, 17, 2.8 },
		{ -22, 210, 15, 0.4 },
		{ 58, 208, 14, -0.5 },
		{ -14, 172, 16, 1.9 },
		{ 18, 176, 13, -1.8 },
		{ 34, 130, 12, -2.6 },
	}
	for _, palm in palms do
		Props.palm(folder, at(palm[1], DECK - 0.3, palm[2]), palm[3], palm[4])
	end
	for index = 1, 14 do
		local angle = index * 2.4
		local spot = at(math.cos(angle) * (18 + index % 9 * 3), DECK + 0.4, 190 + math.sin(angle) * 20)
		local colors = {
			Color3.fromRGB(255, 100, 140),
			Color3.fromRGB(255, 224, 80),
			WHITE,
			Color3.fromRGB(176, 120, 255),
		}
		Props.blob(folder, CFrame.new(spot), Vector3.new(1.4, 0.9, 1.4), colors[index % 4 + 1])
	end
	for _, spot in { { -62, 116 }, { 60, 122 }, { -80, 182 }, { 84, 196 }, { 24, 244 }, { -36, 238 } } do
		for index, size in { 7, 4 } do
			local offset = at(spot[1] + (index - 1) * 3.4, 1.4, spot[2] + (index % 2) * 2)
			Props.part(
				folder,
				CFrame.new(offset) * CFrame.Angles(index, index * 2, 0),
				Vector3.one * size * 0.8,
				Color3.fromRGB(150, 156, 170)
			)
		end
	end
	Props.barrel(folder, at(-31, DECK, 130))
	for _, side in { -1, 1 } do
		Props.lantern(folder, at(side * 8, DECK - 0.1, 106), true)
		Props.lantern(folder, at(side * 9, DECK - 0.1, 148), true)
	end
end

-- Islets, buoys and reef colours around the view from the pier.
local function water()
	for _, islet in { { -104, -6, 13, 1.6 }, { 86, -52, 11, -1.5 } } do
		disc(islet[1], islet[2], islet[3] + 9, -3, Color3.fromRGB(190, 205, 160), -12)
		disc(islet[1], islet[2], islet[3] + 3, 0.6, Color3.fromRGB(236, 196, 124))
		disc(islet[1], islet[2], islet[3], 1.8, SAND)
		Props.palm(folder, at(islet[1], 1.6, islet[2]), 13, islet[4])
		Props.palm(folder, at(islet[1] + 4, 1.6, islet[2] + 3), 9, islet[4] + 2.6)
	end
	for _, z in { 8, -56, -120, -184 } do
		for _, side in { -1, 1 } do
			local spot = at(side * 49, 0.6, z)
			Props.pole(folder, CFrame.new(spot), 2, 2.4, Color3.fromRGB(235, 72, 60))
			Props.pole(folder, CFrame.new(spot + Vector3.new(0, 1.4, 0)), 0.8, 1.8, WHITE)
		end
	end
	local reef =
		{ Color3.fromRGB(255, 110, 140), Color3.fromRGB(255, 170, 60), Color3.fromRGB(180, 110, 255) }
	for index = 1, 16 do
		local side = if index % 2 == 0 then 1 else -1
		local spot = at(side * (32 + index * 13 % 50), -4, 66 - index * 13 % 78)
		Props.blob(
			folder,
			CFrame.new(spot),
			Vector3.new(3.5, 2.6, 3.5) * (1 + index % 3 * 0.3),
			reef[index % 3 + 1]
		)
	end
end

function Land.build(zoneFolder: Instance, zoneCenter: Vector3)
	folder, center = zoneFolder, zoneCenter
	island()
	village()
	water()
end

return Land
