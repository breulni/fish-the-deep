-- Gives earned skins as soon as a save shows they are earned, and lets players change what they wear.
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Server.Bus)
local Net = require(Server.Net)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)
local Skins = require(Shared.config.Skins)
local Wardrobe = require(Server.logic.Wardrobe)

local SkinService = {}

local WHERE = "Wear it in Shop, Skins."

local function collect(player: Player, data)
	local new = Wardrobe.collect(data)
	if #new == 0 then
		return
	end
	-- An older save can earn a lot at once: one message is enough.
	local text = if #new == 1
		then `New {Skins.defs[new[1]].kind} skin: {Skins.defs[new[1]].name}! {WHERE}`
		else `You earned {#new} new skins! Wear them in Shop, Skins.`
	Net.push(player, "toast", { text = text, kind = "good" })
end

local function wear(player: Player, payload): (boolean, any)
	local data = Profiles.get(player)
	if not data then
		return false, "Still loading, one moment."
	end
	local ok, message = Wardrobe.wear(data, payload.kind, payload.id)
	if ok then
		Profiles.changed(player)
		Bus.fire("skin", player, { kind = payload.kind, id = payload.id })
	end
	return ok, message
end

function SkinService.start()
	Profiles.beforePush(collect)
	Router.on("equipSkin", wear)
end

return SkinService
