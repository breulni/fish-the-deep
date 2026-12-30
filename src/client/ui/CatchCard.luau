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

local function badge(parent: Instance, text: string, color: Color3)
	Kit.make("TextLabel", {
		Text = text,
		FontFace = Kit.fontBold,
		TextSize = 24,
		TextColor3 = Kit.colors.white,
		BackgroundColor3 = color,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 36),
		Parent = parent,
	}, {
		Kit.corner(12),
		Kit.stroke(),
		Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		Kit.make("UIStroke", { Color = Kit.colors.ink, Thickness = 2 }),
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
		Size = UDim2.fromOffset(400, 100),
		Parent = root,
	})
	FishIcon.new(
		{ Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(110, 88), Parent = card },
		fish.s,
		{ mutation = fish.m }
	)
	Kit.title({
		Text = FishMath.fullName(fish),
		TextSize = 28,
		TextColor3 = rarity.color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(124, 14),
		Size = UDim2.new(1, -132, 0, 34),
		Parent = card,
	})
	Kit.title({
		Text = `{Format.weight(fish.w)}   Worth {Format.commas(result.value)} coins`
			.. (if result.record then "   RECORD!" else ""),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(124, 52),
		Size = UDim2.new(1, -132, 0, 30),
		Parent = card,
	})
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
			BackgroundTransparency = 0.5,
			Parent = holder,
		})
	end
	local card = Kit.glass({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, if result.level then 26 else 0),
		Size = UDim2.fromOffset(500, 486),
		BackgroundTransparency = 0.04,
		BackgroundColor3 = Kit.colors.paper,
		Parent = holder,
	})
	local edge = card:FindFirstChildOfClass("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency = rarity.color, 5, 0

	Kit.title({
		Text = string.upper(rarity.name),
		TextSize = 30,
		TextColor3 = rarity.color,
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.new(1, 0, 0, 34),
		Parent = card,
	})
	local stage = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.ink,
		BackgroundTransparency = 0.35,
		Position = UDim2.fromOffset(20, 48),
		Size = UDim2.new(1, -40, 0, 188),
		ClipsDescendants = true,
		Parent = card,
	}, { Kit.corner(18) })
	if celebrate then
		Kit.rays(stage, rarity.color, 420)
	end
	FishIcon.new(
		{ Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = stage },
		fish.s,
		{ mutation = fish.m, spin = not GuiService.ReducedMotionEnabled }
	)
	Kit.title({
		Text = FishMath.fullName(fish),
		TextSize = 36,
		TextScaled = false,
		Position = UDim2.fromOffset(10, 242),
		Size = UDim2.new(1, -20, 0, 42),
		Parent = card,
	})
	Kit.title({
		Text = `{Format.weight(fish.w)}   {FishMath.length(fish)} cm`,
		TextSize = 24,
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(0, 284),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = card,
	})
	Kit.title({
		Text = `{Format.commas(result.value)} coins   +{Format.commas(result.xp)} XP`,
		TextSize = 28,
		TextColor3 = Kit.colors.gold,
		Position = UDim2.fromOffset(0, 312),
		Size = UDim2.new(1, 0, 0, 32),
		Parent = card,
	})

	local badges = Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 348),
		Size = UDim2.new(1, 0, 0, 36),
		Parent = card,
	}, {
		Kit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
		}),
	})
	if result.isNew then
		badge(badges, "NEW!", Kit.colors.green)
	end
	if result.record then
		badge(badges, "RECORD!", Kit.colors.orange)
	end
	if fish.m then
		local text = string.upper(Mutations.defs[fish.m].name)
		badge(badges, if result.newMutation then "NEW " .. text else text, Kit.colors.purple)
	end
	if fish.k then
		badge(badges, "KEPT", Kit.colors.blue)
	end

	local ok = Kit.button({
		Name = "Ok",
		Text = "OK",
		TextSize = 32,
		Color = Kit.colors.green,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, if fish.k then 0 else 105, 1, -10),
		Size = UDim2.fromOffset(200, 86),
		Parent = card,
	}, close)
	if not fish.k then
		Kit.button({
			Name = "Keep",
			Text = "Keep",
			TextSize = 32,
			Color = Kit.colors.blue,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, -105, 1, -10),
			Size = UDim2.fromOffset(200, 86),
			Parent = card,
		}, function()
			if Api.try("keep", { id = fish.u, keep = true }) and current == holder then
				close()
				Store.toast("Kept. Sell all will not touch it.", "good")
			end
		end)
	end

	if result.level then
		local banner = Kit.title({
			Text = `LEVEL UP!  Level {result.level}`,
			TextSize = 40,
			TextColor3 = Kit.colors.glow,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0.5, -222),
			Size = UDim2.fromOffset(500, 50),
			Parent = holder,
		})
		Kit.pulse(banner, 1.08)
	end
	Kit.popIn(card)
	if celebrate then
		Kit.confetti(holder, 40)
	end
	if celebrate and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = ok
	end
end

-- A short line in the middle of the screen, for news that needs no button.
local function flash(text: string, color: Color3)
	local label = Kit.title({
		Text = text,
		TextSize = 48,
		TextColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(600, 70),
		Parent = root,
	})
	Kit.popIn(label)
	local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.1)
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(label:FindFirstChildOfClass("UIStroke"), info, { Transparency = 1 }):Play()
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
		flash("It got away!", Kit.colors.orange)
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
