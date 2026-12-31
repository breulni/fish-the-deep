-- Boats in the world: calling them, handing out seats, crew bonus, and keeping the skipper's computer honest.
-- logic/Boats decides; this file looks at the world five times a second and carries the decisions out.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local BoatModels = require(Shared.models.BoatModels)
local Boats = require(Server.logic.Boats)
local Bus = require(Server.Bus)
local Net = require(Server.Net)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)
local Wardrobe = require(Server.logic.Wardrobe)
local Zones = require(Shared.config.Zones)

local BoatService = {}

local TICK = 0.2
local BOARD_RANGE = 30
local LEAVE_RANGE = 45 -- this close to a dock, "Leave boat" puts you on the dock
local HOLD_SECONDS = 0.7 -- after a correction the server keeps the boat for a moment
local SIT_TRIES, SIT_CHECK_SECONDS = 4, 0.35 -- together shorter than Boats.CLAIM_SECONDS
local GROUP = "Boats"

local fleet = Boats.new()
local live = {} -- [boat record] = { boat, model, hull, seats, seated, heldUntil }
local folder: Folder

local waterRay = RaycastParams.new()
waterRay.IgnoreWater = false
waterRay.RespectCanCollide = true
local overlap = OverlapParams.new()
overlap.RespectCanCollide = true
overlap.MaxParts = 1

local function body(player: Player?): (Humanoid?, BasePart?)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and humanoid.RootPart then
		return humanoid, humanoid.RootPart
	end
	return nil, nil
end

local function ignoreMoving()
	local ignored: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	overlap.ExcludeInstances = ignored
	waterRay.FilterDescendantsInstances = ignored
end

local function isWater(position: Vector3): boolean
	local from = Vector3.new(position.X, 7, position.Z)
	local hit = workspace:Raycast(from, Vector3.new(0, -12, 0), waterRay)
	return hit ~= nil and hit.Material == Enum.Material.Water
end

-- Water under the whole boat and nothing solid in the way.
local function isClear(boatId: string): (CFrame) -> boolean
	local spec = BoatModels.specs[boatId]
	local x, z = spec.width / 2, spec.length / 2
	return function(at: CFrame)
		for _, corner in { { 0, 0 }, { 0, -z }, { x, z }, { -x, z }, { x, -z / 2 }, { -x, -z / 2 } } do
			if not isWater((at * CFrame.new(corner[1], 0, corner[2])).Position) then
				return false
			end
		end
		local size = Vector3.new(spec.width, 6, spec.length)
		return #workspace:GetPartBoundsInBox(at * CFrame.new(0, 2, 0), size, overlap) == 0
	end
end

local function nearestDock(position: Vector3, range: number): BasePart?
	local best
	for _, dock in CollectionService:GetTagged("BoatDock") do
		if dock:IsA("BasePart") and dock:IsDescendantOf(workspace) then
			local distance = (dock.Position - position).Magnitude
			if distance <= range then
				best, range = dock, distance
			end
		end
	end
	return best
end

local function aboard(entry): { number }
	local ids = {}
	for _, id in entry.seated do
		table.insert(ids, id)
	end
	local pivot = entry.model:GetPivot()
	for _, player in Players:GetPlayers() do
		local _, root = body(player)
		if
			root
			and not table.find(ids, player.UserId)
			and Boats.onDeck(entry.boat.id, pivot:PointToObjectSpace(root.Position))
		then
			table.insert(ids, player.UserId)
		end
	end
	return ids
end

local function boatOf(userId: number)
	for _, entry in live do
		if Boats.seatOf(entry.seated, userId) then
			return entry
		end
	end
	return nil
end

-- Breaks the seat weld and waits until the character is really loose.
local function standUp(humanoid: Humanoid): boolean
	local seat = humanoid.SeatPart
	if not seat then
		return true
	end
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	humanoid.Sit = false
	for _ = 1, 10 do
		if not humanoid.SeatPart then
			return true
		end
		task.wait()
	end
	return humanoid.SeatPart == nil
end

-- A slow connection can shake somebody loose right after sitting down, so look again before calling it done.
local function place(entry, player: Player, index: number)
	local seat = entry.seats[index]
	for _ = 1, SIT_TRIES do
		local humanoid, root = body(player)
		if not humanoid or not root or not seat:IsDescendantOf(workspace) then
			return
		end
		if not seat.Occupant then
			(humanoid.Parent :: Model):PivotTo(seat.CFrame * CFrame.new(0, 2.5, 0))
			seat:Sit(humanoid)
		end
		task.wait(SIT_CHECK_SECONDS)
		if seat.Occupant then
			return
		end
	end
end

-- Moves people to their seats. All of them stand up first, so two can trade places.
local function seatPeople(entry, moves)
	Boats.reserve(entry.boat, moves, os.clock())
	for _, move in moves do
		local humanoid = body(Players:GetPlayerByUserId(move.user))
		if humanoid then
			standUp(humanoid)
		end
	end
	for _, move in moves do
		task.spawn(function()
			local player = Players:GetPlayerByUserId(move.user)
			if player then
				place(entry, player, move.seat)
			end
			Boats.release(entry.boat, move.user)
		end)
	end
end

function BoatService.board(player: Player, entry, index: number): (boolean, string?)
	local _, root = body(player)
	if not root or (root.Position - entry.hull.Position).Magnitude > BOARD_RANGE then
		return false, "Come closer to the boat."
	end
	local ok, message = Boats.claim(entry.boat, entry.seated, index, player.UserId, os.clock())
	if ok then
		seatPeople(entry, { { user = player.UserId, seat = index } })
	end
	return ok, message
end

local function remove(entry)
	live[entry.boat] = nil
	Boats.remove(fleet, entry.boat)
	entry.model:Destroy()
end

local function build(player: Player, boatId: string, skin: string?, at: CFrame)
	local model = BoatModels.build(boatId, skin)
	model:SetAttribute("OwnerId", player.UserId)
	model:SetAttribute("Wake", Wardrobe.worn(Profiles.get(player), "wake")) -- drawn by client/world/SkinFx
	model:PivotTo(at)
	local entry = {
		boat = Boats.launch(fleet, player.UserId, boatId, at, os.clock()),
		model = model,
		hull = model.PrimaryPart :: BasePart,
		seats = {},
		seated = {},
		heldUntil = 0,
	}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP
			local index = part:GetAttribute("Seat")
			if index then
				entry.seats[index] = part
				local prompt = part:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
				prompt.ObjectText = player.DisplayName .. "'s boat"
				prompt.Triggered:Connect(function(guest)
					local ok, message = BoatService.board(guest, entry, index)
					if not ok and message then
						Net.push(guest, "toast", { text = message, kind = "bad" })
					end
				end)
			end
		end
	end
	CollectionService:AddTag(model, BoatModels.TAG)
	live[entry.boat] = entry
	model.Parent = folder
	return entry
end

local function painted(model: Model): { any }
	local parts = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") or part:IsA("Light") then
			table.insert(parts, part)
		end
	end
	return parts
end

-- A new skin shows at once on a boat that is already sailing. The same boat is always built in the same order, so
-- the parts of a freshly painted one match the parts in the water.
local function repaint(player: Player)
	local boat = fleet.boats[player.UserId]
	local entry, data = boat and live[boat], Profiles.get(player)
	if not entry or not data then
		return
	end
	local _, skin = Boats.choose(data)
	local fresh = BoatModels.build(entry.boat.id, skin)
	local paint = painted(fresh)
	for index, part in painted(entry.model) do
		local from = paint[index]
		if from and from.ClassName == part.ClassName then
			part.Color = from.Color
			if part:IsA("BasePart") then
				part.Material = from.Material
				part.Reflectance = from.Reflectance
			end
		end
	end
	entry.model:SetAttribute("Skin", fresh:GetAttribute("Skin"))
	fresh:Destroy()
end

local function retrail(player: Player)
	local boat, data = fleet.boats[player.UserId], Profiles.get(player)
	local entry = boat and live[boat]
	if entry and data then
		entry.model:SetAttribute("Wake", Wardrobe.worn(data, "wake"))
	end
end

-- The payload is ignored on purpose: which boat, which paint and where all follow from the save and the world.
function BoatService.call(player: Player): (boolean, any)
	local data = Profiles.get(player)
	local _, root = body(player)
	if not data or not root then
		return false, "Wait until you are back."
	end
	local old = fleet.boats[player.UserId]
	local oldEntry = old and live[old]
	local ok, message =
		Boats.mayCall(fleet, player.UserId, data, if oldEntry then aboard(oldEntry) else {}, os.clock())
	if not ok then
		return false, message
	end
	if boatOf(player.UserId) then
		return false, "Leave this boat first."
	end
	local boatId, skin = Boats.choose(data)
	assert(boatId, "checked by mayCall")
	local spec = BoatModels.specs[boatId]
	local dock = nearestDock(root.Position, Boats.DOCK_RANGE)
	local spots
	if dock then
		spots = Boats.dockSpots(dock.CFrame, dock.Size.Z, spec.length)
	else
		local zoneId, _, deep = Zones.at(root.Position)
		if not zoneId or deep or not data.zones[zoneId] then
			return false, "Go to a boat dock to call your boat."
		end
		spots = Boats.openSpots(root.CFrame, spec.length)
	end
	local others = {}
	for _, entry in live do
		if entry ~= oldEntry then
			table.insert(others, entry.hull.Position)
		end
	end
	ignoreMoving()
	local spot = Boats.freeSpot(spots, others, 19, isClear(boatId))
	if not spot then
		return false,
			if dock then "The dock is full. Try again soon." else "There is no room for a boat here."
	end
	if oldEntry then
		remove(oldEntry)
	end
	local entry = build(player, boatId, skin, spot)
	if Boats.claim(entry.boat, entry.seated, Boats.WHEEL, player.UserId, os.clock()) then
		task.spawn(seatPeople, entry, { { user = player.UserId, seat = Boats.WHEEL } })
	end
	return true, { boat = boatId }
end

-- Solid ground next to a dock, to step out on.
local function shore(dock: BasePart): Vector3?
	ignoreMoving()
	for _, offset in { { 0, 5 }, { 0, 9 }, { 0, 0 }, { 6, 5 }, { -6, 5 }, { 0, 14 }, { 12, 5 }, { -12, 5 } } do
		local at = (Boats.level(dock.CFrame) * CFrame.new(offset[1], 0, offset[2])).Position
		local hit = workspace:Raycast(Vector3.new(at.X, 10, at.Z), Vector3.new(0, -14, 0), waterRay)
		if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.7 and hit.Position.Y > 0.3 then
			return hit.Position
		end
	end
	return nil
end

function BoatService.leave(player: Player): (boolean, any)
	local humanoid, root = body(player)
	local entry = boatOf(player.UserId)
	if not humanoid or not root or not entry then
		return false, "You are not on a boat."
	end
	if not standUp(humanoid) or not root:IsDescendantOf(workspace) then
		return false, "One moment, try again."
	end
	local dock = nearestDock(entry.hull.Position, LEAVE_RANGE)
	local ground = dock and shore(dock)
	local target
	if ground then
		target = CFrame.new(ground + Vector3.new(0, 3.5, 0)) * root.CFrame.Rotation
	else
		local spec = BoatModels.specs[entry.boat.id]
		target = entry.model:GetPivot() * CFrame.new(0, BoatModels.DECK + 3.3, spec.helm + 3.5)
	end
	(humanoid.Parent :: Model):PivotTo(target)
	return true, { ashore = ground ~= nil }
end

-- Characters keep the network owner of the boat they were welded to, so give them back to their own player.
local function giveBack(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	local humanoid, root = body(player)
	if player and humanoid and root and not humanoid.SeatPart and root:CanSetNetworkOwnership() then
		root:SetNetworkOwner(player)
	end
end

-- Doing this by hand matters: by default the first passenger would own the boat instead of the skipper.
local function setOwner(entry, now: number)
	local hull, skipper = entry.hull, nil
	if now >= entry.heldUntil and entry.seated[Boats.WHEEL] then
		skipper = Players:GetPlayerByUserId(entry.seated[Boats.WHEEL])
	end
	if
		hull:CanSetNetworkOwnership()
		and (hull:GetNetworkOwnershipAuto() or hull:GetNetworkOwner() ~= skipper)
	then
		hull:SetNetworkOwner(skipper)
	end
end

local function look(entry)
	local occupants = {}
	for index, seat in entry.seats do
		local humanoid = seat.Occupant
		if humanoid then
			local player = Players:GetPlayerFromCharacter(humanoid.Parent)
			local alive = humanoid.Health > 0
			occupants[index] = { user = player and player.UserId, alive = alive }
			if not alive then
				local weld = seat:FindFirstChild("SeatWeld")
				if weld then
					weld:Destroy()
				end
			end
		end
	end
	local before = entry.seated
	entry.seated = Boats.seated(occupants)
	for _, userId in before do
		if not Boats.seatOf(entry.seated, userId) then
			giveBack(userId)
		end
	end
end

local function update(entry, now: number)
	local boat, hull = entry.boat, entry.hull
	if not hull:IsDescendantOf(workspace) then
		remove(entry)
		return
	end
	look(entry)
	local back = Boats.check(boat, entry.model:GetPivot(), now)
	if back then
		entry.heldUntil = now + HOLD_SECONDS
		setOwner(entry, now)
		entry.model:PivotTo(back)
		hull.AssemblyLinearVelocity = Vector3.zero
		hull.AssemblyAngularVelocity = Vector3.zero
	end
	setOwner(entry, now)
	local owner = Players:GetPlayerByUserId(boat.owner)
	local moves = Boats.reseat(boat, entry.seated, owner ~= nil, now)
	if moves then
		if not owner then
			local skipper = Players:GetPlayerByUserId(moves[1].user)
			if skipper then
				Net.push(skipper, "toast", { text = "You are the skipper now!", kind = "good" })
			end
		end
		task.spawn(seatPeople, entry, moves)
	end
	local _, root = body(owner)
	local near = root ~= nil and (root.Position - hull.Position).Magnitude <= Boats.OWNER_RANGE
	if Boats.expired(boat, #aboard(entry), near, now) then
		remove(entry)
	end
end

local function updatePlayers()
	local crew = {}
	for _, entry in live do
		local count = Boats.count(entry.seated)
		for _, userId in entry.seated do
			crew[userId] = count
		end
	end
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Crew") ~= crew[player.UserId] then
			player:SetAttribute("Crew", crew[player.UserId])
		end
		local out = if fleet.boats[player.UserId] then true else nil
		if player:GetAttribute("BoatOut") ~= out then
			player:SetAttribute("BoatOut", out)
		end
	end
end

function BoatService.tick()
	local now = os.clock()
	for _, entry in table.clone(live) do
		local ok, err = pcall(update, entry, now)
		if not ok then
			warn("[Boats] update failed:", err)
		end
	end
	updatePlayers()
end

function BoatService.start()
	folder = Instance.new("Folder")
	folder.Name = "Boats"
	folder.Parent = workspace
	-- Boats slide through each other: no jams at a dock and nobody can ram a boat away.
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	Router.on("spawnBoat", BoatService.call)
	Router.on("leaveBoat", BoatService.leave)
	Bus.on("skin", function(player, info)
		if info.kind == "boat" then
			repaint(player)
		elseif info.kind == "wake" then
			retrail(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Boats.forget(fleet, player.UserId)
	end)
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited >= TICK then
			waited = 0
			BoatService.tick()
		end
	end)
end

return BoatService
