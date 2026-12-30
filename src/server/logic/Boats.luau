-- Rules for boats: who may call one, who sits where, when a boat disappears and whether it moves believably.
-- Pure: the service hands in what it sees (seats, positions, time) and carries out what comes back. Nothing here
-- waits for "player left" or "player died" events; every answer follows from the present situation, so two things
-- happening in the same frame can never leave a boat in a wrong state.
local Shared = game:GetService("ReplicatedStorage").Shared
local BoatModels = require(Shared.models.BoatModels)
local Gear = require(Shared.config.Gear)
local Skins = require(Shared.config.Skins)

local Boats = {}

Boats.DOCK_RANGE = 100
Boats.CALL_COOLDOWN = 2
Boats.EMPTY_SECONDS = 60
Boats.OWNER_RANGE = 120 -- an empty boat waits as long as its owner is this close
Boats.CLAIM_SECONDS = 1.5 -- how long a seat stays reserved for somebody who is sitting down
Boats.WHEEL = 1

local SPEED_SLACK = 1.3
local BURST_SECONDS = 2.5 -- late position updates arrive together, so allow this much saved-up distance
local HEIGHT_SLACK = 5
local MIN_UPRIGHT = 0.6
local EDGE_SLACK = 25

-- fleet.boats[ownerId]: one boat per player, also after the owner left the server.
function Boats.new()
	return { boats = {}, calls = {} }
end

-- What this player sails, straight from the save. Returns nil when there is no boat or it is not really owned.
function Boats.choose(data: any): (string?, string?)
	local id = data.boat
	if type(id) ~= "string" or not Gear.boats[id] or not data.boats[id] then
		return nil
	end
	local skin = data.boatSkin
	local def = type(skin) == "string" and Skins.defs[skin]
	if not def or def.kind ~= "boat" or not data.skins.boat[skin] then
		skin = nil
	end
	return id, skin
end

-- May this player call a boat now? aboard: ids of everybody on the old boat, sitting or standing.
function Boats.mayCall(fleet, userId: number, data: any, aboard: { number }, now: number): (boolean, string?)
	if not Boats.choose(data) then
		return false, "Buy a boat in the shop first."
	end
	if now - (fleet.calls[userId] or -math.huge) < Boats.CALL_COOLDOWN then
		return false, "Your boat is on its way."
	end
	if fleet.boats[userId] then
		for _, id in aboard do
			if id ~= userId then
				return false, "Your crew is still on your boat."
			end
		end
		if #aboard > 0 then
			return false, "You are already on your boat."
		end
	end
	fleet.calls[userId] = now
	return true
end

-- Registers a boat that was just placed. Replaces the old record of this owner.
function Boats.launch(fleet, ownerId: number, boatId: string, at: CFrame, now: number)
	local boat = {
		owner = ownerId,
		id = boatId,
		claims = {}, -- [seat] = { user, untilTime }
		emptySince = now,
		good = at,
		last = at.Position,
		budget = Gear.boats[boatId].speed,
		checkedAt = now,
	}
	fleet.boats[ownerId] = boat
	return boat
end

function Boats.remove(fleet, boat)
	if fleet.boats[boat.owner] == boat then
		fleet.boats[boat.owner] = nil
	end
end

function Boats.forget(fleet, userId: number)
	fleet.calls[userId] = nil
end

-- Turns raw occupants ([seat] = { user, alive }) into seats ([seat] = user). The dead and anything that is not a
-- player do not count, and nobody counts twice while changing seats.
function Boats.seated(occupants: { [number]: any }): { [number]: number }
	local seats, known = {}, {}
	for index = 1, Gear.BOAT_SEATS do
		local occupant = occupants[index]
		if occupant and occupant.alive and occupant.user and not known[occupant.user] then
			known[occupant.user] = true
			seats[index] = occupant.user
		end
	end
	return seats
end

function Boats.count(seats: { [number]: number }): number
	local total = 0
	for _ in seats do
		total += 1
	end
	return total
end

local function seatOf(seats, userId: number): number?
	for index, user in seats do
		if user == userId then
			return index
		end
	end
	return nil
end
Boats.seatOf = seatOf

local function claimed(boat, index: number, userId: number, now: number): boolean
	local claim = boat.claims[index]
	return claim ~= nil and claim.user ~= userId and claim.untilTime > now
end

-- Reserves a seat. The first of two people in the same frame gets it, the second one hears that it is taken.
function Boats.claim(boat, seats, index: any, userId: number, now: number): (boolean, string?)
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > Gear.BOAT_SEATS then
		return false, "There is no such seat."
	end
	if seats[index] == userId then
		return false, nil -- already there, nothing to say
	end
	if seats[index] or claimed(boat, index, userId, now) then
		return false, "This seat is taken."
	end
	if index == Boats.WHEEL and userId ~= boat.owner and seatOf(seats, boat.owner) then
		return false, "Only the owner steers while they are aboard."
	end
	-- Somebody who changes their mind gives the other seat back.
	for other, claim in boat.claims do
		if claim.user == userId then
			boat.claims[other] = nil
		end
	end
	boat.claims[index] = { user = userId, untilTime = now + Boats.CLAIM_SECONDS }
	return true
end

function Boats.release(boat, userId: number)
	for index, claim in boat.claims do
		if claim.user == userId then
			boat.claims[index] = nil
		end
	end
end

-- Who has to change seats? Returns { { user, seat }, ... } or nil.
-- The owner always gets the wheel back from somebody else; a boat whose owner left the server gets a new skipper.
function Boats.reseat(boat, seats, ownerOnline: boolean, now: number): { { user: number, seat: number } }?
	local claim = boat.claims[Boats.WHEEL]
	if claim and claim.untilTime > now then
		return nil -- somebody is on the way to the wheel already
	end
	local skipper, ownerSeat = seats[Boats.WHEEL], seatOf(seats, boat.owner)
	if skipper and ownerSeat and skipper ~= boat.owner then
		return { { user = boat.owner, seat = Boats.WHEEL }, { user = skipper, seat = ownerSeat } }
	end
	if not skipper and not ownerOnline then
		for index = 2, Gear.BOAT_SEATS do
			if seats[index] then
				return { { user = seats[index], seat = Boats.WHEEL } }
			end
		end
	end
	return nil
end

-- Reserves the seats of a list from reseat, so nobody slips in between.
function Boats.reserve(boat, moves: { { user: number, seat: number } }, now: number)
	for _, move in moves do
		boat.claims[move.seat] = { user = move.user, untilTime = now + Boats.CLAIM_SECONDS }
	end
end

-- Has this boat been empty for so long that it may go? Call regularly.
function Boats.expired(boat, aboard: number, ownerNear: boolean, now: number): boolean
	if aboard > 0 or ownerNear then
		boat.emptySince = nil
		return false
	end
	boat.emptySince = boat.emptySince or now
	return now - boat.emptySince >= Boats.EMPTY_SECONDS
end

-- Upright, at floating height and with the same heading.
function Boats.level(at: CFrame): CFrame
	local look = at.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local position = Vector3.new(at.X, BoatModels.FLOAT_Y, at.Z)
	return CFrame.lookAt(position, position + flat)
end

-- The skipper's computer moves the boat, so look whether that is possible. Returns nil when all is well, or the
-- place to put the boat back.
function Boats.check(boat, at: CFrame, now: number): CFrame?
	local seconds = math.max(0, now - boat.checkedAt)
	boat.checkedAt = now
	local top = Gear.boats[boat.id].speed * SPEED_SLACK
	boat.budget = math.min(boat.budget + top * seconds, top * BURST_SECONDS)
	local position, sea = at.Position, BoatModels.SEA
	local sane = position == position -- false for NaN
		and position.X > sea.minX - EDGE_SLACK
		and position.X < sea.maxX + EDGE_SLACK
		and position.Z > sea.minZ - EDGE_SLACK
		and position.Z < sea.maxZ + EDGE_SLACK
		and math.abs(position.Y - BoatModels.FLOAT_Y) < HEIGHT_SLACK
		and at.UpVector.Y > MIN_UPRIGHT
	if sane then
		local moved = (position - boat.last) * Vector3.new(1, 0, 1)
		boat.budget -= moved.Magnitude
		sane = boat.budget >= 0
	end
	if not sane then
		boat.budget = top * 0.5
		boat.last = boat.good.Position
		return boat.good
	end
	boat.last = position
	boat.good = Boats.level(at)
	return nil
end

-- Places to try around a dock, best first: straight out from its front edge, then further out and to the sides.
function Boats.dockSpots(dock: CFrame, depth: number, length: number): { CFrame }
	local origin = Boats.level(dock)
	local spots = {}
	for row = 0, 3 do
		for _, side in { 0, 20, -20, 40, -40 } do
			local out = depth / 2 + 1.5 + length / 2 + row * 34
			table.insert(spots, origin * CFrame.new(side, 0, -out))
		end
	end
	return spots
end

-- Places around somebody without a dock nearby.
function Boats.openSpots(at: CFrame, length: number): { CFrame }
	local origin = Boats.level(at)
	local spots = {}
	for _, distance in { length / 2 + 5, length / 2 + 16, length / 2 + 30 } do
		for turn = 0, 7 do
			local heading = origin * CFrame.Angles(0, turn * math.pi / 4, 0)
			table.insert(spots, heading * CFrame.new(0, 0, -distance))
		end
	end
	return spots
end

local function inside(position: Vector3): boolean
	local sea = BoatModels.SEA
	return position.X >= sea.minX
		and position.X <= sea.maxX
		and position.Z >= sea.minZ
		and position.Z <= sea.maxZ
end

-- First spot inside the sea, clear of other boats and accepted by isClear (water below, nothing solid around).
function Boats.freeSpot(
	spots: { CFrame },
	others: { Vector3 },
	gap: number,
	isClear: (CFrame) -> boolean
): CFrame?
	for _, spot in spots do
		local free = inside(spot.Position)
		for _, other in others do
			free = free and ((other - spot.Position) * Vector3.new(1, 0, 1)).Magnitude >= gap
		end
		if free and isClear(spot) then
			return spot
		end
	end
	return nil
end

-- Is somebody standing on this deck? offset: their position as seen from the pivot of the boat.
function Boats.onDeck(boatId: string, offset: Vector3): boolean
	local spec = BoatModels.specs[boatId]
	return math.abs(offset.X) <= spec.width / 2
		and math.abs(offset.Z) <= spec.length / 2
		and offset.Y > BoatModels.DECK
		and offset.Y < BoatModels.DECK + 14
end

return Boats
