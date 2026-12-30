-- Guides a new player, one short line at a time. It only reads real progress from the profile.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Gear = require(Shared.config.Gear)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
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
	if phase == "reel" or phase == "landing" then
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
		Size = UDim2.fromOffset(60, 60),
		Rotation = rotation,
		ZIndex = 10,
		Parent = parent,
	})
	-- A shaft and two slanted strokes for the tip, pointing down before rotation.
	local function stroke(x: number, y: number, width: number, height: number, turn: number)
		Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, height),
			Rotation = turn,
			BackgroundColor3 = Kit.colors.gold,
			ZIndex = 11,
			Parent = holder,
		}, { Kit.corner(7) })
	end
	stroke(30, 25, 16, 46, 0)
	stroke(19, 39, 16, 40, -45)
	stroke(41, 39, 16, 40, 45)
	Kit.pulse(holder, 1.3)
	return holder
end

-- A gold rim around a menu button, so the arrow cannot be read as pointing at its neighbour.
local function rim(button: GuiObject): Frame
	local edge = Kit.stroke(Kit.colors.gold, 6)
	local frame = Kit.make("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
		Parent = button,
	}, { Kit.corner(16), edge })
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
		Size = UDim2.fromOffset(520, 60),
		Visible = false,
		Parent = root,
	})
	local edge = line:FindFirstChildOfClass("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency = Kit.colors.gold, 3, 0
	local text = Kit.title({ Text = "", TextSize = 26, Size = UDim2.fromScale(1, 1), Parent = line })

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
		Kit.title({ Text = "SELL HERE", TextSize = 26, Size = UDim2.new(1, 0, 0, 32), Parent = billboard })
		arrow(billboard, UDim2.new(0.5, 0, 0, 72), 0)
		marker = billboard
		from = Kit.make("Attachment", { Parent = body })
		to = Kit.make("Attachment", { Position = Vector3.new(0, 2, 0), Parent = market })
		beam = Kit.make("Beam", {
			Attachment0 = from,
			Attachment1 = to,
			Color = ColorSequence.new(Kit.colors.gold),
			Transparency = NumberSequence.new(0.35),
			Width0 = 0.8,
			Width1 = 0.8,
			FaceCamera = true,
			LightEmission = 0.6,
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
				-- On top of the cast button. For the menu: right of both columns, so no other button covers it.
				pointer = if target == "cast"
					then arrow(button, UDim2.new(0.5, 0, 0, -44), 0)
					else arrow(
						root,
						UDim2.fromOffset(254, button.Position.Y.Offset + button.Size.Y.Offset / 2),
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
