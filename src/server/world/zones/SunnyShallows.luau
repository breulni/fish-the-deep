-- Placeholder pier; the real zone replaces this.
local WorldKit = require(script.Parent.Parent.WorldKit)
return {
	build = function(folder, center)
		WorldKit.part({
			Size = Vector3.new(40, 2, 60),
			CFrame = CFrame.new(center + Vector3.new(0, 2, 40)),
			Color = Color3.fromRGB(170, 120, 80),
			Parent = folder,
		})
		WorldKit.arrival(CFrame.new(center + Vector3.new(0, 3.5, 30)), folder)
		local stall = WorldKit.part({
			Size = Vector3.new(4, 4, 4),
			CFrame = CFrame.new(center + Vector3.new(14, 5, 30)),
			Color = Color3.fromRGB(255, 120, 80),
			Parent = folder,
		})
		WorldKit.tag(stall, "Market")
	end,
}
