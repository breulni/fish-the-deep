-- The collection book: five zone pages with pop-up pages for one fish, the chances, the page reward and titles.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BookMath = require(Shared.BookMath)
local Format = require(Shared.Format)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)
local Api = require(script.Parent.Parent.Api)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local book = script.Parent:WaitForChild("book")
local Beasts = require(book.Beasts)
local Chances = require(book.Chances)
local Detail = require(book.Detail)
local Grid = require(book.Grid)
local Reward = require(book.Reward)
local Titles = require(book.Titles)

local BookScreen = {}

local ACCENT = Kit.accents.sea

local root: Frame, gui: ScreenGui
local window: Frame? -- backdrop and panel while the book is open
local content: Frame, totalLabel: TextLabel
local view = "grid" -- "grid", "fish", "chances", "reward", "titles", "beasts" or "party"
local zoneId = Zones.ORDER[1]
local speciesId: string? = nil
local drawn: string? = nil -- what is on screen now, so an unrelated profile push does not rebuild the 3D fish

local render

local function go(nextView: string)
	view = nextView
	render()
end

local function backToGrid()
	go("grid")
end

local function profile(): any
	local data = Store.get("profile")
	return if type(data) == "table" then data else nil
end

local function signature(data: any): string
	if not data then
		return "loading"
	elseif view == "party" then
		-- The claim itself changes the profile; the celebration must not restart because of it.
		return "party|" .. zoneId
	end
	local parts = { view, zoneId, speciesId or "" }
	table.insert(parts, tostring(BookMath.total(data.index)))
	table.insert(parts, tostring(BookMath.mutationTotal(data.index)))
	table.insert(parts, BookMath.pageState(data, zoneId))
	table.insert(parts, tostring(data.title))
	for title in if type(data.titles) == "table" then data.titles else {} do
		table.insert(parts, tostring(title))
	end
	for _, id in Zones.ORDER do
		table.insert(parts, tostring(BookMath.unlocked(data, id)))
		table.insert(parts, tostring((BookMath.zoneProgress(data.index, id))))
	end
	if view == "beasts" then
		for id, entry in data.monsters.wins do
			table.insert(parts, `{id}:{entry.n}:{entry.w}`)
		end
	end
	local entry = view == "fish" and speciesId and BookMath.entry(data.index, speciesId)
	if entry then
		table.insert(parts, `{entry.n}:{entry.w}`)
	end
	for _, id in Species.byZone[zoneId] do
		local found = BookMath.entry(data.index, id)
		local mutations = found and type(found.m) == "table" and found.m or {}
		for _, mutationId in Mutations.ORDER do
			table.insert(parts, if mutations[mutationId] then "1" else "0")
		end
		table.insert(parts, if found then "1" else "0")
	end
	table.insert(parts, tostring(type(data.flags) == "table" and data.flags.doubleSell))
	return table.concat(parts, "|")
end

local function tabs(data: any)
	for i, id in Zones.ORDER do
		local found, total = BookMath.zoneProgress(data.index, id)
		local open = BookMath.unlocked(data, id)
		local selected = id == zoneId
		local button = Kit.button({
			Name = id,
			Text = "",
			Kind = "quiet",
			Size = UDim2.fromOffset(193, 86),
			Position = UDim2.fromOffset((i - 1) * 201.75, 0),
			Parent = content,
		}, function()
			if zoneId ~= id then
				zoneId = id
				render()
			end
		end)
		Kit.selectTab(button, selected, ACCENT)
		Kit.title({
			Text = Zones.defs[id].name,
			TextSize = 26,
			TextColor3 = if selected then Kit.colors.white else Kit.colors.soft,
			Position = UDim2.fromOffset(4, 10),
			Size = UDim2.new(1, -8, 0, 34),
			Parent = button,
		})
		Kit.label({
			Text = `{found} / {total}`,
			TextColor3 = if found == total then Kit.colors.good else Kit.colors.soft,
			Position = UDim2.fromOffset(4, 45),
			Size = UDim2.new(1, -8, 0, 28),
			Parent = button,
		})
		if not open then
			local lock = Kit.icon(button, "lock", 22, Kit.colors.soft)
			lock.AnchorPoint, lock.Position = Vector2.new(1, 0), UDim2.new(1, -24, 0, 47)
		end
	end
	Kit.line({ Position = UDim2.fromOffset(0, 86), Parent = content })
end

local function hint(data: any): string
	local missing = BookMath.nextMissing(data.index, zoneId, WorldState.read())
	if not missing then
		return "You found every fish here!"
	end
	local def = Species.defs[missing]
	local when = if def.when then ` ({string.lower(BookMath.whenText(def.when))})` else ""
	local rarity = Format.article(string.lower(Rarity.defs[def.rarity].name))
	return `Next to find: {rarity} fish{when}.`
end

local function infoBar(data: any)
	local requirement = BookMath.requirement(data, zoneId, Format.commas)
	Kit.label({
		Name = "Blurb",
		Text = requirement or Zones.defs[zoneId].blurb,
		TextColor3 = if requirement then Kit.accents.ember else Kit.colors.white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(4, 94),
		Size = UDim2.fromOffset(370, 46),
		Parent = content,
	})
	Kit.label({
		Name = "Next",
		Text = hint(data),
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(4, 140),
		Size = UDim2.fromOffset(370, 44),
		Parent = content,
	})

	local function action(name: string, text: string, x: number, width: number, to: string, kind: Kit.Kind?)
		local height = Kit.tall(62)
		return Kit.button({
			Name = name,
			Text = text,
			Kind = kind,
			Accent = ACCENT,
			Position = UDim2.fromOffset(x, 95 + (86 - height) / 2),
			Size = UDim2.fromOffset(width, height),
			Parent = content,
		}, function()
			go(to)
		end)
	end
	action("Beasts", "Monsters", 388, 156, "beasts")
	action("Chances", "Chances", 552, 138, "chances")
	action("Titles", "Titles", 698, 106, "titles")
	local state = BookMath.pageState(data, zoneId)
	local reward = action(
		"Reward",
		if state == "claimable" then "Claim reward" elseif state == "claimed" then "Claimed" else "Reward",
		812,
		188,
		"reward",
		if state == "claimable" then "primary" else "plain"
	)
	if state == "claimable" then
		Kit.bump(reward)
	end
end

local function claim()
	local claimed = zoneId
	local ok = Api.try("claimPage", { zoneId = claimed })
	-- The player may have closed the book or turned the page while the server answered.
	if ok and window and view == "reward" and zoneId == claimed then
		Store.toast("Page reward claimed!", "good")
		go("party")
	end
end

local function pickTitle(title: string)
	Api.try("equip", { kind = "title", id = title })
end

function render()
	if not window then
		return
	end
	local data = profile()
	local nextDrawn = signature(data)
	if nextDrawn == drawn then
		return
	end
	drawn = nextDrawn
	Kit.clear(content)
	if not data then
		totalLabel.Text = ""
		Kit.label({
			Text = "Opening your book...",
			TextSize = 28,
			Size = UDim2.fromScale(1, 1),
			Parent = content,
		})
		return
	end
	local found, total = BookMath.total(data.index)
	local mutations, possible = BookMath.mutationTotal(data.index)
	totalLabel.Text = `{found} / {total} fish      {mutations} / {possible} mutations`

	-- The party stays until the player taps it away, whatever the server pushes meanwhile.
	if view == "party" then
		Reward.celebrate(content, zoneId, backToGrid)
	elseif view == "fish" and speciesId then
		Detail.build(content, data, speciesId, backToGrid)
	elseif view == "chances" then
		Chances.build(content, zoneId, backToGrid)
	elseif view == "reward" then
		Reward.build(content, data, zoneId, backToGrid, claim)
	elseif view == "beasts" then
		Beasts.build(content, data, backToGrid)
	elseif view == "titles" then
		Titles.build(content, data, backToGrid, pickTitle)
	else
		tabs(data)
		infoBar(data)
		local grid = Kit.make("Frame", {
			Name = "Grid",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 188),
			Size = UDim2.new(1, 0, 1, -188),
			Parent = content,
		})
		Grid.build(grid, zoneId, data.index, function(id)
			speciesId = id
			go("fish")
		end)
	end
end

local function close()
	if window then
		window:Destroy()
		window = nil
	end
	drawn = nil
	gui.Enabled = false
end

local function open()
	if window then
		return
	end
	view, speciesId = Store.get("bookView") or "grid", nil
	Store.set("bookView", nil)
	local here = Store.get("zone")
	zoneId = if type(here) == "table" and Zones.defs[here.id] then here.id else Zones.ORDER[1]

	local holder =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root })
	window = holder
	Kit.backdrop({ Parent = holder })
	local inner, panel = Kit.panel(holder, "Fishing Book", Vector2.new(1040, 560), function()
		Store.set("screen", nil)
	end, ACCENT)
	content = inner
	totalLabel = Kit.label({
		Name = "Totals",
		Text = "",
		FontFace = Kit.fontStrong,
		TextColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -100, 0, 2),
		Size = UDim2.fromOffset(520, 60),
		Parent = panel,
	})
	gui.Enabled = true
	render()
	Kit.popIn(panel)
end

function BookScreen.start()
	root, gui = Kit.screen("Book", 20)
	gui.Enabled = false
	Store.observe("screen", function(name)
		if name == "Book" then
			open()
		else
			close()
		end
	end)
	Store.on("profile", function()
		render()
	end)
end

return BookScreen
