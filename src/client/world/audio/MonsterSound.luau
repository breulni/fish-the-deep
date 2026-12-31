-- The music and the heartbeat of a fight with a sea monster. Roars, splashes and hits come from MonsterView.
local Client = script.Parent.Parent.Parent
local Mixer = require(script.Parent.Mixer)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sounds = require(Shared.config.Sounds)
local Store = require(Client.Store)
local Voices = require(script.Parent.Voices)

local MonsterSound = {}

local music
local allowed = true
local fighting = false

local function update()
	if music then
		music.set(if fighting and allowed then 1 else 0, if fighting then 1.2 else 2.5)
	end
end

-- Follows the sound button: false when the player wants no music.
function MonsterSound.setMusic(on: boolean)
	allowed = on
	update()
end

function MonsterSound.start()
	music = Voices.loop(Sounds.battle, "interface", 9)
	Store.on("monster", function(monster)
		fighting = monster ~= nil
		if fighting then
			Voices.shot("bite")
			Mixer.duck("monster", 0, 0.5)
		else
			Mixer.duck("monster", nil)
		end
		update()
	end)
	Store.on("monsterEnd", function(result)
		if result == "won" then
			Voices.shot("legendary")
		elseif result == "lost" then
			Voices.shot("gulp", { gain = 1.6, speed = 0.7 })
			Voices.shot("bellBubbles", { gain = 1.3 })
		end
	end)
end

return MonsterSound
