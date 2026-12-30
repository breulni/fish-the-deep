-- One card in the shop list: name, plain words, an optional paint swatch and up to two buttons on the right.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Kit = require(script.Parent.Parent.Kit)

local Row = {}

local BUTTON_HEIGHT = 86

export type Button = {
	text: string,
	color: Color3?,
	enabled: boolean?,
	width: number?,
	onClick: (() -> ())?,
}

export type Spec = {
	name: string,
	desc: string,
	height: number?,
	swatch: { Color3 }?,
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
		TextColor3 = Kit.colors.glow,
		TextSize = 22,
		Size = UDim2.new(1, -18, 0, 34),
		LayoutOrder = order(list),
		Parent = list,
	})
end

function Row.add(list: Instance, spec: Spec): Frame
	local height = spec.height or 118
	local frame = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		Size = UDim2.new(1, -18, 0, height),
		LayoutOrder = order(list),
		Parent = list,
	}, {
		Kit.corner(16),
		Kit.stroke(if spec.highlight then Kit.colors.glow else Kit.colors.ink, 3),
	})

	local left = 16
	if spec.swatch then
		local swatch = Kit.make("Frame", {
			BackgroundColor3 = spec.swatch[1],
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.fromOffset(72, 72),
			Parent = frame,
		}, { Kit.corner(14), Kit.stroke(spec.swatch[3], 4) })
		Kit.make("Frame", {
			BackgroundColor3 = spec.swatch[2],
			Position = UDim2.fromScale(0.12, 0.42),
			Size = UDim2.fromScale(0.76, 0.18),
			Parent = swatch,
		}, { Kit.corner(6) })
		left = 102
	end

	local right = 12
	local buttons = spec.buttons or {}
	for index = #buttons, 1, -1 do
		local def = buttons[index]
		local width = def.width or 200
		local button = Kit.button({
			Text = def.text,
			TextSize = 22,
			Color = def.color or Kit.colors.green,
			Size = UDim2.fromOffset(width, BUTTON_HEIGHT),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -right, 0.5, 0),
			Parent = frame,
		}, def.onClick)
		if def.enabled == false then
			Kit.setButton(button, nil, nil, false)
		end
		right += width + 12
	end

	local textWidth = UDim2.new(1, -(left + right), 0, 30)
	Kit.title({
		Text = spec.name,
		TextSize = 26,
		Size = textWidth,
		Position = UDim2.fromOffset(left, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})
	Kit.label({
		Text = spec.desc,
		TextColor3 = Kit.colors.soft,
		Size = UDim2.new(1, -(left + right), 1, -46),
		Position = UDim2.fromOffset(left, 40),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = frame,
	})
	return frame
end

-- "Buy 1,200", or greyed out with how much is missing.
function Row.price(coins: number, price: number, text: string, onClick: () -> ()): Button
	if coins < price then
		return {
			text = `{Format.commas(price)} coins\nNeed {Format.commas(price - coins)} more`,
			color = Kit.colors.gray,
			enabled = false,
		}
	end
	return { text = `{text}\n{Format.commas(price)} coins`, onClick = onClick }
end

-- For gear that is owned: Equipped, or a button to equip it.
function Row.equip(equipped: boolean, onClick: () -> ()): Button
	if equipped then
		return { text = "Equipped", color = Kit.colors.gray, enabled = false }
	end
	return { text = "Equip", color = Kit.colors.blue, onClick = onClick }
end

return Row
