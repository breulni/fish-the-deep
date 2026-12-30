-- Small button that opens Roblox's own window to invite friends to this server. Hidden where Roblox does not
-- allow this player to send invites.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local Kit = require(script.Parent.Kit)
local Store = require(script.Parent.Parent.Store)

local Invite = {}

function Invite.start()
	local root = Kit.screen("Invite", 6)
	local button = Kit.button({
		Name = "Invite",
		Text = "Invite",
		TextSize = 22,
		Color = Kit.colors.green,
		Size = UDim2.fromOffset(92, 62),
		Position = UDim2.fromOffset(252, 78),
		Visible = false,
		Parent = root,
	}, function()
		local ok = pcall(function()
			SocialService:PromptGameInvite(Players.LocalPlayer)
		end)
		if not ok then
			Store.toast("Invites are not available right now.", "bad")
		end
	end)
	task.spawn(function()
		local ok, allowed = pcall(function()
			return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
		end)
		button.Visible = ok and allowed == true
	end)
end

return Invite
