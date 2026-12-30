-- Titles above every head (attribute "Title") and a gold name plate for VIPs (attribute "Vip").
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Kit = require(script.Parent.Parent.ui.Kit)
local Zones = require(Shared.config.Zones)

local Titles = {}

local RANGE = 60
local NAME = "TitleTag"

local colors = {}
for _, def in Zones.defs do
	colors[def.title] = def.color
end

local hidden = setmetatable({}, { __mode = "k" }) -- humanoids whose default name we replaced

local function build(head: BasePart): BillboardGui
	local gui = Kit.make("BillboardGui", {
		Name = NAME,
		Size = UDim2.fromOffset(240, 62),
		SizeOffset = Vector2.new(0, 0.5),
		MaxDistance = RANGE,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Adornee = head,
	})
	Kit.shade(Kit.title({
		Name = "Title",
		TextSize = 20,
		Size = UDim2.new(1, 0, 0, 24),
		Parent = gui,
	}))
	-- Dark glass with a brass edge and brass letters.
	local plate = Kit.make("TextLabel", {
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		BackgroundColor3 = Kit.colors.paper,
		BackgroundTransparency = 0.2,
		FontFace = Kit.fontStrong,
		TextSize = 18,
		TextColor3 = Kit.colors.gold,
		Visible = false,
		Parent = gui,
	}, { Kit.corner(4), Kit.stroke(Kit.accents.brass, 0.2) })
	Kit.make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = plate,
	})
	gui.Parent = head
	return gui
end

local function update(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local title = player:GetAttribute("Title")
	title = if type(title) == "string" then title else ""
	local vip = player:GetAttribute("Vip") == true
	local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
	if humanoid then
		if vip and not hidden[humanoid] then
			hidden[humanoid] = humanoid.DisplayDistanceType
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		elseif not vip and hidden[humanoid] then
			humanoid.DisplayDistanceType = hidden[humanoid]
			hidden[humanoid] = nil
		end
	end

	local gui = head:FindFirstChild(NAME) :: BillboardGui?
	if title == "" and not vip then
		if gui then
			gui:Destroy()
		end
		return
	end
	gui = gui or build(head)
	local label = (gui :: any).Title :: TextLabel
	local plate = (gui :: any).Plate :: TextLabel
	-- The plate replaces the default name; without it the title has to float above that name.
	gui.StudsOffsetWorldSpace = Vector3.new(0, if vip then 0.9 else 1.7, 0)
	label.Position = UDim2.fromOffset(0, if vip then 0 else 38)
	label.Text = title
	label.TextColor3 = (colors[title] or Kit.accents.sea):Lerp(Kit.colors.white, 0.35)
	plate.Visible = vip
	plate.Text = player.DisplayName
end

function Titles.start()
	-- Polling covers respawns, streaming and attribute changes in one place; a server holds only 8 players.
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				update(player)
			end
			task.wait(0.5)
		end
	end)
end

return Titles
