-- Small button that opens Roblox's own window to invite friends to this server. Hidden where Roblox does not
-- allow this player to send invites.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local Kit = require(script.Parent.Kit)
local Rail = require(script.Parent.Rail)
local Store = require(script.Parent.Parent.Store)

local Invite = {}

function Invite.start()
	local root, gui = Kit.screen("Invite", 6)
	local button = Rail.button(root, 8, "Invite", "invite", "Invite", function()
		local ok = pcall(function()
			SocialService:PromptGameInvite(Players.LocalPlayer)
		end)
		if not ok then
			Store.toast("Invites are not available right now.", "bad")
		end
	end)
	button.Visible = false
	Rail.hideInFight(gui)
	task.spawn(function()
		local ok, allowed = pcall(function()
			return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
		end)
		button.Visible = ok and allowed == true
	end)
end

return Invite
