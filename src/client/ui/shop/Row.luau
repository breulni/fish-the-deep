-- One card in the shop list: a picture or icon, name, plain words and up to three buttons on the right.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Format = require(Shared.Format)
local GearIcon = require(script.Parent.Parent.GearIcon)
local Kit = require(script.Parent.Parent.Kit)

local Row = {}

local PICTURE = 136 -- width of the picture at the left

export type Button = {
	text: string,
	kind: Kit.Kind?, -- default "primary"
	enabled: boolean?,
	width: number?,
	onClick: (() -> ())?,
}

export type Spec = {
	name: string,
	desc: string,
	height: number?,
	picture: { string }?, -- kind, id, skin: a 3D model
	icon: string?, -- else a line icon
	tint: Color3?,
	highlight: boolean?,
	buttons: { Button }?,
}

local function order(list: Instance): number
	return #list:GetChildren()
end

-- A full-width line of small print, for rules that hold for the whole tab.
function Row.note(list: Instance, text: string)
	Kit.label({
		Text = text,
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -18, 0, 34),
		LayoutOrder = order(list),
		Parent = list,
	})
end

local function picture(frame: Frame, spec: Spec)
	local stage = Kit.make("Frame", {
		Name = "Picture",
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.45,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(0, PICTURE - 8, 1, -16),
		ClipsDescendants = true,
		Parent = frame,
	}, { Kit.corner(6) })
	Kit.glow({ Size = UDim2.fromScale(1.2, 1.2), Parent = stage }, spec.tint or Kit.accents.brass, 0.2)
	if spec.picture then
		local p = spec.picture
		GearIcon.new(
			{ Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = stage },
			p[1] :: "rod" | "boat",
			p[2],
			p[3]
		)
	else
		local icon = Kit.icon(stage, spec.icon or "coin", 54, spec.tint or Kit.accents.brass)
		icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		icon.ZIndex = 2
	end
end

function Row.add(list: Instance, spec: Spec): Frame
	local height = spec.height or 118
	local frame = Kit.card({
		Size = UDim2.new(1, -18, 0, height),
		LayoutOrder = order(list),
		Parent = list,
	})
	if spec.highlight then
		local edge = frame:FindFirstChildOfClass("UIStroke") :: UIStroke
		edge.Color, edge.Transparency = Kit.accents.brass, 0.25
	end
	picture(frame, spec)
	local left = PICTURE + 18

	local right = 14
	local buttons = spec.buttons or {}
	for index = #buttons, 1, -1 do
		local def = buttons[index]
		local width = def.width or 200
		local button = Kit.button({
			Text = def.text,
			Kind = def.kind or "primary",
			Size = UDim2.fromOffset(width, Kit.tall(70)),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -right, 0.5, 0),
			Parent = frame,
		}, def.onClick)
		if def.enabled == false then
			Kit.setButton(button, nil, nil, false)
		end
		right += width + 10
	end

	Kit.title({
		Text = spec.name,
		TextSize = 30,
		Size = UDim2.new(1, -(left + right), 0, 34),
		Position = UDim2.fromOffset(left, 7),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})
	local desc = Kit.label({
		Text = spec.desc,
		TextColor3 = Kit.colors.soft,
		Size = UDim2.new(1, -(left + right), 1, -50),
		Position = UDim2.fromOffset(left, 42),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = frame,
	})
	Kit.fit(desc, 22)
	return frame
end

-- "Buy 1,200", or switched off with how much is missing.
function Row.price(coins: number, price: number, text: string, onClick: () -> ()): Button
	if coins < price then
		return {
			text = `{Format.commas(price)} coins\nNeed {Format.commas(price - coins)} more`,
			enabled = false,
		}
	end
	return { text = `{text}\n{Format.commas(price)} coins`, onClick = onClick }
end

-- For gear that is owned: Equipped, or a button to equip it.
function Row.equip(equipped: boolean, onClick: () -> ()): Button
	if equipped then
		return { text = "Equipped", enabled = false }
	end
	return { text = "Equip", kind = "plain", onClick = onClick }
end

return Row
