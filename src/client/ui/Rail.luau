-- The slim column of icon buttons at the left edge. Menu, sound and invite each live in their own file and take a
-- slot here, so together they read as one strip. Touch gets two columns of 86 x 86; a mouse gets one narrow column.
local Client = script.Parent.Parent
local Kit = require(script.Parent.Kit)
local Store = require(Client.Store)

local Rail = {}

local TOP = 70
local LEFT = 8
local TOUCH = { tile = Vector2.new(86, 86), gap = 4, columns = 2, icon = 38, iconTop = 10, text = 22 }
local MOUSE = { tile = Vector2.new(78, 58), gap = 4, columns = 1, icon = 26, iconTop = 7, text = 16 }

local function layout(touch: boolean)
	return if touch then TOUCH else MOUSE
end

-- Where the strip ends on the right, in design pixels.
function Rail.right(touch: boolean): number
	local l = layout(touch)
	return LEFT + l.columns * (l.tile.X + l.gap)
end

-- Returns the button and a function that swaps its icon and label.
function Rail.button(
	parent: Instance,
	slot: number,
	name: string,
	icon: string,
	text: string,
	onClick: () -> ()
): (TextButton, (string, string) -> ())
	local button = Kit.button({ Name = name, Text = "", Kind = "glass", Parent = parent }, onClick)
	local label = Kit.label({
		Name = "Label",
		FontFace = Kit.fontLight,
		TextWrapped = false,
		AnchorPoint = Vector2.new(0, 1),
		Parent = button,
	})
	local picture
	local function draw(kind: string, value: string)
		if picture then
			picture:Destroy()
		end
		picture = Kit.icon(button, kind, 26)
		picture.AnchorPoint = Vector2.new(0.5, 0)
		label.Text = value
	end
	draw(icon, text)

	local function place(touch: boolean)
		local l = layout(touch)
		local column, row = (slot - 1) % l.columns, (slot - 1) // l.columns
		button.Size = UDim2.fromOffset(l.tile.X, l.tile.Y)
		button.Position = UDim2.fromOffset(LEFT + column * (l.tile.X + l.gap), TOP + row * (l.tile.Y + l.gap))
		picture.Size = UDim2.fromOffset(l.icon, l.icon)
		picture.Position = UDim2.new(0.5, 0, 0, l.iconTop)
		label.TextSize = l.text
		label.Size = UDim2.new(1, 0, 0, l.text + 4)
		label.Position = UDim2.new(0, 0, 1, -4)
	end
	Kit.onInput(place)

	return button,
		function(kind: string, value: string)
			local size, position = picture.Size, picture.Position
			draw(kind, value)
			picture.Size, picture.Position = size, position
		end
end

-- During a fight the whole screen pulls, so the strip would be dead anyway.
function Rail.hideInFight(gui: ScreenGui)
	Store.observe("fishing", function(state)
		gui.Enabled = not (state and state.phase == "reel")
	end)
end

return Rail
