-- The sea monster in the world: it rises, leans, comes down, lies open and sinks. The one fighting this player follows
-- MonsterFight.sim step by step; the monsters of other players just sway and lunge now and then.
-- During your own fight this file also owns the camera and your character's leaps.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local Effects = require(script.Parent.Effects)
local MonsterFight = require(Client.MonsterFight)
local Monsters = require(Shared.config.Monsters)
local Sound = require(script.Parent.Sound)
local Store = require(Client.Store)

local MonsterView = {}

local SINK_SECONDS = 2.2
local LUNGE_STEPS = 14 -- the last part of the warning is the attack itself
local LEAP = 6.5 -- studs aside
local LEAP_HEIGHT = 3.2
local WARM, ALARM = Color3.fromRGB(255, 206, 120), Color3.fromRGB(255, 58, 40)
local localPlayer = Players.LocalPlayer
local random = Random.new()

type Pose = { side: number, up: number, near: number, pitch: number, yaw: number, roll: number }

local folder: Folder
local beasts = {} -- [Player] = beast
local flying = {} -- harpoons in the air
local shake = 0

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function build(id: string): (MeshPart?, PointLight?, SurfaceAppearance?)
	local def = Monsters.defs[id]
	local source = Shared.assets.Fish:FindFirstChild(def.mesh) :: MeshPart?
	if not source then
		warn("[MonsterView] no mesh for", id)
		return nil
	end
	local body = source:Clone()
	local size = body.Size
	body.Size = size * (def.length / math.max(size.X, size.Y, size.Z))
	body.Name = id
	body.Anchored = true
	body.CanCollide, body.CanTouch, body.CanQuery = false, false, false
	local skin = body:FindFirstChildOfClass("SurfaceAppearance")
	if skin then
		skin.Color = def.skin
		skin.EmissiveTint = def.glow
		skin.EmissiveStrength = 0.4
	end
	local lamp = Instance.new("PointLight")
	lamp.Color = def.glow
	lamp.Range = 34
	lamp.Brightness = 1.2
	lamp.Shadows = false
	lamp.Parent = body
	body.Parent = folder
	return body, lamp, skin
end

local function drop(player: Player)
	local beast = beasts[player]
	if beast then
		beasts[player] = nil
		beast.body:Destroy()
	end
end

local function rise(player: Player, id: string, at: Vector3)
	drop(player)
	local root = rootOf(player)
	local body, lamp, skin = build(id)
	if not body then
		return
	end
	local toward = if root then (root.Position - at) * Vector3.new(1, 0, 1) else Vector3.zAxis
	local distance = math.max(toward.Magnitude, 8)
	beasts[player] = {
		id = id,
		def = Monsters.defs[id],
		body = body,
		lamp = lamp,
		skin = skin,
		at = at,
		base = CFrame.lookAt(at, at + (if toward.Magnitude > 1 then toward else Vector3.zAxis)),
		distance = distance,
		age = 0,
		pose = { side = 0, up = -body.Size.Y - 6, near = 0, pitch = 40, yaw = 0, roll = 0 } :: Pose,
		flinch = 0,
		flash = 0,
		splashIn = 0,
		leaving = nil :: number?,
		roared = false,
		landed = 0,
		taken = 0,
		dodged = 0,
	}
end

local function splashAt(beast: any, side: number, near: number, scale: number)
	local point = beast.base * Vector3.new(-side, 0, -near)
	Effects.splash(Vector3.new(point.X, beast.at.Y, point.Z), scale)
end

-- What it does right now in its own fight. side is seen from the player: positive is to the right.
local function fightPose(beast: any, sim: any, t: number): (Pose, number)
	local reach = beast.distance
	local calm: Pose = {
		side = math.sin(t * 0.8) * 3.5,
		up = math.sin(t * 1.3) * 0.7,
		near = math.sin(t * 0.55) * 1.5,
		pitch = math.sin(t * 1.1) * 3,
		yaw = math.sin(t * 0.8 + 0.6) * 9,
		roll = math.sin(t * 0.8) * 4,
	}
	if sim.phase == "intro" then
		return calm, 2.4
	elseif sim.phase == "windup" then
		if sim.left <= LUNGE_STEPS then
			-- Down on its side and the middle, right in front of the player's feet.
			return {
				side = sim.side * 2.5,
				up = -beast.def.rise * 0.45,
				near = reach - (beast.def.gap or 9),
				pitch = -46,
				yaw = 0,
				roll = sim.side * 10,
			},
				13
		end
		local tension = 1 - sim.left / sim.length
		local tremble = math.sin(t * 38) * 0.35 * tension
		return {
			side = sim.side * (9 + 3 * tension) + tremble,
			up = -1 - 2 * tension,
			near = -3 - 3 * tension,
			pitch = 10 + 14 * tension,
			yaw = -sim.side * 16,
			roll = sim.side * (9 + 7 * tension),
		},
			7
	elseif sim.phase == "open" then
		return {
			side = sim.side * 5 + math.sin(t * 2) * 0.6,
			up = -beast.def.rise * 0.42 + math.sin(t * 2.4) * 0.5,
			near = reach * (beast.def.bow or 0.35),
			pitch = -20 + math.sin(t * 2.2) * 3,
			yaw = math.sin(t * 1.7) * 7,
			roll = sim.side * 15 + math.sin(t * 2.6) * 4,
		},
			5
	end
	return calm, 4
end

-- Without the sim of that player: sways, and lunges every few seconds.
local function distantPose(beast: any, t: number): (Pose, number)
	local cycle = t % 5
	local side = if t // 5 % 2 == 0 then 1 else -1
	if cycle > 3 and cycle < 4 then
		return { side = side * 10, up = 4, near = -5, pitch = 20, yaw = -side * 15, roll = side * 14 }, 5
	elseif cycle >= 4 and cycle < 4.3 then
		return {
			side = side * 2,
			up = -4,
			near = beast.distance - (beast.def.gap or 9),
			pitch = -44,
			yaw = 0,
			roll = side * 10,
		},
			11
	end
	return {
		side = math.sin(t * 0.8) * 3.5,
		up = math.sin(t * 1.3) * 0.7,
		near = 0,
		pitch = math.sin(t * 1.1) * 3,
		yaw = math.sin(t * 0.8) * 9,
		roll = math.sin(t * 0.8) * 4,
	},
		4
end

local function light(beast: any, sim: any)
	local color, strength = beast.def.glow, 0.15
	if sim and sim.phase == "windup" then
		local tension = 1 - sim.left / sim.length
		color, strength = beast.def.glow:Lerp(ALARM, math.min(tension * 2.5, 1)), 0.5 + 1.6 * tension
	elseif sim and sim.phase == "open" then
		color, strength = WARM, 0.9
	end
	strength += beast.flash * 3
	beast.lamp.Color, beast.lamp.Brightness = color, 1 + strength * 2
	if beast.skin then
		beast.skin.EmissiveTint, beast.skin.EmissiveStrength = color, strength
	end
end

local function throwHarpoon(from: Vector3, beast: any, heavy: boolean)
	local bolt = Instance.new("Part")
	bolt.Name = "Harpoon"
	bolt.Size = Vector3.new(0.16, 0.16, 3.4)
	bolt.Color = Color3.fromRGB(196, 190, 176)
	bolt.Material = Enum.Material.Metal
	bolt.Anchored = true
	bolt.CanCollide, bolt.CanTouch, bolt.CanQuery = false, false, false
	bolt.CastShadow = false
	bolt.Parent = folder
	table.insert(flying, { bolt = bolt, from = from, beast = beast, t = 0, heavy = heavy })
	Sound.playAt("swish", from)
end

local function flyHarpoons(dt: number)
	for index = #flying, 1, -1 do
		local shot = flying[index]
		shot.t += dt / 0.13
		local body = shot.beast.body
		local goal = if body.Parent
			then (body.CFrame * CFrame.new(0, body.Size.Y * 0.22, -body.Size.Z * 0.2)).Position
			else shot.from
		if shot.t >= 1 or not body.Parent then
			table.remove(flying, index)
			shot.bolt:Destroy()
			if body.Parent then
				shot.beast.flinch = if shot.heavy then 1 else 0.45
				shot.beast.flash = if shot.heavy then 1 else 0.4
				Effects.sparkle(
					goal,
					if shot.heavy then WARM else Color3.fromRGB(220, 236, 244),
					if shot.heavy then 26 else 9
				)
				Sound.playAt(
					"fightSplash",
					goal,
					if shot.heavy then 0.8 else 1.3,
					if shot.heavy then 1.6 else 1
				)
				if shot.heavy then
					Sound.playAt("creakRod", goal, 0.6)
				end
			end
		else
			local at = shot.from:Lerp(goal, shot.t)
			shot.bolt.CFrame = CFrame.lookAt(at, goal)
		end
	end
end

-- Things that happen once: a hit on it, a hit by it, a leap that worked.
local function events(beast: any, sim: any, root: BasePart?)
	if sim.landed ~= beast.landed then
		beast.landed = sim.landed
		if root then
			throwHarpoon(root.Position + Vector3.new(0, 1.6, 0), beast, sim.heavy)
		end
	end
	if sim.taken ~= beast.taken then
		beast.taken = sim.taken
		shake = 1
		splashAt(beast, 0, beast.distance - 5, 2.6)
		Sound.playAt("burst", beast.at, 0.75, 1.5)
		Sound.playAt("thunderNear", beast.at, 1.2, 0.5)
	elseif sim.dodged ~= beast.dodged then
		beast.dodged = sim.dodged
		shake = 0.45
		splashAt(beast, beast.side or 0, beast.distance - 6, 2.2)
		Sound.playAt("burst", beast.at, 0.95)
	end
	if sim.phase == "windup" and beast.warned ~= sim.dodged + sim.taken * 1000 + 1 then
		beast.warned = sim.dodged + sim.taken * 1000 + 1
		Sound.playAt("groan", beast.at, 1.5, 1.6)
	end
	beast.side = sim.side
end

local function blend(from: number, to: number, speed: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-speed * dt))
end

local function place(beast: any, sim: any, dt: number)
	beast.age += dt
	beast.flinch = math.max(beast.flinch - dt * 4, 0)
	beast.flash = math.max(beast.flash - dt * 5, 0)
	local goal: Pose, speed: number
	if beast.leaving then
		beast.leaving += dt
		local p = beast.leaving
		goal = if beast.won
			then { side = 6, up = -beast.body.Size.Y - 8, near = -6, pitch = 35, yaw = 40, roll = 65 }
			else { side = 0, up = -beast.body.Size.Y - 8, near = -8, pitch = -30, yaw = 0, roll = 0 }
		speed = if p < 0.35 and beast.won then 0.6 else 2.1
	elseif sim then
		goal, speed = fightPose(beast, sim, beast.age)
	else
		goal, speed = distantPose(beast, beast.age)
	end
	local pose: Pose = beast.pose
	for key in pose :: any do
		(pose :: any)[key] = blend((pose :: any)[key], (goal :: any)[key], speed, dt)
	end
	local def, body = beast.def, beast.body
	-- It turns around the point where it leaves the water, so its coils stay under when it leans.
	body.CFrame = beast.base
		* CFrame.new(-pose.side, pose.up, -pose.near + beast.flinch * 2)
		* CFrame.Angles(
			math.rad(def.rear + pose.pitch + beast.flinch * 12),
			math.rad(pose.yaw),
			math.rad(-pose.roll)
		)
		* CFrame.new(0, def.rise, 0)
	light(beast, sim)

	-- The water never lies still around it, and boils while it rises or goes down.
	beast.splashIn -= dt
	local moving = beast.leaving ~= nil or beast.age < 1.6
	if beast.splashIn <= 0 then
		beast.splashIn = if moving then 0.13 else 0.5
		local wide = body.Size.X * 0.35
		splashAt(
			beast,
			pose.side + random:NextNumber(-wide, wide),
			pose.near + random:NextNumber(-4, 5),
			if moving then random:NextNumber(1.4, 2.3) else 0.9
		)
	end
	if not beast.roared and beast.age > 0.25 then
		beast.roared = true
		Sound.playAt("burst", beast.at, 0.6, 1.6)
		Sound.playAt("groan", beast.at, 0.75, 2.4)
		Sound.playAt("thunderNear", beast.at, 0.8, 0.8)
	end
end

-- The camera stands behind the player and looks up at it. Returns true while it is in charge.
local held -- { root, home, jumped, anchored }

local function holdPlayer(root: BasePart, beast: any)
	local character = root.Parent :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seated = humanoid ~= nil and humanoid.SeatPart ~= nil
	held = { root = root, seated = seated, lean = 0, camera = nil :: CFrame? }
	if not seated then
		-- Standing still on a spot of its own: the leaps are drawn, so nobody can fall off a narrow pier.
		local toward = (beast.at - root.Position) * Vector3.new(1, 0, 1)
		held.home = CFrame.lookAt(
			root.Position,
			root.Position + (if toward.Magnitude > 1 then toward else Vector3.zAxis)
		)
		root.Anchored = true
		root.CFrame = held.home
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
end

local function releasePlayer()
	if not held then
		return
	end
	if not held.seated and held.root.Parent then
		held.root.CFrame = held.home
		held.root.Anchored = false
	end
	held = nil
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

local clearRay = RaycastParams.new()
clearRay.RespectCanCollide = true

local function direct(beast: any, sim: any, dt: number)
	local root: BasePart = held.root
	local lane = if sim then sim.lane else 0
	held.lean = blend(held.lean, lane, 14, dt)
	local toward = -beast.base.LookVector -- from the player to the monster
	local right = toward:Cross(Vector3.yAxis)
	local stand = if held.seated then root.Position else held.home.Position
	if not held.seated then
		local lift = 0
		if lane ~= 0 then
			lift = math.sin(math.clamp(sim.laneLeft / 40, 0, 1) * math.pi) * LEAP_HEIGHT
		end
		root.CFrame = (held.home + right * held.lean * LEAP + Vector3.new(0, lift, 0))
			* CFrame.Angles(0, 0, -math.rad(16) * held.lean)
	end
	local still = GuiService.ReducedMotionEnabled
	shake = math.max(shake - dt * 1.8, 0)
	local jolt = if still then 0 else shake * shake
	local eye = stand - toward * 14 + right * held.lean * LEAP * 0.55 + Vector3.new(0, 6.5, 0)
	-- A stall or mast behind the player must not fill the screen.
	clearRay.FilterDescendantsInstances = { root.Parent :: any, folder }
	local from = stand + Vector3.new(0, 3, 0)
	local blocked = workspace:Raycast(from, eye - from, clearRay)
	if blocked then
		eye = from + (eye - from) * math.max(blocked.Distance / (eye - from).Magnitude - 0.08, 0.2)
	end
	local focus = beast.at:Lerp(stand, 0.3) + Vector3.new(0, 10.5, 0) + right * beast.pose.side * 0.25
	local goal = CFrame.lookAt(eye, focus)
		* CFrame.Angles(0, 0, if still then 0 else -math.rad(2.5) * held.lean)
	held.camera = if held.camera then held.camera:Lerp(goal, 1 - math.exp(-9 * dt)) else goal
	local t = os.clock() * 31
	if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	end
	workspace.CurrentCamera.CFrame = held.camera
		* CFrame.new(math.noise(t, 1) * 2.4 * jolt, math.noise(t, 7) * 2.4 * jolt, 0)
		* CFrame.Angles(math.noise(t, 3) * 0.07 * jolt, 0, math.noise(t, 5) * 0.09 * jolt)
end

local function step(dt: number)
	dt = math.min(dt, 0.1)
	flyHarpoons(dt)
	for player, beast in beasts do
		local mine = player == localPlayer
		local sim = if mine then MonsterFight.sim else nil
		local root = if mine then rootOf(player) else nil
		if sim then
			events(beast, sim, root)
			if not held and root then
				holdPlayer(root, beast)
			end
		end
		place(beast, sim, dt)
		if mine and held then
			if held.root.Parent and (sim or beast.leaving and beast.leaving < 1.3) then
				direct(beast, sim, dt)
			else
				releasePlayer()
			end
		end
		if beast.leaving and beast.leaving > SINK_SECONDS then
			drop(player)
		end
	end
	if held and not beasts[localPlayer] then
		releasePlayer()
	end
end

local function leave(player: Player, won: boolean)
	local beast = beasts[player]
	if beast and not beast.leaving then
		beast.leaving, beast.won = 0, won
		if won then
			beast.flash = 1.5
			Effects.beam(beast.at, beast.def.glow, 2.4)
			Effects.sparkle(beast.at + Vector3.new(0, 8, 0), WARM, 40)
			Sound.playAt("groan", beast.at, 0.55, 2)
		end
	end
end

function MonsterView.start()
	folder = Instance.new("Folder")
	folder.Name = "Monsters"
	folder.Parent = workspace
	Store.on("monster", function(monster)
		if monster then
			rise(localPlayer, monster.id, monster.at)
		end
	end)
	Store.on("monsterEnd", function(result)
		leave(localPlayer, result == "won")
	end)
	Store.on("cast", function(message)
		local player = Players:GetPlayerByUserId(message.userId)
		if not player or player == localPlayer then
			return
		end
		local info = message.info
		if
			message.phase == "monster"
			and typeof(message.target) == "Vector3"
			and info
			and Monsters.defs[info.s]
		then
			rise(player, info.s, message.target)
		else
			leave(player, message.phase == "slain")
		end
	end)
	Players.PlayerRemoving:Connect(drop)
	-- The camera is written after the default scripts, or they would pull it back for a frame.
	RunService:BindToRenderStep("SeaMonster", Enum.RenderPriority.Camera.Value + 1, step)
end

return MonsterView
