-- The four boats, plus how a boat handles. Models face -Z; the pivot is the middle of the boat at floating height.
-- The whole boat is one rigid assembly around "Hull", held level and at one height by constraints, so waves,
-- passengers and collisions can never flip or sink it. Hull, bow and walls are simple invisible shapes; what people
-- see is the joinery from assets/Gear<Name>, which never touches the physics. Colours are in boats/Paint.
-- Handling lives here because the skipper's client drives with it and the server checks against the same limits.
local Shared = script.Parent.Parent
local Gear = require(Shared.config.Gear)
local Finish = require(script.Parent.Finish)
local Paint = require(script.Parent.boats.Paint)
local Skins = require(Shared.config.Skins)
local Zones = require(Shared.config.Zones)

local BoatModels = {}

BoatModels.FLOAT_Y = 0.4 -- height of the pivot above the water; the deck is 1.3 higher
BoatModels.DECK = 1.3
BoatModels.TAG = "Boat"
-- Where boats may sail: the playable sea, with some water left behind the first and the last zone.
BoatModels.SEA = {
	minX = -Zones.HALF_WIDTH,
	maxX = Zones.HALF_WIDTH,
	minZ = -(#Zones.ORDER - 1) * Zones.SPACING - 340,
	maxZ = 340,
}

-- helm: Z of the skipper seat. side: Z of the two side seats. front: Z of the bow seat. The joinery was made to
-- these sizes (tools/studio/gear), so change them together. look: the model in assets. chairs: seats with a chair
-- from the mesh library; the other seats have a bench in the joinery.
BoatModels.specs = {
	Skiff = {
		width = 12,
		length = 24,
		bow = 7,
		helm = 1.5,
		side = 6.5,
		front = -5,
		look = "GearSkiff",
		chairs = {},
	},
	ReefRunner = {
		width = 13,
		length = 26,
		bow = 9,
		helm = 2,
		side = 7.2,
		front = -5.6,
		look = "GearReef",
		chairs = { 1 },
	},
	KelpCutter = {
		width = 14.5,
		length = 28,
		bow = 9,
		helm = 2,
		side = 8.2,
		front = -6.4,
		look = "GearKelp",
		chairs = {},
	},
	AbyssCruiser = {
		width = 16,
		length = 30,
		bow = 11,
		helm = 2.5,
		side = 9,
		front = -6.5,
		look = "GearAbyss",
		chairs = { 1, 2, 3, 4 },
	},
}

type Build = { model: Model, hull: Part, spec: any, colors: any }

-- Welds a piece to the hull. Only the hull has mass, so nothing here changes how the boat floats.
local function weld(b: Build, part: BasePart, at: CFrame)
	part.Anchored = false
	part.Massless = true
	part.CanTouch = false
	part.CFrame = at
	part.Parent = b.model
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = b.hull, part
	joint.Parent = part
end

-- A simple shape that people walk on or bump into. Nobody sees it.
local function solid(b: Build, name: string, size: Vector3, at: CFrame, class: string?)
	local part = Instance.new(class or "Part") :: BasePart
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.CastShadow = false
	weld(b, part, at)
end

local function wall(b: Build, from: Vector3, to: Vector3)
	local size = Vector3.new(0.6, 1.1, (to - from).Magnitude)
	solid(b, "Wall", size, CFrame.lookAt((from + to) / 2, to))
end

local function shell(b: Build)
	local spec = b.spec
	local width, deck = spec.width, BoatModels.DECK
	local half = spec.length / 2
	local back = -half + spec.bow -- where the bow starts
	-- The deck in the bow: two wedges lying on their side.
	local low, long, wide = -1.3, spec.bow - 0.7, width - 1
	for _, side in { -1, 1 } do
		local at = Vector3.new(side * wide / 4, (low + deck) / 2, back - long / 2)
		local lying = CFrame.fromMatrix(at, Vector3.new(0, -side, 0), Vector3.new(side, 0, 0), Vector3.zAxis)
		solid(b, "Bow", Vector3.new(deck - low, wide / 2, long), lying, "WedgePart")
	end
	-- Low walls keep people aboard. The back is open in the middle, to walk on from a dock.
	local edge, top = width / 2 - 0.35, deck + 0.5
	for _, side in { -1, 1 } do
		wall(b, Vector3.new(side * edge, top, half), Vector3.new(side * edge, top, back))
		wall(b, Vector3.new(side * edge, top, back), Vector3.new(0, top, -half + 0.5))
		local stern = (width - 5) / 2
		local x = side * (2.5 + stern / 2)
		solid(b, "Wall", Vector3.new(stern, 1.1, 0.6), CFrame.new(x, top, half - 0.3))
	end
end

-- What people see: every piece knows its place on the boat through its pivot, and its paint through its role.
local function joinery(b: Build, skin: any)
	for _, source in Shared.assets[b.spec.look]:GetChildren() do
		if source:IsA("BasePart") then
			local part = source:Clone()
			local role = part:GetAttribute("role")
			part.Color = Finish.shade(b.colors[role], part:GetAttribute("shade"))
			part.Transparency = part:GetAttribute("transparency") or 0
			Finish.apply(part, role, skin)
			part.CastShadow = part.Transparency == 0 and not Paint.NO_SHADOW[role]
			part.CanCollide = false
			part.CanQuery = false
			weld(b, part, part.PivotOffset:Inverse())
			part.PivotOffset = CFrame.identity
		end
	end
	for index = 1, 2 do
		local spot = Shared.assets[b.spec.look]:FindFirstChild("Lamp" .. index)
		if spot then
			local point = Instance.new("Attachment")
			point.Name = "Lamp"
			point.Position = b.hull.CFrame:PointToObjectSpace(spot.Value)
			point.Parent = b.hull
			local light = Instance.new("PointLight")
			light.Color = b.colors.glow
			light.Range = if index == 1 then 26 else 16
			light.Brightness = if index == 1 then 1.1 else 0.8
			light.Shadows = false
			light.Parent = point
		end
	end
end

-- The seat itself is invisible; its top is 1.8 above the deck, as high as the benches and chairs.
local function seat(b: Build, index: number, at: CFrame)
	local skipper = index == 1
	local place = Instance.new(if skipper then "VehicleSeat" else "Seat") :: any
	place.Name = if skipper then "SkipperSeat" else "CrewSeat" .. index
	place.Size = Vector3.new(2.3, 0.5, 2.3)
	place.Transparency = 1
	place.CastShadow = false
	place.CanCollide = false
	place.CanQuery = false
	place:SetAttribute("Seat", index)
	if skipper then
		place.HeadsUpDisplay = false
	end
	weld(b, place, at * CFrame.new(0, 1.55, 0))
	-- People sit down through this prompt, not by walking into the seat: the server hands out every place.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SeatPrompt"
	prompt.ActionText = if skipper then "Steer" else "Sit"
	prompt.ObjectText = "Boat"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY -- X casts the line
	prompt.Parent = place
	if table.find(b.spec.chairs, index) then
		local chair = Shared.assets.Gear.GearChair:Clone() :: MeshPart
		chair.Name = "Chair"
		chair.Size = Vector3.new(2.5, 3.9, 2.6)
		chair.CanCollide = false
		chair.CanQuery = false
		weld(b, chair, at * CFrame.new(0, 1.95, 0.1))
	end
end

local FOAM = Color3.fromRGB(222, 234, 238) -- the same as in client/world/Effects
local TEXTURES = "rbxasset://textures/particles/"

local function curve(...: number): NumberSequence
	local values = { ... }
	local points = {}
	for i, value in values do
		points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), value)
	end
	return NumberSequence.new(points)
end

-- A function, because the unit tests have no particles.
local function wakeKinds(): { [string]: any }
	return {
		-- Thin foam that lies on the water, spreads and dissolves behind the boat.
		trail = {
			Texture = TEXTURES .. "smoke_main.dds",
			Lifetime = NumberRange.new(1.6, 2.8),
			Speed = NumberRange.new(0.02),
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-12, 12),
			Size = curve(1.2, 3, 4.6),
			Transparency = curve(0.5, 0.75, 1),
			LightInfluence = 1,
			EmissionDirection = Enum.NormalId.Top,
		},
		-- Drops that the bow throws aside.
		spray = {
			Texture = TEXTURES .. "sparkles_main.dds",
			Lifetime = NumberRange.new(0.3, 0.6),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(28, 28),
			Acceleration = Vector3.new(0, -34, 0),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = curve(-1.2, -0.3),
			Size = curve(0.22, 0.16, 0.08),
			Transparency = curve(0.1, 0.3, 1),
			LightInfluence = 0.8,
			EmissionDirection = Enum.NormalId.Top,
		},
	}
end

-- Every point has one emitter; BoatDriver raises its rate with the speed.
local function wake(b: Build)
	local width, half = b.spec.width, b.spec.length / 2
	local kinds = wakeKinds()
	local water = 0.28 - BoatModels.FLOAT_Y -- just above the waves
	for _, side in { -1, 1 } do
		for kind, at in
			{
				trail = Vector3.new(side * width * 0.3, water, half - 0.5),
				spray = Vector3.new(side * width * 0.24, water, -half + b.spec.bow * 0.55),
			}
		do
			local point = Instance.new("Attachment")
			point.Name = "WakePoint"
			local out = CFrame.new(at) * CFrame.Angles(0, 0, if kind == "spray" then side * -0.7 else 0)
			point.CFrame = b.hull.CFrame:ToObjectSpace(out)
			point.Parent = b.hull
			local emitter = Instance.new("ParticleEmitter") :: any
			emitter.Name = "Wake"
			emitter.Rate = 0
			emitter.Color = ColorSequence.new(FOAM)
			for key, value in kinds[kind] do
				emitter[key] = value
			end
			emitter.Parent = point
		end
	end
end

-- Constraints with their resting values. Only the skipper's client changes PlaneVelocity and AngularVelocity, so
-- the boat stops by itself as soon as the server takes over again.
local function float(hull: Part)
	local mass = hull:GetMass()
	local center = Instance.new("Attachment")
	center.Name = "Center"
	center.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.xAxis) -- its X axis points up
	center.Parent = hull

	local height = Instance.new("AlignPosition")
	height.Name = "Height"
	height.Mode = Enum.PositionAlignmentMode.OneAttachment
	height.Attachment0 = center
	height.ApplyAtCenterOfMass = true
	height.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	height.ForceRelativeTo = Enum.ActuatorRelativeTo.World
	height.MaxAxesForce = Vector3.new(0, mass * 4000, 0)
	height.Responsiveness = 25
	height.Position = Vector3.new(0, BoatModels.FLOAT_Y, 0)
	height.Parent = hull

	local level = Instance.new("AlignOrientation")
	level.Name = "Level"
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = center
	level.PrimaryAxisOnly = true -- keep upright, leave the heading free
	level.AlignType = Enum.AlignType.PrimaryAxisParallel
	level.CFrame = center.CFrame
	level.RigidityEnabled = true
	level.Parent = hull

	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = center
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	drive.PrimaryTangentAxis = Vector3.xAxis
	drive.SecondaryTangentAxis = Vector3.zAxis
	drive.ForceLimitsEnabled = true
	drive.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	drive.MaxForce = mass * 110
	drive.PlaneVelocity = Vector2.zero
	drive.Parent = hull

	local turn = Instance.new("AngularVelocity")
	turn.Name = "Turn"
	turn.Attachment0 = center
	turn.RelativeTo = Enum.ActuatorRelativeTo.World
	turn.MaxTorque = mass * 2500
	turn.AngularVelocity = Vector3.zero
	turn.Parent = hull
end

-- Unanchored; place it with PivotTo and give it a parent. Unknown skins fall back to the boat's own paint. The same
-- boat always has the same parts in the same order, whatever the skin: BoatService repaints a sailing boat with that.
function BoatModels.build(boatId: string, skinId: string?): Model
	local spec = BoatModels.specs[boatId]
	local skin = Skins.get("boat", skinId)
	local colors = Paint.colors(boatId, if skin then skin.colors else nil)
	local model = Instance.new("Model")
	model.Name = boatId
	model:SetAttribute("Skin", if skin then skin.id else nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- a boat without its seats or constraints is useless

	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Size = Vector3.new(spec.width - 1, 1.3 + BoatModels.DECK, spec.length - spec.bow)
	hull.CFrame = CFrame.new(0, (BoatModels.DECK - 1.3) / 2, spec.bow / 2)
	hull.PivotOffset = CFrame.new(0, 0, -spec.bow / 2)
	hull.Transparency = 1
	hull.CastShadow = false
	hull.TopSurface = Enum.SurfaceType.Smooth
	hull.BottomSurface = Enum.SurfaceType.Smooth
	hull.RootPriority = 100
	-- About as heavy as the water it pushes away, so the height constraint has little to fight.
	hull.CustomPhysicalProperties = PhysicalProperties.new(0.45, 0.4, 0, 1, 100)
	hull.Parent = model
	model.PrimaryPart = hull

	local b: Build = { model = model, hull = hull, spec = spec, colors = colors }
	shell(b)
	joinery(b, skin)
	local deck, side = BoatModels.DECK, spec.width / 2 - 3
	seat(b, 1, CFrame.new(0, deck, spec.helm))
	-- The crew looks out over the water, ready to fish.
	seat(b, 2, CFrame.new(-side, deck, spec.side) * CFrame.Angles(0, math.pi / 2, 0))
	seat(b, 3, CFrame.new(side, deck, spec.side) * CFrame.Angles(0, -math.pi / 2, 0))
	seat(b, 4, CFrame.new(0, deck, spec.front))
	wake(b)
	float(hull)
	model:SetAttribute("BoatId", boatId)
	return model
end

local REVERSE = 0.4
local TURN = 0.95 -- radians per second at speed

-- One step of driving. state = { speed, turn }; actual is the speed the boat really has, so pushing against a dock
-- does not store up a launch. Returns the same table.
function BoatModels.drive(
	state: any,
	throttle: number,
	steer: number,
	top: number,
	actual: number,
	dt: number
)
	throttle, steer = math.clamp(throttle, -1, 1), math.clamp(steer, -1, 1)
	local wanted = throttle * top * (if throttle < 0 then REVERSE else 1)
	local slowing = wanted == 0 or (wanted > 0) ~= (state.speed > 0)
	local change = top * (if wanted == 0 then 0.5 elseif slowing then 1.2 else 0.65) * dt
	state.speed += math.clamp(wanted - state.speed, -change, change)
	state.speed = math.clamp(state.speed, math.min(actual, 0) - 12, math.max(actual, 0) + 12)
	-- Always some turning, so a phone player can get away from a dock.
	local grip = math.clamp(math.abs(state.speed) / 14, 0.45, 1)
	state.turn += (-steer * TURN * grip - state.turn) * math.min(1, dt * 7)
	return state
end

-- Takes away the part of a velocity that would leave the sea.
function BoatModels.keepInside(position: Vector3, velocity: Vector3): Vector3
	local sea, x, z = BoatModels.SEA, velocity.X, velocity.Z
	if (position.X <= sea.minX and x < 0) or (position.X >= sea.maxX and x > 0) then
		x = 0
	end
	if (position.Z <= sea.minZ and z < 0) or (position.Z >= sea.maxZ and z > 0) then
		z = 0
	end
	return Vector3.new(x, 0, z)
end

function BoatModels.topSpeed(boatId: string): number
	return Gear.boats[boatId].speed
end

return BoatModels
