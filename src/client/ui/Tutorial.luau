-- Guides a new player, one short line at a time. It only reads real progress from the profile.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Gear = require(Shared.config.Gear)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Rail = require(script.Parent.Rail)
local Store = require(Client.Store)

local Tutorial = {}

local FIRST_CATCHES = 3
local EXPERIENCED_LEVEL = 5
local EXPERIENCED_CATCHES = 40

-- Returns the line to show and what to point at ("cast", "Shop" or "market"), or nil when there is nothing.
function Tutorial.step(data: any, phase: string): (string?, string?)
	if not data or data.level >= EXPERIENCED_LEVEL or data.stats.catches >= EXPERIENCED_CATCHES then
		return nil
	end
	for rodId in data.rods do
		if rodId ~= Gear.RODS[1] then
			return nil
		end
	end
	if phase == "reel" or phase == "monster" or phase == "landing" then
		return nil -- the fight explains itself
	end
	local catches = data.stats.catches
	if data.stats.sold == 0 and catches < FIRST_CATCHES then
		if phase == "waiting" or phase == "casting" then
			return "Wait for a bite..."
		elseif catches == 0 then
			return "Tap CAST to throw your line!", "cast"
		end
		return `Catch {FIRST_CATCHES} fish  ({catches}/{FIRST_CATCHES})`, "cast"
	end
	if data.stats.sold == 0 then
		if #data.fish == 0 then
			return "Catch a fish to sell.", "cast"
		end
		return "Sell your fish at the Fish Market!", "market"
	end
	local price = Gear.rods[Gear.RODS[2]].price
	if data.coins >= price then
		return "Buy a better rod in the Shop!", "Shop"
	end
	local text = `Save {price} coins for a better rod  ({data.coins}/{price})`
	return text, if #data.fish >= data.bagSize then "market" else nil
end

local function arrow(parent: Instance, position: UDim2, rotation: number): Frame
	local holder = Kit.make("Frame", {
		Name = "Pointer",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(52, 52),
		Rotation = rotation,
		ZIndex = 10,
		Parent = parent,
	})
	Kit.glow({ Size = UDim2.fromScale(1.7, 1.7), Parent = holder }, Kit.colors.ink, 0.7)
	Kit.icon(holder, "down", 52, Kit.accents.brass)
	Kit.pulse(holder, 1.12)
	return holder
end

-- A brass rim around a menu button, so the arrow cannot be read as pointing at its neighbour.
local function rim(button: GuiObject): Frame
	local frame = Kit.make("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
		Parent = button,
	}, { Kit.corner(8), Kit.stroke(Kit.accents.brass, 0, 2) })
	return frame
end

local function nearestMarket(from: Vector3): BasePart?
	local best, distance = nil, math.huge
	for _, part in CollectionService:GetTagged("Market") do
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
			local away = (part.Position - from).Magnitude
			if away < distance then
				best, distance = part, away
			end
		end
	end
	return best
end

function Tutorial.start()
	local player = Players.LocalPlayer
	local root = Kit.screen("Tutorial", 6)
	local line = Kit.glass({
		Name = "Line",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(540, 60),
		BackgroundTransparency = 0.14,
		Visible = false,
		Parent = root,
	})
	local edge = Kit.line({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, -20, 0, 2),
		Parent = line,
	}, Kit.accents.brass, 0)
	Kit.fade("ends").Parent = edge
	local text = Kit.label({
		Text = "",
		FontFace = Kit.fontStrong,
		TextSize = 24,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Parent = line,
	})

	local pointer: Frame? = nil
	local pointed: string? = nil
	local highlight: Frame? = nil
	local marker: BillboardGui? = nil
	local beam: Beam? = nil
	local from: Attachment? = nil
	local to: Attachment? = nil

	local function clearMarket()
		for _, item in { marker, beam, from, to } do
			(item :: any):Destroy()
		end
		marker, beam, from, to = nil, nil, nil, nil
	end

	-- The character respawns and market stalls stream in and out, so this is repeated while it is needed.
	local function guideToMarket()
		local character = player and player.Character
		local body = character and character:FindFirstChild("HumanoidRootPart")
		local market = body and nearestMarket(body.Position)
		if not body or not market then
			clearMarket()
			return
		end
		if marker and marker.Adornee == market and from and from.Parent == body then
			return
		end
		clearMarket()
		local billboard = Kit.make("BillboardGui", {
			Name = "MarketMarker",
			Adornee = market,
			Size = UDim2.fromOffset(160, 110),
			StudsOffsetWorldSpace = Vector3.new(0, 10, 0),
			AlwaysOnTop = true,
			ResetOnSpawn = false,
			Parent = player:WaitForChild("PlayerGui"),
		})
		Kit.shade(Kit.title({
			Text = "SELL HERE",
			TextSize = 26,
			Size = UDim2.new(1, 0, 0, 32),
			Parent = billboard,
		}))
		arrow(billboard, UDim2.new(0.5, 0, 0, 66), 0)
		marker = billboard
		from = Kit.make("Attachment", { Parent = body })
		to = Kit.make("Attachment", { Position = Vector3.new(0, 2, 0), Parent = market })
		beam = Kit.make("Beam", {
			Attachment0 = from,
			Attachment1 = to,
			Color = ColorSequence.new(Kit.accents.brass),
			Transparency = NumberSequence.new(0.5),
			Width0 = 0.35,
			Width1 = 0.35,
			FaceCamera = true,
			LightEmission = 0.4,
			Parent = body,
		})
	end

	local function point(target: string?)
		local button = if target and target ~= "market" then Hud.targets[target] else nil
		if pointed ~= target or (button and not pointer) then
			if pointer then
				pointer:Destroy()
				pointer = nil
			end
			if highlight then
				highlight:Destroy()
				highlight = nil
			end
			pointed = target
			if button then
				highlight = if target ~= "cast" then rim(button) else nil
				-- On top of the cast button. For the menu: right of the whole strip, so no other button covers it.
				local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
				pointer = if target == "cast"
					then arrow(button, UDim2.new(0.5, 0, 0, -40), 0)
					else arrow(
						root,
						UDim2.fromOffset(
							Rail.right(touch) + 34,
							button.Position.Y.Offset + button.Size.Y.Offset / 2
						),
						90
					)
			end
		end
	end

	local function update()
		local state = Store.get("fishing")
		local message, target = Tutorial.step(Store.get("profile"), if state then state.phase else "idle")
		local open = Store.get("screen") ~= nil
		line.Visible = message ~= nil and not open
		text.Text = message or ""
		point(if open then nil else target)
		if target == "market" then
			guideToMarket()
		else
			clearMarket()
		end
	end

	Store.observe("profile", update)
	Store.on("fishing", update)
	Store.on("screen", update)
	task.spawn(function()
		while true do
			task.wait(1)
			update()
		end
	end)
end

return Tutorial
