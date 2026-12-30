-- Dark islands split open by giant crystals under an aurora, with the geode cathedral (parts/AbyssDeep) below.
local AbyssDeep = require(script.Parent.Parent.parts.AbyssDeep)
local AbyssSurface = require(script.Parent.Parent.parts.AbyssSurface)
local WorldKit = require(script.Parent.Parent.WorldKit)

return {
	build = function(folder, center: Vector3, deepCenter: Vector3)
		AbyssSurface.build(WorldKit.folder("Surface", folder), center)
		AbyssDeep.build(WorldKit.folder("Deep", folder), deepCenter)
	end,
}
