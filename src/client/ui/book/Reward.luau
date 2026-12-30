-- The reward of one book page, and the party after claiming it.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BookMath = require(Shared.BookMath)
local Format = require(Shared.Format)
local Zones = require(Shared.config.Zones)
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)

local Reward = {}

local function rewards(card: Instance, zoneId: string, top: number)
	local zone = Zones.defs[zoneId]
	local lines = {
		{ `{Format.commas(zone.pageReward)} coins`, Kit.colors.gold },
		{ `Title "{zone.title}"`, Kit.accents.sea },
		{ `{BookMath.PAGE_BAIT} Radiant Bait`, Kit.colors.white },
	}
	for i, line in lines do
		Kit.title({
			Text = line[1],
			TextColor3 = line[2],
			TextSize = 32,
			Position = UDim2.fromOffset(0, top + (i - 1) * 46),
			Size = UDim2.new(1, 0, 0, 44),
			Parent = card,
		})
	end
end

function Reward.build(content: Instance, data: any, zoneId: string, onBack: () -> (), onClaim: () -> ())
	local state = BookMath.pageState(data, zoneId)
	local found, total = BookMath.zoneProgress(data.index, zoneId)
	Parts.header(content, `{Zones.defs[zoneId].name} page`, onBack)
	local card = Parts.card(content, UDim2.fromOffset(200, 96), UDim2.fromOffset(600, 380))
	Kit.label({
		Text = if state == "claimed"
			then "You claimed this reward."
			else `Catch all {total} fish to get this reward. You have {found}.`,
		TextSize = 24,
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(20, 16),
		Size = UDim2.new(1, -40, 0, 56),
		Parent = card,
	})
	rewards(card, zoneId, 92)
	local claim = Kit.button({
		Name = "Claim",
		TextSize = 26,
		Accent = Kit.accents.sea,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(360, 96),
		Parent = card,
	}, if state == "claimable" then onClaim else nil)
	if state == "claimable" then
		Kit.setButton(claim, "Claim", "primary", true)
	elseif state == "claimed" then
		Kit.setButton(claim, "Claimed", nil, false)
	else
		Kit.setButton(claim, `{found} / {total} found`, nil, false)
	end
end

function Reward.celebrate(content: Instance, zoneId: string, onDone: () -> ())
	local holder =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = content })
	Kit.rays(holder, Kit.colors.gold, 680)
	local card = Parts.card(holder, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(600, 400))
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.BackgroundColor3, card.BackgroundTransparency = Kit.colors.paper, 0.1
	Kit.title({
		Text = "PAGE COMPLETE",
		TextSize = 48,
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 64),
		Parent = card,
	})
	rewards(card, zoneId, 110)
	Kit.button({
		Name = "Done",
		Text = "Continue",
		TextSize = 26,
		Kind = "primary",
		Accent = Kit.accents.sea,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(300, 96),
		Parent = card,
	}, onDone)
	Kit.popIn(card)
	Kit.motes(holder, Kit.colors.gold, 30)
end

return Reward
