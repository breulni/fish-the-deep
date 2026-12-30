-- The shop: six tabs of gear, looks and Robux products. Redrawn from the profile on every change.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = script.Parent.Parent
local Format = require(Shared.Format)
local Api = require(Client.Api)
local Store = require(Client.Store)
local Kit = require(script.Parent.Kit)

local ShopScreen = {}

local TABS = { "Rods", "Bait", "Bags", "Boats", "Skins", "Premium" }

function ShopScreen.start()
	local tabs = {}
	for _, name in TABS do
		tabs[name] = require(script.Parent.shop[name]) :: any
	end

	local root, gui = Kit.screen("Shop", 20)
	gui.Enabled = false
	Kit.backdrop({ Parent = root })
	local content = Kit.panel(root, "Shop", Vector2.new(960, 590), function()
		Store.set("screen", nil)
	end)
	local coins = Kit.title({
		Text = "",
		TextSize = 26,
		TextColor3 = Kit.colors.gold,
		Size = UDim2.fromOffset(300, 60),
		Position = UDim2.new(1, -390, 0, -70),
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = content,
	})
	local list = Kit.scroll({
		Position = UDim2.fromOffset(0, 96),
		Size = UDim2.new(1, 0, 1, -96),
		Parent = content,
	})
	Kit.make("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	})
	Kit.make("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		Parent = list,
	})

	local current = "Rods"
	local tabButtons = {}
	local pending = false
	local render

	-- One request at a time: a redraw makes fresh buttons while the last tap is still on its way.
	local function request(action: string, payload: { [string]: any })
		if pending then
			return
		end
		pending = true
		Api.try(action, payload)
		pending = false
	end

	function render()
		if not gui.Enabled then
			return
		end
		for name, button in tabButtons do
			button.BackgroundColor3 = if name == current then Kit.colors.orange else Kit.colors.blue
		end
		local scrolled = list.CanvasPosition
		Kit.clear(list)
		local profile = Store.get("profile")
		if not profile then
			coins.Text = ""
			Kit.label({ Text = "Loading...", TextSize = 26, Size = UDim2.new(1, 0, 0, 80), Parent = list })
			return
		end
		coins.Text = `{Format.commas(profile.coins)} coins`
		local zone = Store.get("zone")
		tabs[current](list, {
			profile = profile,
			zoneId = if zone then zone.id else "SunnyShallows",
			request = request,
			open = function(screen: string)
				Store.set("screen", screen)
			end,
		})
		list.CanvasPosition = scrolled
	end

	local function show(name: string)
		if not tabs[name] then
			return
		end
		current = name
		render()
		list.CanvasPosition = Vector2.zero
	end

	for index, name in TABS do
		tabButtons[name] = Kit.button({
			Name = name,
			Text = name,
			Size = UDim2.new(1 / #TABS, -8, 0, 86),
			Position = UDim2.new((index - 1) / #TABS, 4, 0, 2),
			Parent = content,
		}, function()
			Store.set("shopTab", name)
		end)
	end

	Store.on("shopTab", show)
	Store.on("profile", render)
	Store.on("zone", render)
	Store.observe("screen", function(screen)
		local open = screen == "Shop"
		if open and not gui.Enabled then
			gui.Enabled = true
			show(Store.get("shopTab") or current)
		elseif not open then
			gui.Enabled = false
		end
	end)
end

return ShopScreen
