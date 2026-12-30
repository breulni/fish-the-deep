-- One small button that cycles all sound, no music, silence. Sits at the top, between the player's money and
-- the weather, away from the thumbstick.
local Client = script.Parent.Parent
local Kit = require(script.Parent.Kit)
local Sound = require(Client.world.Sound)

local SoundToggle = {}

local LOOKS = {
	all = { text = "Sound\nOn", color = Kit.colors.blue, after = "noMusic" },
	noMusic = { text = "Music\nOff", color = Kit.colors.purple, after = "off" },
	off = { text = "Sound\nOff", color = Kit.colors.gray, after = "all" },
}

function SoundToggle.start()
	local root = Kit.screen("SoundToggle", 6)
	local button: TextButton
	button = Kit.button({
		Name = "SoundToggle",
		Text = LOOKS.all.text,
		TextSize = 22,
		Color = LOOKS.all.color,
		Size = UDim2.fromOffset(88, 86),
		Position = UDim2.fromOffset(292, 8),
		Parent = root,
	}, function()
		local after = LOOKS[Sound.mode()].after
		Sound.setMode(after)
		Kit.setButton(button, LOOKS[after].text, LOOKS[after].color)
	end)
end

return SoundToggle
