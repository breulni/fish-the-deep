-- Everybody's rod, line, bobber and catch, drawn on this device only. Listens to the server's "cast" messages
-- and, for the local player, to the fishing phase so the own cast starts without waiting.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent
local BobberModels = require(Shared.models.BobberModels)
local Effects = require(script.Parent.Effects)
local FishModels = require(Shared.models.FishModels)
local Gear = require(Shared.config.Gear)
local Rarity = require(Shared.config.Rarity)
local RodModels = require(Shared.models.RodModels)
local Skins = require(Shared.config.Skins)
local SkinFx = require(script.Parent.SkinFx)
local Sound = require(script.Parent.Sound)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)
local Swim = require(script.Parent.Swim)

local CastView = {}

local VIEW_RANGE = 150
local BACKSWING, SWING, FLIGHT = 0.22, 0.14, 0.55
local RETRACT, JUMP = 0.35, 0.8
local MAX_FISH = 8 -- studs; bigger catches are shown smaller so they do not hide the player

local localPlayer = Players.LocalPlayer
local views = {} -- [player] = { rod, weld, hand, key, line, fish, seen = last cast message }
local folder: Folder

local function rodOf(player: Player, view: any): (string, string?)
	local rod = player:GetAttribute("Rod")
	local skin = player:GetAttribute("RodSkin")
	local profile = player == localPlayer and Store.get("profile")
	if not rod and profile then
		rod, skin = profile.rod, profile.rodSkin
	end
	if not rod and view.seen then
		rod, skin = view.seen.rod, view.seen.skin
	end
	if type(rod) ~= "string" or not Gear.rods[rod] then
		rod = "Wooden"
	end
	return rod, if Skins.get("rod", skin) then skin else nil
end

local function handOf(character: Model): BasePart?
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	return if hand and hand:IsA("BasePart") then hand else nil
end

local function gripOf(hand: BasePart): CFrame
	local grip = hand:FindFirstChild("RightGripAttachment")
	return if grip and grip:IsA("Attachment") then grip.CFrame else CFrame.new(0, -1, 0)
end

-- Resting on the move: forward and a little up.
local function rest(view: any)
	view.weld.C0 = gripOf(view.hand) * CFrame.Angles(math.rad(38), 0, 0)
	RodModels.bend(view.rod, 0)
end

local function dropRod(view: any)
	if view.rod then
		view.rod:Destroy()
		view.rod, view.weld, view.hand, view.key = nil, nil, nil, nil
	end
end

local function dropLine(view: any)
	local line = view.line
	if line then
		view.line = nil
		line.bobber:Destroy()
		if view.rod then
			rest(view)
		end
	end
end

-- Makes sure the character holds the right rod. Cheap when nothing changed.
local function ensureRod(player: Player, view: any)
	local character = player.Character
	local hand = character and handOf(character)
	if not character or not hand or not hand:IsDescendantOf(workspace) then
		dropLine(view)
		dropRod(view)
		return
	end
	local rodId, skin = rodOf(player, view)
	local key = rodId .. "/" .. (skin or "")
	if view.rod and view.rod.Parent == character and view.hand == hand and view.key == key then
		return
	end
	dropLine(view)
	dropRod(view)
	local rod = RodModels.build(rodId, skin)
	rod:AddTag(SkinFx.TAG)
	local handle = rod.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Name = "RodGrip"
	weld.Part0 = hand
	weld.Part1 = handle
	view.rod, view.weld, view.hand, view.key = rod, weld, hand, key
	rest(view)
	handle.CFrame = hand.CFrame * weld.C0
	weld.Parent = handle
	rod.Parent = character
end

local function viewOf(player: Player): any
	local view = views[player]
	if not view then
		view = {}
		views[player] = view
	end
	return view
end

local function tipOf(view: any): Attachment?
	return view.rod and view.rod:FindFirstChild("Tip", true) :: Attachment?
end

local function bobberOf(player: Player): any
	local profile = player == localPlayer and Store.get("profile")
	return player:GetAttribute("BobberSkin") or (if profile then profile.bobberSkin else nil)
end

local function newBobber(player: Player, tip: Attachment, at: Vector3): (Model, Beam)
	local model, height = BobberModels.build(bobberOf(player))
	model:PivotTo(CFrame.new(at))
	model:AddTag(SkinFx.TAG)
	local base = model.PrimaryPart :: BasePart

	local top = Instance.new("Attachment")
	-- Its right axis points up, so a negative curve makes the line hang down.
	top.CFrame = base.PivotOffset * CFrame.new(0, height, 0) * CFrame.Angles(0, 0, math.pi / 2)
	top.Parent = base
	local beam = Instance.new("Beam")
	beam.Attachment0 = tip
	beam.Attachment1 = top
	beam.Width0 = 0.06
	beam.Width1 = 0.06
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
	beam.Transparency = NumberSequence.new(0.15)
	beam.LightInfluence = 0.5
	beam.Parent = base
	model.Parent = folder
	return model, beam
end

local function setPhase(line: any, phase: string)
	line.phase = phase
	line.t = 0
end

local function faceTarget(target: Vector3)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if root and not humanoid.Sit and humanoid.MoveDirection.Magnitude < 0.1 then
		local flat = Vector3.new(target.X, root.Position.Y, target.Z)
		if (flat - root.Position).Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end
end

local function throw(player: Player, target: Vector3)
	local view = viewOf(player)
	ensureRod(player, view)
	local tip = tipOf(view)
	if not tip then
		return
	end
	dropLine(view)
	local bobber, beam = newBobber(player, tip, tip.WorldPosition)
	view.line = { phase = "casting", t = 0, target = target, bobber = bobber, beam = beam, splashIn = 0 }
	if player == localPlayer then
		faceTarget(target)
	end
end

local function retract(view: any)
	local line = view.line
	if line and line.phase ~= "retract" then
		line.from = line.bobber:GetPivot().Position
		Sound.playAt("reelIn", line.from)
		setPhase(line, "retract")
	end
end

local function dropFish(view: any)
	if view.fish then
		view.fish.model:Destroy()
		view.fish = nil
	end
end

-- The catch leaps out of the water to the angler.
local function land(player: Player, view: any, info: any)
	local species = type(info) == "table" and Species.defs[info.s]
	local line = view.line
	local from = line and (if line.phase == "casting" then line.target else line.bobber:GetPivot().Position)
	dropLine(view)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not species
		or not root
		or (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > VIEW_RANGE
	then
		return
	end
	local ok, model = pcall(FishModels.build, info.s, info.m)
	if not ok then
		warn("[CastView] no model for", info.s, model)
		return
	end
	local size = model:GetExtentsSize()
	local longest = math.max(size.X, size.Y, size.Z)
	if longest > MAX_FISH then
		model:ScaleTo(model:GetScale() * MAX_FISH / longest)
		longest = MAX_FISH
	end
	from = from or root.Position + root.CFrame.LookVector * 12 - Vector3.new(0, 3, 0)
	model:PivotTo(CFrame.new(from))
	Effects.mutation(model, info.m)
	model.Parent = folder
	dropFish(view)
	local rarity = Rarity.defs[species.rarity]
	view.fish = {
		model = model,
		from = from,
		t = 0,
		lift = 4.5 + longest * 0.35,
		size = longest / MAX_FISH,
		special = rarity.rank >= 4,
		color = rarity.color,
		style = Swim.style(info.s),
		length = longest,
	}
	Effects.splash(from, 1.4)
	Sound.fish("burst", from, longest / MAX_FISH)
end

-- Yaw and pitch of the rod in the world, whatever the arm is doing.
local function aim(view: any, towards: Vector3, pitch: number, bend: number)
	local hand = view.hand :: BasePart
	local grip = hand.CFrame * gripOf(hand)
	local flat = (towards - grip.Position) * Vector3.new(1, 0, 1)
	flat = if flat.Magnitude > 0.1 then flat.Unit else hand.CFrame.LookVector
	local angle = math.rad(pitch)
	local direction = flat * math.cos(angle) + Vector3.yAxis * math.sin(angle)
	local side = flat:Cross(Vector3.yAxis)
	local desired = CFrame.fromMatrix(grip.Position, side, side:Cross(direction), -direction)
	view.weld.C0 = hand.CFrame:ToObjectSpace(desired)
	RodModels.bend(view.rod, bend)
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * math.clamp(t, 0, 1)
end

local function updateLine(view: any, dt: number, visible: boolean)
	local line = view.line
	line.t += dt
	local tip = tipOf(view)
	if not tip then
		dropLine(view)
		return
	end
	line.bobber.Parent = if visible then folder else nil
	local target: Vector3, bobber, beam = line.target, line.bobber :: Model, line.beam :: Beam
	local position: Vector3
	local pitch, bend, sag = 32, 0.08, 1.2

	if line.phase == "casting" then
		local t = line.t
		if t < BACKSWING then
			pitch, position = mix(38, 115, t / BACKSWING), tip.WorldPosition
		elseif t < BACKSWING + SWING then
			pitch, position = mix(115, 25, (t - BACKSWING) / SWING), tip.WorldPosition
		else
			if not line.from then
				line.from = tip.WorldPosition
				Sound.playAt("swish", tip.WorldPosition)
				Sound.playAt("whirr", tip.WorldPosition)
			end
			local p = math.min((t - BACKSWING - SWING) / FLIGHT, 1)
			local height = 4 + (target - line.from).Magnitude * 0.12
			position = line.from:Lerp(target, p) + Vector3.new(0, math.sin(p * math.pi) * height, 0)
			pitch, sag = mix(25, 32, p), mix(0, 1.2, p)
			if p >= 1 then
				setPhase(line, "waiting")
				Effects.splash(target, 0.8)
				Sound.plop(target, line.from)
			end
		end
	elseif line.phase == "waiting" then
		position = target + Vector3.new(0, 0.12 + math.sin(line.t * 2.4) * 0.12, 0)
		sag = mix(1.2, 2.4, line.t)
	elseif line.phase == "reel" then
		local t = line.t
		position = target
			+ Vector3.new(
				math.noise(t * 1.7, 0) * 4,
				math.abs(math.noise(t * 5, 3)) * -0.8,
				math.noise(t * 1.7, 9) * 4
			)
		pitch = 52 + math.noise(t * 3, 5) * 14
		bend, sag = 0.75 + math.noise(t * 6, 1) * 0.35, 0
		line.splashIn -= dt
		if line.splashIn <= 0 then
			line.splashIn = 0.45 + math.random() * 0.35
			if visible then
				Effects.splash(Vector3.new(position.X, target.Y, position.Z), 0.55)
				Sound.playAt(if math.random() < 0.3 then "bodyRoll" else "fightSplash", position)
			end
		end
	else -- retract
		local p = line.t / RETRACT
		position = line.from:Lerp(tip.WorldPosition, math.clamp(p, 0, 1))
		pitch, sag = mix(32, 60, p), 0
		if p >= 1 then
			dropLine(view)
			return
		end
	end

	aim(view, target, pitch, bend)
	-- It faces the angler and rocks on the waves.
	local back = (tip.WorldPosition - position) * Vector3.new(1, 0, 1)
	local facing = if back.Magnitude > 0.5 then CFrame.lookAlong(position, back) else CFrame.new(position)
	local rock = CFrame.Angles(math.sin(line.t * 1.9) * 0.1, 0, math.sin(line.t * 2.6 + 1) * 0.12)
	bobber:PivotTo(facing * rock)
	beam.CurveSize1 = -sag
end

local function updateFish(player: Player, view: any, dt: number)
	local fish = view.fish
	fish.t += dt
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hold = if fish.special then 1.8 else 0.35
	if not root or fish.t > JUMP + hold then
		dropFish(view)
		if view.rod then
			rest(view)
		end
		return
	end
	local goal = root.Position + Vector3.new(0, fish.lift, 0) + root.CFrame.LookVector * 1.5
	local p = math.min(fish.t / JUMP, 1)
	local position = fish.from:Lerp(goal, p) + Vector3.new(0, math.sin(p * math.pi) * 7, 0)
	-- Sideways to the angler, nose up on the way out of the water and level when held.
	local facing = CFrame.lookAt(Vector3.zero, root.CFrame.RightVector).Rotation
	-- It fights on the hook: a fast version of its own way of swimming plus a thrash that dies out.
	local thrash = math.exp(-fish.t * 1.6)
	local fight = CFrame.Angles(
		math.rad(mix(70, 0, p) + math.sin(fish.t * 11) * 10 * thrash),
		math.rad(math.sin(fish.t * 19) * 24 * thrash),
		math.rad(math.sin(fish.t * 13 + 1) * 30 * thrash)
	)
	local swim = Swim.pose(fish.style, fish.t * 1.8, 0, fish.length)
	fish.model:PivotTo(CFrame.new(position) * facing * fight * swim)
	if view.rod and p < 1 then
		aim(view, fish.from, mix(80, 55, p), 0.3 * (1 - p))
	elseif view.rod and not fish.rested then
		fish.rested = true
		rest(view)
	end
	if p >= 1 and not fish.slapped then
		fish.slapped = true
		Sound.fish("tail", position, fish.size)
	end
	if p >= 1 and fish.special and not fish.shone then
		fish.shone = true
		Effects.beam(root.Position - Vector3.new(0, 3, 0), fish.color, hold)
		Effects.sparkle(position, fish.color, 30)
	end
end

local function onCast(message: any)
	local player = Players:GetPlayerByUserId(message.userId)
	if not player then
		return
	end
	local view = viewOf(player)
	local phase = message.phase
	if phase == "waiting" then
		view.seen = { rod = message.rod, skin = message.skin }
		if typeof(message.target) ~= "Vector3" then
			return
		end
		local line = view.line
		if line and line.phase ~= "retract" and (line.target - message.target).Magnitude < 4 then
			line.target = message.target -- already thrown from this device
		else
			throw(player, message.target)
		end
	elseif phase == "reel" then
		local line = view.line
		if line then
			if line.phase == "casting" then
				Effects.splash(line.target, 0.8)
			end
			Sound.playAt("gulp", line.target)
			setPhase(line, "reel")
		end
	elseif phase == "monster" then
		retract(view) -- MonsterView takes over
	elseif phase == "caught" then
		land(player, view, message.info)
	elseif phase == "escaped" or phase == "cancelled" then
		if phase == "escaped" and view.line then
			Effects.splash(view.line.target, 1.1)
			Sound.playAt("escape", view.line.target)
		end
		retract(view)
	end
end

local function onFishing(state: any)
	if not state then
		return
	end
	local view = viewOf(localPlayer)
	if state.phase == "casting" and state.target then
		throw(localPlayer, state.target)
	elseif state.phase == "idle" and view.line then
		local line = view.line
		if line.phase == "casting" or line.phase == "waiting" then
			retract(view) -- refused or reeled in early
		elseif line.phase == "reel" then
			-- The server's verdict normally arrives first; this is only for when it does not.
			task.delay(2, function()
				if view.line == line and line.phase == "reel" then
					retract(view)
				end
			end)
		end
	end
end

local function forget(player: Player)
	local view = views[player]
	if view then
		dropFish(view)
		dropLine(view)
		dropRod(view)
		views[player] = nil
	end
end

local function watch(player: Player)
	player.CharacterRemoving:Connect(function()
		local view = views[player]
		if view then
			dropFish(view)
			dropLine(view)
			dropRod(view)
		end
	end)
end

function CastView.start()
	folder = Instance.new("Folder")
	folder.Name = "CastViews"
	folder.Parent = workspace

	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Store.on("cast", onCast)
	Store.on("fishing", onFishing)

	-- Characters appear, respawn and stream in and out; a slow check covers all of it.
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				-- One broken character must not stop the rods of everyone else.
				local ok, problem = pcall(ensureRod, player, viewOf(player))
				if not ok then
					warn(`[CastView] {problem}`)
				end
			end
			task.wait(0.5)
		end
	end)

	RunService.PreRender:Connect(function(dt)
		local camera = workspace.CurrentCamera.CFrame.Position
		for player, view in views do
			if not view.line and not view.fish then
				continue
			end
			local hand = view.hand
			local visible = player == localPlayer
				or (hand ~= nil and (camera - hand.Position).Magnitude <= VIEW_RANGE)
			if not visible then
				-- Nothing to animate: hide the line, and end what would have ended anyway.
				local line = view.line
				if line then
					line.bobber.Parent = nil
					if line.phase == "casting" then
						setPhase(line, "waiting")
					elseif line.phase == "retract" then
						dropLine(view)
					end
				end
				dropFish(view)
				continue
			end
			if view.line then
				updateLine(view, dt, true)
			end
			if view.fish then
				updateFish(player, view, dt)
			end
		end
	end)
end

return CastView
