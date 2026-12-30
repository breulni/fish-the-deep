-- Small building blocks shared by the pages of the book.
local Kit = require(script.Parent.Parent.Kit)

local Parts = {}

-- Back button and heading at the top of a sub page.
function Parts.header(content: Instance, text: string, onBack: () -> ()): TextLabel
	Kit.button({
		Name = "Back",
		Text = "< Back",
		TextSize = 28,
		Color = Kit.colors.blue,
		Size = UDim2.fromOffset(170, 86),
		Parent = content,
	}, onBack)
	return Kit.title({
		Name = "Heading",
		Text = text,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(192, 4),
		Size = UDim2.new(1, -192, 0, 46),
		Parent = content,
	})
end

function Parts.card(parent: Instance, position: UDim2, size: UDim2): Frame
	return Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paperDark,
		Position = position,
		Size = size,
		Parent = parent,
	}, { Kit.corner(16), Kit.stroke() })
end

function Parts.text(parent: Instance, text: string, x: number, y: number, w: number, h: number): TextLabel
	return Kit.label({
		Text = text,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
end

return Parts
