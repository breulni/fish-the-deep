-- Drives the boat of the local skipper: their computer owns the physics, so steering answers at once. The seat
-- turns keys, thumbstick and gamepad into Throttle and Steer by itself. Also shows foam behind every boat and hides
-- the seat prompts that make no sense right now.
-- Store "boat" = { model, skipper } while the local player sits on a boat, otherwise nil.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BoatModels = require(Shared.models.BoatModels)
local Store = require(Client.Store)

local BoatDriver = {}

local SLOW_TICK = 0.2
local FOAM_AT = 5 -- studs per second

local current -- { model, seat, skipper }
local driving -- { hull, drive, turning, top, speed, turn }

local function seatNow(): BasePart?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid.SeatPart else nil
end

local function forwardSpeed(hull: BasePart): number
	return hull.AssemblyLinearVelocity:Dot(hull.CFrame.LookVector)
end

local function stopDriving()
	if driving then
		driving.drive.PlaneVelocity = Vector2.zero
		driving.turning.AngularVelocity = Vector3.zero
		driving = nil
	end
end

local function startDriving(model: Model)
	local hull = model.PrimaryPart
	local drive = hull and hull:FindFirstChild("Drive")
	local turning = hull and hull:FindFirstChild("Turn")
	if hull and drive and turning then
		driving = {
			hull = hull,
			drive = drive,
			turning = turning,
			top = BoatModels.topSpeed(model:GetAttribute("BoatId") :: string),
			speed = forwardSpeed(hull),
			turn = 0,
		}
	end
end

local function watchSeat()
	local seat = seatNow()
	if seat == (current and current.seat) then
		return
	end
	stopDriving()
	current = nil
	local model = seat and seat.Parent
	if seat and model and model:IsA("Model") and model:HasTag(BoatModels.TAG) then
		current = { model = model, seat = seat, skipper = seat:IsA("VehicleSeat") }
	end
	Store.set("boat", current)
end

local function step(dt: number)
	watchSeat()
	if not current or not current.skipper then
		return
	end
	if not driving then
		startDriving(current.model) -- may take a moment while the boat streams in
		if not driving then
			return
		end
	end
	local seat, hull = current.seat :: VehicleSeat, driving.hull
	-- Nobody sails away from a sea monster.
	local held = Store.get("monster") ~= nil
	local throttle = if held then 0 else seat.ThrottleFloat
	local steer = if held then 0 else seat.SteerFloat
	BoatModels.drive(driving, throttle, steer, driving.top, forwardSpeed(hull), dt)
	local look = hull.CFrame.LookVector * Vector3.new(1, 0, 1)
	local velocity = BoatModels.keepInside(hull.Position, look.Unit * driving.speed)
	driving.drive.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	driving.turning.AngularVelocity = Vector3.new(0, driving.turn, 0)
end

local function foam(model: Model)
	local hull = model.PrimaryPart
	if not hull then
		return
	end
	local speed = hull.AssemblyLinearVelocity.Magnitude
	local most = if model:GetAttribute("Wake") then 60 else 30 -- a skin has a closed trail, also at full speed
	for _, point in hull:GetChildren() do
		local emitter = point.Name == "WakePoint" and point:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			emitter.Rate = if speed > FOAM_AT then math.min(speed * most / 60, most) else 0
		end
	end
end

-- Seats that are taken have no prompt. Aboard, only the free wheel is interesting.
local function prompts(model: Model)
	local mine = current ~= nil and current.model == model
	for _, seat in model:GetChildren() do
		local prompt = seat:FindFirstChild("SeatPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			local free = (seat :: any).Occupant == nil
			prompt.Enabled = free and (not mine or (seat:IsA("VehicleSeat") and not current.skipper))
		end
	end
end

function BoatDriver.start()
	RunService.PreSimulation:Connect(step)
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited < SLOW_TICK then
			return
		end
		waited = 0
		for _, model in CollectionService:GetTagged(BoatModels.TAG) do
			if model:IsA("Model") then
				foam(model)
				prompts(model)
			end
		end
	end)
end

return BoatDriver
