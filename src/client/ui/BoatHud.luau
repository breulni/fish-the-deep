-- Boat controls between the quest tracker and the cast button: crew, speed and "Leave boat" while seated, or one
-- button to call your boat when you stand near a dock.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Client = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(Client.Api)
local BoatModels = require(Shared.models.BoatModels)
local Kit = require(script.Parent.Kit)
local Store = require(Client.Store)

local BoatHud = {}

local CALL_RANGE = 90 -- a little less than the server allows
local FAR_BOAT = 150
local TOP = 316
local CREW_PERCENT = 5

local player = Players.LocalPlayer

local function crewText(): string
	local crew = player:GetAttribute("Crew") or 1
	if crew < 2 then
		return "Crew 1: invite a friend"
	end
	return string.format("Crew %d: +%d%% XP", crew, (crew - 1) * CREW_PERCENT)
end

local function ownBoatNear(position: Vector3): boolean
	if not player:GetAttribute("BoatOut") then
		return false
	end
	for _, model in CollectionService:GetTagged(BoatModels.TAG) do
		if model:GetAttribute("OwnerId") == player.UserId and model:IsA("Model") then
			return (model:GetPivot().Position - position).Magnitude < FAR_BOAT
		end
	end
	return false -- sailed out of sight, calling brings it here
end

-- Near a dock, or swimming around without a boat.
local function wantsBoat(): boolean
	local profile, fishing = Store.get("profile"), Store.get("fishing")
	if not profile or next(profile.boats) == nil or (fishing and fishing.phase ~= "idle") then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if
		not humanoid
		or not root
		or humanoid.Health <= 0
		or humanoid.SeatPart
		or ownBoatNear(root.Position)
	then
		return false
	end
	if root.Position.Y < -100 then
		return false -- the deep areas have no boats
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		return true
	end
	for _, dock in CollectionService:GetTagged("BoatDock") do
		if dock:IsA("BasePart") and (dock.Position - root.Position).Magnitude < CALL_RANGE then
			return true
		end
	end
	return false
end

function BoatHud.start()
	local root = Kit.screen("BoatHud", 5)
	local aboard = Kit.make("Frame", {
		Name = "Aboard",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, TOP),
		Size = UDim2.fromOffset(390, 88),
		Visible = false,
		Parent = root,
	})
	local card = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paper,
		BackgroundTransparency = 0.15,
		Size = UDim2.fromOffset(224, 88),
		Parent = aboard,
	}, { Kit.corner(18), Kit.stroke() })
	local crew = Kit.label({
		Name = "Crew",
		TextSize = 22,
		TextColor3 = Kit.colors.glow,
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 48),
		Parent = card,
	})
	local speed = Kit.label({
		Name = "Speed",
		TextSize = 22,
		Position = UDim2.fromOffset(10, 54),
		Size = UDim2.new(1, -20, 0, 28),
		Parent = card,
	})
	Kit.button({
		Name = "Leave",
		Text = "Leave boat",
		Color = Kit.colors.orange,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(156, 88),
		Parent = aboard,
	}, function()
		Api.try("leaveBoat")
	end)
	local call = Kit.button({
		Name = "Call",
		Text = "Call your boat",
		Color = Kit.colors.green,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, TOP),
		Size = UDim2.fromOffset(230, 88),
		Visible = false,
		Parent = root,
	}, function()
		Api.try("spawnBoat")
	end)

	local function refresh()
		local boat = Store.get("boat")
		aboard.Visible = boat ~= nil
		call.Visible = boat == nil and wantsBoat()
		if boat then
			crew.Text = crewText()
			local hull = boat.model.PrimaryPart
			local moving = if hull then hull.AssemblyLinearVelocity.Magnitude else 0
			speed.Text = string.format("Speed %d", math.round(moving))
		end
	end
	Store.on("boat", refresh)
	player:GetAttributeChangedSignal("Crew"):Connect(refresh)
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.3)
		end
	end)
end

return BoatHud
