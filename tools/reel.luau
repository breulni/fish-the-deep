-- Prints how often an average player lands each rarity: lune run tools/reel
local Loader = require("./loader")
local env = Loader.new(".")
_G.VERBOSE_REEL = true
local expect = setmetatable({}, {
	__index = function()
		return function() end
	end,
})
env.require(env.tests.ReelSim_Test)({
	expect = expect,
	test = function(name, fn)
		if string.find(name, "harder") then
			fn()
		end
	end,
})
