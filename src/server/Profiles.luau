-- Loads and saves players through ProfileStore, which locks each profile to one server session.
-- Nothing else in the game touches the player data store.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local FishMath = require(Shared.FishMath)
local Levels = require(Shared.Levels)
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.logic.PlayerData)
local ProfileStore = require(script.Parent.lib.ProfileStore)

local Profiles = {}

export type Flags = { doubleSell: boolean, vip: boolean, randomItemsRestricted: boolean }

local store = ProfileStore.New("PlayerData_v1", PlayerData.template())
local sessions = {} -- [player] = { profile, flags }
local dirty = {}
local views = {} -- [key] = fn(data, flags, player)

-- Returns data, flags or nil when the profile is not loaded (or no longer ours).
function Profiles.get(player: Player): (any, Flags)
	local session = sessions[player]
	if session and session.profile:IsActive() then
		return session.profile.Data, session.flags
	end
	return nil, nil :: any
end

-- Call after every change to a player's data. Several changes in one frame become one push.
function Profiles.changed(player: Player)
	dirty[player] = true
end

-- Adds a computed field to what the client sees, for example the current quest.
function Profiles.addView(key: string, fn: (any, Flags, Player) -> any)
	views[key] = fn
end

function Profiles.view(player: Player)
	local data, flags = Profiles.get(player)
	if not data then
		return nil
	end
	local view = table.clone(data)
	view.receipts = nil
	view.flags = flags
	view.xpNeed = Levels.need(data.level)
	view.bagSize = FishMath.bagSize(data)
	for key, fn in views do
		local ok, value = pcall(fn, data, flags, player)
		if ok then
			view[key] = value
		else
			warn("[Profiles] view", key, "failed:", value)
		end
	end
	return view
end

function Profiles.flush()
	for player in dirty do
		dirty[player] = nil
		local view = Profiles.view(player)
		if view then
			-- Other players see these through CastView and Titles.
			player:SetAttribute("Rod", view.rod)
			player:SetAttribute("RodSkin", view.rodSkin)
			player:SetAttribute("Title", view.title)
			Net.push(player, "profile", view)
		end
	end
end

function Profiles.load(player: Player): boolean
	local started = os.clock()
	local profile = store:StartSessionAsync("User_" .. player.UserId, {
		-- Taking over a session from another server takes about 40 seconds; past 90 the data stores are down.
		Cancel = function()
			return player.Parent ~= Players or os.clock() - started > 90
		end,
	})
	if not profile then
		if player.Parent == Players then
			player:Kick("Your save could not be loaded. Please rejoin, your progress is safe.")
		end
		return false
	end
	if player.UserId > 0 then
		profile:AddUserId(player.UserId)
	end
	profile:Reconcile()
	PlayerData.sanitize(profile.Data)
	profile.OnSessionEnd:Connect(function()
		sessions[player] = nil
		if player.Parent == Players then
			player:Kick("Your save was opened on another server. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return false
	end
	-- Restricted until PolicyService says otherwise.
	local flags = { doubleSell = false, vip = false, randomItemsRestricted = true }
	sessions[player] = { profile = profile, flags = flags }
	return true
end

function Profiles.unload(player: Player)
	local session = sessions[player]
	dirty[player] = nil
	if session then
		session.profile:EndSession()
	end
end

-- Changes the save through apply and waits until that change is really stored. For Robux receipts: answering
-- "granted" before the save would lose the purchase if the server crashed.
function Profiles.saveReceipt(player: Player, receiptId: string, apply: (any) -> ()): boolean
	local session = sessions[player]
	if not session or not session.profile:IsActive() then
		return false
	end
	local profile = session.profile
	if not table.find(profile.Data.receipts, receiptId) then
		apply(profile.Data)
		table.insert(profile.Data.receipts, receiptId)
		while #profile.Data.receipts > 100 do
			table.remove(profile.Data.receipts, 1)
		end
		Profiles.changed(player)
	end
	while profile:IsActive() do
		local last = profile.LastSavedData
		if last and last.receipts and table.find(last.receipts, receiptId) then
			return true
		end
		profile:Save()
		if profile.LastSavedData == last then
			profile.OnAfterSave:Wait()
		end
		last = profile.LastSavedData
		if last and last.receipts and table.find(last.receipts, receiptId) then
			return true
		end
		task.wait(10)
	end
	return false
end

return Profiles
