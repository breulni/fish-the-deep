-- A boat trail as a flat picture: particles do not show in a viewport.
local Kit = require(script.Parent.Parent.Kit)

local WakeArt = {}

local FOAM = { Color3.fromRGB(222, 234, 238), Color3.fromRGB(150, 176, 190), Color3.fromRGB(240, 248, 250) }
local SPECKS = {
	{ 0.24, 0.36, 7 },
	{ 0.38, 0.7, 5 },
	{ 0.5, 0.3, 6 },
	{ 0.62, 0.66, 8 },
	{ 0.72, 0.42, 5 },
	{ 0.84, 0.72, 4 },
}

-- skin nil is plain foam. Fills the parent.
function WakeArt.new(parent: Instance, skin: any): Frame
	local colors = if skin then skin.colors else FOAM
	local holder = Kit.make("Frame", {
		Name = "WakeArt",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = parent,
	})
	local first, last = colors[1], colors[2]
	local color = ColorSequence.new(first, last)
	if skin and skin.cycle then
		local points, list = {}, skin.cycle.main
		for i, item in list do
			points[i] = ColorSequenceKeypoint.new((i - 1) / (#list - 1), item)
		end
		color = ColorSequence.new(points)
	end
	-- Two arms that open behind the boat, and light water between them.
	for _, arm in { { -11, 0.16, 0 }, { 11, 0.16, 0 }, { 0, 0.3, 0.6 } } do
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5 + arm[1] * 0.012),
			Size = UDim2.fromScale(0.84, arm[2]),
			Rotation = arm[1],
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = holder,
		}, {
			Kit.corner(20),
			Kit.make("UIGradient", {
				Color = color,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.05 + arm[3] * 0.9),
					NumberSequenceKeypoint.new(0.5, 0.3 + arm[3] * 0.8),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	for _, speck in SPECKS do
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(speck[1], speck[2]),
			Size = UDim2.fromOffset(speck[3], speck[3]),
			BackgroundColor3 = colors[3],
			BackgroundTransparency = 0.15,
			Parent = holder,
		}, { Kit.corner(4) })
	end
	return holder
end

return WakeArt
