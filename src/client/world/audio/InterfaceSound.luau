-- Dry little sounds of the screens: buttons, pages, money, quests, refusals. Screens never have to ask for them.
local Players = game:GetService("Players")
local Client = script.Parent.Parent.Parent
local FishingSound = require(script.Parent.FishingSound)
local Mixer = require(script.Parent.Mixer)
local Store = require(Client.Store)
local Voices = require(script.Parent.Voices)

local InterfaceSound = {}

local function hook(object: Instance)
	if not object:IsA("GuiButton") or object.Name == "Backdrop" then
		return
	end
	object.Activated:Connect(function()
		if object.Name == "SoundToggle" then
			Voices.shot("toggle")
		elseif object:FindFirstAncestor("Book") then
			Voices.shot("page")
		else
			Voices.shot("click")
		end
	end)
end

-- Quests that are ready to claim. A set of ids, so a new quest in the same place counts again.
local function finished(profile: any): { [any]: boolean }
	local done = {}
	local view = profile.questsView
	local list = if type(view) == "table" then table.clone(view.hunts or {}) else {}
	if type(view) == "table" and view.story then
		table.insert(list, view.story)
	end
	for _, quest in list do
		if type(quest) == "table" and quest.done and quest.id then
			done[quest.id] = true
		end
	end
	local daily = profile.dailyQuestView
	if type(daily) == "table" and daily.done then
		done.daily = true
	end
	return done
end

function InterfaceSound.start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.DescendantAdded:Connect(hook)
	for _, object in gui:GetDescendants() do
		hook(object)
	end

	local before
	Store.observe("profile", function(profile)
		if not profile then
			return
		end
		local now = { level = profile.level, coins = profile.coins, done = finished(profile) }
		if before then
			if now.level > before.level then
				Mixer.duck("level", 0.2, 0.7, 5)
				FishingSound.motif("levelUp", 0.2)
			end
			for id in now.done do
				if not before.done[id] then
					FishingSound.motif("questDone", 0.2)
					break
				end
			end
			if now.coins > before.coins then
				Voices.shot("coins")
			elseif now.coins < before.coins then
				Voices.shot("purchase")
			end
		end
		before = now
	end)
	Store.on("screen", function(name)
		if name == "Book" then
			Voices.shot("page")
		end
	end)
	Store.on("toast", function(toast)
		if toast and toast.kind == "bad" then
			Voices.shot("error")
		elseif toast and toast.kind == "good" then
			Voices.shot("good")
		end
	end)
end

return InterfaceSound
