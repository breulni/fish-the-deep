-- One small button that cycles all sound, no music, silence. Takes a slot in the strip at the left edge.
local Client = script.Parent.Parent
local Kit = require(script.Parent.Kit)
local Rail = require(script.Parent.Rail)
local Sound = require(Client.world.Sound)

local SoundToggle = {}

local LOOKS = {
	all = { text = "Sound", icon = "sound", after = "noMusic" },
	noMusic = { text = "No music", icon = "music", after = "off" },
	off = { text = "Muted", icon = "mute", after = "all" },
}

function SoundToggle.start()
	local root, gui = Kit.screen("SoundToggle", 6)
	local show
	_, show = Rail.button(root, 7, "SoundToggle", LOOKS.all.icon, LOOKS.all.text, function()
		local after = LOOKS[Sound.mode()].after
		Sound.setMode(after)
		show(LOOKS[after].icon, LOOKS[after].text)
	end)
	Rail.hideInFight(gui)
end

return SoundToggle
