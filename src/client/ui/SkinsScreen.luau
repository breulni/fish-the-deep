-- The wardrobe: all skins in four tabs, a big picture of the chosen one and one button to buy, wear or take it off.
-- Opens from the Skins tab of the shop. Skins only change looks.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Format = require(Shared.Format)
local SkinNeeds = require(Shared.SkinNeeds)
local Skins = require(Shared.config.Skins)
local Client = script.Parent.Parent
local Api = require(Client.Api)
local Store = require(Client.Store)
local GearIcon = require(script.Parent.GearIcon)
local Kit = require(script.Parent.Kit)
local parts = script.Parent:WaitForChild("skins")
local Stage = require(parts.Stage)
local WakeArt = require(parts.WakeArt)

local SkinsScreen = {}

local ACCENT = Kit.accents.brass
local STAGE = 366 -- width of the left side
local COLUMNS, CELL, GAP = 4, Vector2.new(152, 138), 8
local PICTURES_PER_FRAME = 2 -- building all models at once would freeze a phone for a moment
local ORIGINAL = {
	rod = "The rod as it was made.",
	boat = "The boat as it was built.",
	bobber = "The good old red and white bobber.",
	wake = "Plain white foam.",
}

local kind = "rod"
local chosen: { [string]: string } = {} -- [kind] = skin id, "" is the original
local cards: { [string]: any } = {}
local gui: ScreenGui
local grid: ScrollingFrame
local showStage
local ui: any = {}
local filled: string? = nil -- the tab whose cards exist now
local shown: string? = nil -- what is on the stage

local function profile(): any
	return Store.get("profile")
end

local function worn(data: any, of: string): string
	return data[of .. "Skin"] or ""
end

local function owned(data: any, id: string): boolean
	return id == "" or (data.skins[kind] ~= nil and data.skins[kind][id] == true)
end

-- The rod or boat this player really uses, so the picture shows what they will get.
local function gear(data: any): string
	if kind == "rod" then
		return data.rod
	end
	return if data.boat ~= "" then data.boat else "Skiff"
end

local function count(data: any, of: string): number
	local n = 0
	for _, id in Skins.order[of] do
		n += if data.skins[of] and data.skins[of][id] then 1 else 0
	end
	return n
end

local function drawCard(id: string, card: any, data: any)
	local def = Skins.defs[id]
	local text, color = "", Kit.colors.soft
	if worn(data, kind) == id then
		text, color = "Wearing", Kit.colors.good
	elseif owned(data, id) then
		text, color = "Owned", Kit.colors.white
	elseif def.need then
		text = `{Format.commas(SkinNeeds.have(data, def.need))} / {Format.commas(def.need.n)}`
	else
		text = Format.commas(def.coins)
		color = if data.coins >= def.coins then Kit.colors.gold else Kit.colors.soft
	end
	card.state.Text, card.state.TextColor3 = text, color
	card.lock.Visible = not owned(data, id) and def.need ~= nil
	card.coin.Visible = not owned(data, id) and def.need == nil
	card.chosen.Visible = (chosen[kind] or "") == id
end

local function drawStage(data: any)
	local id = chosen[kind] or ""
	local def = if id ~= "" then Skins.defs[id] else nil
	local key = `{kind}/{id}/{gear(data)}`
	if shown ~= key then
		shown = key
		showStage(kind, gear(data), def)
	end
	ui.name.Text = if def then def.name else "Original"
	local lines = if def then def.text or "" else ORIGINAL[kind]
	local button, fraction = ui.button, nil
	if worn(data, kind) == id then
		if id == "" then
			Kit.setButton(button, "Wearing", "plain", false)
		else
			Kit.setButton(button, "Take off", "plain", true)
		end
	elseif owned(data, id) then
		Kit.setButton(button, "Wear", "primary", true)
	elseif def.need then
		local have = SkinNeeds.have(data, def.need)
		lines = SkinNeeds.text(def.need) .. (if lines ~= "" then "\n" .. lines else "")
		fraction = have / def.need.n
		Kit.setButton(button, `{Format.commas(have)} / {Format.commas(def.need.n)}`, "plain", false)
	else
		local short = def.coins - data.coins
		if short > 0 then
			Kit.setButton(
				button,
				`{Format.commas(def.coins)} coins\nNeed {Format.commas(short)} more`,
				"plain",
				false
			)
		else
			Kit.setButton(button, `Buy\n{Format.commas(def.coins)} coins`, "primary", true)
		end
	end
	ui.text.Text = lines
	ui.bar.Visible = fraction ~= nil
	ui.setBar(fraction or 0)
end

local function draw()
	local data = profile()
	if not gui.Enabled or not data or filled ~= kind then
		return
	end
	ui.coins.Text = `{Format.commas(data.coins)} coins`
	for of, tab in ui.tabs do
		Kit.selectTab(tab.button, of == kind, ACCENT)
		tab.count.Text = `{count(data, of)} / {#Skins.order[of]}`
	end
	for id, card in cards do
		drawCard(id, card, data)
	end
	drawStage(data)
end

local function newCard(id: string, index: number): any
	local def = Skins.defs[id]
	local button = Kit.button({
		Name = if id == "" then "Original" else id,
		Text = "",
		Kind = "glass",
		Size = UDim2.fromOffset(CELL.X, CELL.Y),
		Position = UDim2.fromOffset(
			2 + (index - 1) % COLUMNS * (CELL.X + GAP),
			2 + (index - 1) // COLUMNS * (CELL.Y + GAP)
		),
		Parent = grid,
	}, function()
		chosen[kind] = id
		draw()
	end)
	local picture = Kit.make("Frame", {
		Name = "Picture",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -10, 0, 76),
		Parent = button,
	})
	if def then
		Kit.glow({ Size = UDim2.fromScale(1.1, 1.3), Parent = picture }, def.colors[3], 0.32)
	end
	local name = Kit.label({
		Text = if def then def.name else "Original",
		Position = UDim2.fromOffset(4, 80),
		Size = UDim2.new(1, -8, 0, 28),
		TextWrapped = false,
		Parent = button,
	})
	Kit.fit(name, 22)
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -5),
		Size = UDim2.new(1, -8, 0, 26),
		Parent = button,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 5),
		}),
	})
	local state = Kit.label({
		FontFace = Kit.fontStrong,
		Text = "",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		TextWrapped = false,
		LayoutOrder = 2,
		Parent = row,
	})
	return {
		button = button,
		picture = picture,
		state = state,
		chosen = Kit.make("Frame", {
			Name = "Chosen",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 3,
			Parent = button,
		}, { Kit.corner(8), Kit.stroke(ACCENT, 0, 2) }),
		lock = Kit.icon(row, "lock", 18, Kit.colors.soft),
		coin = Kit.icon(row, "coin", 18, Kit.colors.gold),
	}
end

local function fillPictures(of: string, ids: { string }, data: any)
	local made = 0
	for _, id in ids do
		if not gui.Enabled or filled ~= of or kind ~= of then
			return
		end
		local frame = cards[id].picture
		if of == "wake" then
			WakeArt.new(frame, Skins.defs[id])
		else
			GearIcon.new(
				{ Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = frame },
				of,
				gear(data),
				id,
				if of == "boat" then 0.5 else 0.8
			)
		end
		made += 1
		if made % PICTURES_PER_FRAME == 0 then
			task.wait()
		end
	end
end

local function fill()
	local data = profile()
	if not gui.Enabled or not data then
		return
	end
	Kit.clear(grid)
	table.clear(cards)
	grid.CanvasPosition = Vector2.zero
	local ids = { "" }
	table.move(Skins.order[kind], 1, #Skins.order[kind], 2, ids)
	for index, id in ids do
		cards[id] = newCard(id, index)
	end
	local rows = math.ceil(#ids / COLUMNS)
	grid.CanvasSize = UDim2.fromOffset(0, rows * (CELL.Y + GAP) + 4)
	chosen[kind] = chosen[kind] or worn(data, kind)
	filled = kind
	draw()
	task.spawn(fillPictures, kind, ids, data)
end

local function act()
	local data = profile()
	local id = chosen[kind] or ""
	if not data then
		return
	elseif worn(data, kind) == id then
		Api.try("equipSkin", { kind = kind, id = "" })
	elseif owned(data, id) then
		Api.try("equipSkin", { kind = kind, id = id })
	else
		Api.try("buyWithCoins", { key = id })
	end
end

local function build(root: Frame)
	Kit.backdrop({ Parent = root })
	local content = Kit.panel(root, "Skins", Vector2.new(1060, 596), function()
		Store.set("screen", nil)
	end, ACCENT)
	ui.coins = Kit.label({
		Text = "",
		FontFace = Kit.fontStrong,
		TextSize = 26,
		TextColor3 = Kit.colors.gold,
		Size = UDim2.fromOffset(300, 60),
		Position = UDim2.new(1, -390, 0, -72),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = content,
	})

	local left = Kit.card({ Name = "Stage", Size = UDim2.new(0, STAGE, 1, -6), Parent = content })
	local picture = Kit.make("Frame", {
		Name = "Picture",
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.45,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 246),
		Parent = left,
	}, { Kit.corner(6) })
	Kit.glow({ Size = UDim2.fromScale(1.2, 1.2), Parent = picture }, ACCENT, 0.2)
	showStage = Stage.new(picture)
	ui.name = Kit.title({
		Text = "",
		TextSize = 32,
		Position = UDim2.fromOffset(12, 260),
		Size = UDim2.new(1, -24, 0, 40),
		Parent = left,
	})
	ui.text = Kit.label({
		Text = "",
		TextColor3 = Kit.colors.soft,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(16, 302),
		Size = UDim2.new(1, -32, 0, 84),
		Parent = left,
	})
	Kit.fit(ui.text, 22)
	ui.bar, ui.setBar = Kit.bar({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -104),
		Size = UDim2.new(1, -32, 0, 8),
		Parent = left,
	}, ACCENT)
	ui.button = Kit.button({
		Name = "Act",
		Text = "",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 86),
		Parent = left,
	}, act)

	local right = Kit.make("Frame", {
		Name = "Right",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(STAGE + 12, 0),
		Size = UDim2.new(1, -STAGE - 12, 1, 0),
		Parent = content,
	})
	local tabHeight = Kit.tall(62)
	ui.tabs = {}
	for index, of in Skins.KINDS do
		local button = Kit.button({
			Name = of,
			Text = "",
			Kind = "quiet",
			Size = UDim2.new(1 / #Skins.KINDS, -6, 0, tabHeight),
			Position = UDim2.fromScale((index - 1) / #Skins.KINDS, 0),
			Parent = right,
		}, function()
			if kind ~= of then
				kind = of
				fill()
			end
		end)
		Kit.title({
			Text = Skins.names[of],
			TextSize = 26,
			Position = UDim2.new(0, 0, 0.5, -30),
			Size = UDim2.new(1, 0, 0, 32),
			Parent = button,
		})
		local number = Kit.label({
			TextColor3 = Kit.colors.soft,
			Position = UDim2.new(0, 0, 0.5, 1),
			Size = UDim2.new(1, 0, 0, 26),
			Parent = button,
		})
		ui.tabs[of] = { button = button, count = number }
	end
	Kit.line({ Position = UDim2.fromOffset(0, tabHeight), Parent = right })
	grid = Kit.scroll({
		Name = "Grid",
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		Position = UDim2.fromOffset(0, tabHeight + 8),
		Size = UDim2.new(1, 0, 1, -tabHeight - 14),
		Parent = right,
	})
end

function SkinsScreen.start()
	local root
	root, gui = Kit.screen("Skins", 20)
	gui.Enabled = false
	build(root)
	Store.on("profile", function()
		if gui.Enabled and filled ~= kind then
			fill()
		else
			draw()
		end
	end)
	Store.observe("screen", function(screen)
		local open = screen == "Skins"
		if open and not gui.Enabled then
			gui.Enabled = true
			fill()
		elseif not open and gui.Enabled then
			gui.Enabled = false
			filled, shown = nil, nil
			showStage(nil)
			Kit.clear(grid)
			table.clear(cards)
		end
	end)
end

return SkinsScreen
