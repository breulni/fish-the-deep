-- Runs one fishing round on this device: aim, cast, wait, reel. Knows nothing about how it looks.
-- Store "fishing" = { phase = "idle"|"casting"|"waiting"|"reel"|"landing", target }. Views read Fishing.sim live.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Api)
local ReelSim = require(Shared.ReelSim)
local Store = require(script.Parent.Store)
local Zones = require(Shared.config.Zones)

local Fishing = {}
Fishing.sim = nil :: any -- the running ReelSim state, nil outside a fight
Fishing.holding = false

local MAX_CAST = 70
local player = Players.LocalPlayer
local toggles, accumulator, lastHolding = {}, 0, false

local function setPhase(phase: string, target: Vector3?)
	Store.set("fishing", { phase = phase, target = target })
end

local function phase(): string
	local state = Store.get("fishing")
	return if state then state.phase else "idle"
end

local ray = RaycastParams.new()
ray.IgnoreWater = false

local function rootPart(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The same check the server does, so a cast from here is almost never refused.
local function isWater(point: Vector3): Vector3?
	local root = rootPart()
	local zoneId, surface = Zones.at(point)
	if not root or not zoneId or not surface then
		return nil
	end
	local target = Vector3.new(point.X, surface, point.Z)
	if (target - root.Position).Magnitude > MAX_CAST then
		return nil
	end
	ray.FilterDescendantsInstances = { player.Character :: any }
	local hit = workspace:Raycast(target + Vector3.new(0, 9, 0), Vector3.new(0, -14, 0), ray)
	return if hit and hit.Material == Enum.Material.Water then target else nil
end

-- Finds water straight ahead of the camera, then a little to the sides, then all around.
function Fishing.aimAhead(): Vector3?
	local root = rootPart()
	if not root then
		return nil
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else root.CFrame.LookVector
	for _, angle in { 0, 20, -20, 40, -40, 70, -70, 110, -110, 150, -150, 180 } do
		local direction = CFrame.Angles(0, math.rad(angle), 0) * flat
		for _, distance in { 30, 38, 22, 48, 15, 58 } do
			local target = isWater(root.Position + direction * distance)
			if target then
				return target
			end
		end
	end
	return nil
end

-- Where a screen position (mouse) touches the water, limited to the reach of the rod.
function Fishing.aimAt(screen: Vector2): Vector3?
	local root = rootPart()
	if not root then
		return nil
	end
	local view = workspace.CurrentCamera:ViewportPointToRay(screen.X, screen.Y)
	local _, surface = Zones.at(root.Position)
	if not surface or view.Direction.Y > -0.01 then
		return nil
	end
	local point = view.Origin + view.Direction * ((surface - view.Origin.Y) / view.Direction.Y)
	local offset = (point - root.Position) * Vector3.new(1, 0, 1)
	if offset.Magnitude > 55 then
		point = root.Position + offset.Unit * 55
	end
	return isWater(point)
end

function Fishing.cast(target: Vector3?)
	if phase() ~= "idle" then
		return
	end
	target = target or Fishing.aimAhead()
	if not target then
		Store.toast("No water in reach. Walk closer to the edge.", "bad")
		return
	end
	setPhase("casting", target)
	local ok, result = Api.request("cast", { target = target })
	if phase() ~= "casting" then
		return -- the bite was faster than the answer
	end
	if ok then
		setPhase("waiting", target)
	else
		setPhase("idle")
		Store.toast(result, "bad")
		Store.set("castRefused", result)
	end
end

function Fishing.cancel()
	if phase() == "waiting" then
		setPhase("idle")
		Api.request("cancelCast")
	end
end

-- The one big button: casts when idle, reels in early while waiting.
function Fishing.primary(target: Vector3?)
	local now = phase()
	if now == "idle" then
		Fishing.cast(target)
	elseif now == "waiting" then
		Fishing.cancel()
	end
end

local function finish()
	local sim = Fishing.sim
	Fishing.sim = nil
	setPhase("landing")
	if sim.outcome == "lost" then
		Store.set("escaped", os.clock())
	end
	local ok, result = Api.request("reel", { steps = sim.step, toggles = toggles })
	setPhase("idle")
	if ok and result.caught then
		Store.set("catch", result)
	elseif sim.outcome == "won" then
		Store.toast("The line snapped. Try again!", "bad")
	end
end

local function step(dt: number)
	local sim = Fishing.sim
	if not sim then
		return
	end
	-- A frozen window simply continues where it stopped.
	accumulator = math.min(accumulator + dt, 0.25)
	while accumulator >= ReelSim.STEP and not sim.outcome do
		accumulator -= ReelSim.STEP
		if Fishing.holding ~= lastHolding then
			lastHolding = Fishing.holding
			table.insert(toggles, sim.step + 1)
		end
		ReelSim.step(sim, lastHolding)
	end
	if sim.outcome then
		task.spawn(finish)
	end
end

function Fishing.start()
	setPhase("idle")
	Store.on("bite", function(bite)
		Store.set("screen", nil) -- an open screen would hide the fight and block the touch button
		local state = Store.get("fishing")
		toggles, accumulator, lastHolding = {}, -0.35, false -- a short moment to get ready
		Fishing.sim = ReelSim.new(bite.params, bite.seed)
		setPhase("reel", state and state.target)
	end)
	Store.on("reelTimeout", function()
		Fishing.sim = nil
		setPhase("idle")
	end)
	RunService.RenderStepped:Connect(step)
end

return Fishing
