-- What you just caught. Common fish you already know get a small card that goes away by itself.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Api = require(Client.Api)
local FishIcon = require(script.Parent.FishIcon)
local FishMath = require(Shared.FishMath)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Kit)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)

local CatchCard = {}

local SMALL_SECONDS = 2.5
local CELEBRATE_RANK = 4 -- epic and better

local root: Frame
local current: GuiObject? = nil

local function close()
	if current then
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(current) then
			GuiService.SelectedObject = nil
		end
		current:Destroy()
		current = nil
		Store.set("cardOpen", false)
	end
end

-- A small label in the corner of the picture. Filled means new, only an edge means good to know.
local function badge(parent: Instance, text: string, color: Color3, filled: boolean?)
	Kit.make("TextLabel", {
		Text = text,
		FontFace = Kit.fontBold,
		TextSize = 22,
		TextColor3 = if filled then Kit.colors.ink else color,
		BackgroundColor3 = if filled then color else Kit.colors.ink,
		BackgroundTransparency = if filled then 0 else 0.4,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		Parent = parent,
	}, {
		Kit.corner(4),
		Kit.stroke(color, 0.3),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})
end

local function small(result)
	local fish, def = result.fish, Species.defs[result.fish.s]
	local rarity = Rarity.defs[def.rarity]
	local card = Kit.glass({
		Name = "Small",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromOffset(430, 100),
		BackgroundTransparency = 0.14,
		Parent = root,
	})
	Kit.glow({
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(),
		Size = UDim2.new(0, 140, 1, 0),
		Parent = card,
	}, rarity.color, 0.3)
	FishIcon.new(
		{ Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(116, 88), ZIndex = 2, Parent = card },
		fish.s,
		{ mutation = fish.m }
	)
	Kit.title({
		Text = FishMath.fullName(fish),
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(144, 13),
		Size = UDim2.new(1, -156, 0, 36),
		Parent = card,
	})
	Kit.label({
		Text = Format.weight(fish.w),
		TextColor3 = Kit.colors.soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(144, 53),
		Size = UDim2.fromOffset(100, 28),
		Parent = card,
	})
	Kit.label({
		Text = `{Format.commas(result.value)} coins`,
		FontFace = Kit.fontStrong,
		TextColor3 = Kit.colors.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(248, 53),
		Size = UDim2.new(1, -256, 0, 28),
		Parent = card,
	})
	if result.record then
		local holder = Kit.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0, 0),
			Size = UDim2.fromOffset(100, 32),
			ZIndex = 3,
			Parent = card,
		}, { Kit.make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
		badge(holder, "RECORD", Kit.accents.brass, true)
	end
	Kit.popIn(card)
	current = card
	task.delay(SMALL_SECONDS, function()
		if current == card then
			close()
		end
	end)
end

local function big(result)
	local fish, def = result.fish, Species.defs[result.fish.s]
	local rarity = Rarity.defs[def.rarity]
	local celebrate = rarity.rank >= CELEBRATE_RANK or result.isNew or fish.m ~= nil
	local light = if fish.m then Mutations.defs[fish.m].color else rarity.color

	local holder = Kit.make("Frame", {
		Name = "Big",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = root,
	})
	current = holder
	Store.set("cardOpen", true) -- the daily gift waits until this card is gone
	if celebrate then
		-- Only dims; taps go through, so casting again is never blocked.
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(3, 3),
			BackgroundColor3 = Kit.colors.ink,
			BackgroundTransparency = 0.42,
			Parent = holder,
		})
	end
	local tall = Kit.tall(62)
	local card = Kit.make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, if result.level then 14 else 0),
		Size = UDim2.fromOffset(660, 444 + tall),
		BackgroundColor3 = Kit.colors.paper,
		BackgroundTransparency = 0.03,
		Active = true,
		Parent = holder,
	}, {
		Kit.corner(10),
		Kit.stroke(rarity.color, 0.45),
		Kit.make("UIShadow", {
			Color = rarity.color:Lerp(Kit.colors.ink, 0.5),
			Transparency = 0.55,
			BlurRadius = UDim.new(0, 70),
			ShowBehindParent = false,
		}),
	})

	-- The fish gets the stage: black water, one light in the colour of its rarity, nothing else.
	local stage = Kit.make("Frame", {
		Name = "Stage",
		BackgroundColor3 = Color3.fromRGB(4, 8, 14),
		Position = UDim2.fromOffset(1, 1),
		Size = UDim2.new(1, -2, 0, 288),
		ClipsDescendants = true,
		Parent = card,
	}, { Kit.corner(10) })
	if celebrate then
		Kit.rays(stage, light, 660)
	else
		Kit.glow({ Size = UDim2.fromOffset(620, 320), Parent = stage }, light, 0.36)
	end
	FishIcon.new({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(1, -20, 1, -20),
		ZIndex = 2,
		Parent = stage,
	}, fish.s, { mutation = fish.m, spin = not GuiService.ReducedMotionEnabled })
	local badges = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.new(1, -32, 0, 32),
		ZIndex = 3,
		Parent = stage,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	if result.isNew then
		badge(badges, "NEW SPECIES", Kit.colors.good, true)
	end
	if result.record then
		badge(badges, "RECORD", Kit.accents.brass, true)
	end
	if fish.m then
		local text = string.upper(Mutations.defs[fish.m].name)
		badge(badges, if result.newMutation then "NEW " .. text else text, light, result.newMutation)
	end
	if fish.k then
		badge(badges, "KEPT", Kit.colors.white)
	end

	-- Rarity as a line of light between picture and text.
	local edge = Kit.line({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 289),
		Size = UDim2.new(1, 0, 0, 2),
		ZIndex = 3,
		Parent = card,
	}, rarity.color, 0)
	Kit.fade("ends").Parent = edge
	Kit.title({
		Text = string.upper(rarity.name),
		FontFace = Kit.fontLight,
		TextSize = 24,
		TextColor3 = rarity.color,
		Position = UDim2.fromOffset(0, 296),
		Size = UDim2.new(1, 0, 0, 30),
		Parent = card,
	})
	Kit.title({
		Text = string.upper(FishMath.fullName(fish)),
		TextSize = 42,
		TextWrapped = false,
		Position = UDim2.fromOffset(10, 322),
		Size = UDim2.new(1, -20, 0, 50),
		Parent = card,
	})
	local facts = {
		{ Format.weight(fish.w), Kit.colors.white },
		{ `{FishMath.length(fish)} cm`, Kit.colors.white },
		{ `{Format.commas(result.value)} coins`, Kit.colors.gold },
		{ `+{Format.commas(result.xp)} XP`, Kit.accents.sea },
	}
	local row = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 380),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = card,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 20),
		}),
	})
	for index, fact in facts do
		if index > 1 then
			Kit.line({ Size = UDim2.fromOffset(1, 22), LayoutOrder = index * 2, Parent = row }, nil, 0.7)
		end
		Kit.label({
			Text = fact[1],
			FontFace = Kit.fontStrong,
			TextSize = 25,
			TextColor3 = fact[2],
			TextWrapped = false,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = index * 2 + 1,
			Parent = row,
		})
	end

	local ok = Kit.button({
		Name = "Ok",
		Text = "Continue",
		TextSize = 26,
		Kind = "primary",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, if fish.k then 0 else 140, 1, -18),
		Size = UDim2.fromOffset(264, tall),
		Parent = card,
	}, close)
	if not fish.k then
		Kit.button({
			Name = "Keep",
			Text = "Keep",
			TextSize = 26,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, -140, 1, -18),
			Size = UDim2.fromOffset(264, tall),
			Parent = card,
		}, function()
			if Api.try("keep", { id = fish.u, keep = true }) and current == holder then
				close()
				Store.toast("Kept. Sell all will not touch it.", "good")
			end
		end)
	end

	if result.level then
		-- A brass plate on the top edge of the card.
		Kit.title({
			Name = "Level",
			Text = `LEVEL {result.level} REACHED`,
			TextSize = 28,
			TextColor3 = Kit.accents.brass,
			BackgroundColor3 = Kit.colors.paper,
			BackgroundTransparency = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(230, 48),
			ZIndex = 5,
			Parent = card,
		})
		local plate = card:FindFirstChild("Level") :: TextLabel
		Kit.corner(6).Parent = plate
		Kit.stroke(Kit.accents.brass, 0.1).Parent = plate
	end
	Kit.popIn(card)
	if celebrate then
		Kit.motes(stage, light, 26)
	end
	if celebrate and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = ok
	end
end

-- A short line in the middle of the screen, for news that needs no button.
local function flash(text: string, color: Color3)
	local label = Kit.title({
		Text = text,
		TextSize = 50,
		TextColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(600, 70),
		Parent = root,
	})
	local shadow = Kit.shade(label)
	Kit.popIn(label)
	local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.1)
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(shadow, info, { Transparency = 1 }):Play()
	task.delay(1.6, label.Destroy, label)
end

function CatchCard.show(result)
	close()
	local fish = result.fish
	local plain = Species.defs[fish.s].rarity == "common"
		and not result.isNew
		and not fish.m
		and not result.level
	if plain then
		small(result)
	else
		big(result)
	end
end

function CatchCard.start()
	root = Kit.screen("CatchCard", 30)
	Store.on("catch", CatchCard.show)
	Store.on("arrived", close)
	Store.on("escaped", function()
		close()
		flash("IT GOT AWAY", Kit.accents.ember)
	end)
	Store.on("fishing", function(state)
		if state and state.phase == "casting" then
			close()
		end
	end)
	Store.on("screen", function(name)
		if name then
			close()
		end
	end)
end

return CatchCard
