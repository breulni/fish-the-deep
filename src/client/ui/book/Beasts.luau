-- The sea monsters in the book: a dark shape until you beat one, then its picture, weight and number of victories.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FishIcon = require(script.Parent.Parent.FishIcon)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Parent.Kit)
local Monsters = require(Shared.config.Monsters)
local Parts = require(script.Parent.Parts)
local Zones = require(Shared.config.Zones)

local Beasts = {}

local WIDTH, GAP = 190, 12

function Beasts.build(content: Instance, data: any, onBack: () -> ())
	Parts.header(content, "Sea monsters", onBack)
	Parts.text(content, "Sometimes one takes your line, about once in 25 bites.", 192, 52, 780, 30).TextColor3 =
		Kit.colors.soft
	local wins = if type(data.monsters) == "table" then data.monsters.wins else {}
	for index, id in Monsters.ORDER do
		local def = Monsters.defs[id]
		local entry = wins[id]
		local card = Parts.card(
			content,
			UDim2.fromOffset((index - 1) * (WIDTH + GAP), 102),
			UDim2.new(0, WIDTH, 1, -108)
		)
		card.Name = id
		FishIcon.new({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 10),
			Size = UDim2.fromOffset(150, 150),
			ImageColor3 = if entry then def.glow:Lerp(Color3.new(1, 1, 1), 0.7) else Color3.new(1, 1, 1),
			Parent = card,
		}, def.mesh, { silhouette = entry == nil })
		local function line(y: number, height: number, text: string, color: Color3, props: Kit.Props?)
			local all: Kit.Props = props or {}
			all.Text, all.TextColor3 = text, color
			all.Position, all.Size, all.Parent = UDim2.fromOffset(8, y), UDim2.new(1, -16, 0, height), card
			Kit.label(all)
		end
		line(
			166,
			38,
			if entry then def.name else "???",
			Kit.colors.white,
			{ FontFace = Kit.fontBold, TextSize = 28 }
		)
		line(204, 26, Zones.defs[def.zone].name, Kit.colors.soft, { TextSize = 20 })
		if entry then
			line(236, 28, `Beaten {entry.n}x`, Kit.colors.good, { FontFace = Kit.fontStrong })
			line(264, 28, Format.commas(entry.w) .. " kg", Kit.colors.gold, { FontFace = Kit.fontStrong })
			line(294, 76, def.text, Kit.colors.soft, { TextSize = 20 })
		else
			line(240, 100, `Beat it for the title "{def.title}".`, Kit.colors.soft, { TextSize = 20 })
		end
	end
end

return Beasts
