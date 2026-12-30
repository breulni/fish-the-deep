-- Pick which earned title other players see.
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)

local Titles = {}

function Titles.build(content: Instance, data: any, onBack: () -> (), onPick: (string) -> ())
	Parts.header(content, "Your title", onBack)
	Parts.text(content, "Other players see it above your head.", 192, 52, 700, 30).TextColor3 =
		Kit.colors.soft

	local owned = {}
	for title, has in if type(data.titles) == "table" then data.titles else {} do
		if has and type(title) == "string" then
			table.insert(owned, title)
		end
	end
	table.sort(owned)
	table.insert(owned, 1, "")

	local list = Kit.scroll({
		Position = UDim2.fromOffset(0, 96),
		Size = UDim2.new(1, 0, 1, -96),
		Parent = content,
	})
	Kit.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(316, 92),
		CellPadding = UDim2.fromOffset(14, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	})
	Kit.padding(6).Parent = list
	local current = if type(data.title) == "string" then data.title else ""
	for order, title in owned do
		local name = if title == "" then "No title" else title
		Kit.button({
			Name = name,
			Text = if title == current then `{name}\nWearing` else name,
			TextSize = 24,
			LayoutOrder = order,
			Kind = if title == current then "primary" else "plain",
			Accent = Kit.accents.sea,
			Parent = list,
		}, function()
			if title ~= current then
				onPick(title)
			end
		end)
	end
	if #owned == 1 then
		Parts.text(content, "Complete a book page to earn your first title.", 0, 210, 900, 34).TextSize = 24
	end
end

return Titles
