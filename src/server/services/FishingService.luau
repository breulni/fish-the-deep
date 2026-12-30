-- Casting, biting and reeling. The client only says "cast there" and "this is when I pressed and released".
local Players = game:GetService("Players")
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Server.Bus)
local CatchRoll = require(Server.logic.CatchRoll)
local Collection = require(Server.logic.Collection)
local FishMath = require(Shared.FishMath)
local Format = require(Shared.Format)
local Gear = require(Shared.config.Gear)
local Net = require(Server.Net)
local Profiles = require(Server.Profiles)
local Rarity = require(Shared.config.Rarity)
local ReelSim = require(Shared.ReelSim)
local Router = require(Server.Router)
local Species = require(Shared.config.Species)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local FishingService = {}

local CAST_RANGE = 75
local DRIFT_RANGE = 130 -- a boat may drift a little during a fight
local REEL_TIMEOUT = 80
local TIME_SLACK = 1 -- seconds the client clock may run ahead of ours
local CREW_XP = 0.05 -- extra experience per crew mate on the same boat

local sessions = {} -- [player] = { phase = "waiting"|"reel", zoneId, target, ... }
local random = Random.new()
local function roll(): number
	return random:NextNumber()
end

local waterRay = RaycastParams.new()
waterRay.IgnoreWater = false

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid.RootPart
	end
	return nil
end

local function finish(player: Player, result: string, info: any?)
	sessions[player] = nil
	Net.broadcast("cast", { userId = player.UserId, phase = result, info = info })
end

local function checkTarget(player: Player, target: any): (boolean, any, number?)
	if typeof(target) ~= "Vector3" or target ~= target or target.Magnitude > 1e5 then
		return false, "Aim at the water."
	end
	local root = rootOf(player)
	if not root then
		return false, "Wait until you are back."
	end
	local zoneId, surface = Zones.at(target)
	if not zoneId or not surface then
		return false, "There are no fish out there."
	end
	target = Vector3.new(target.X, surface, target.Z)
	if (target - root.Position).Magnitude > CAST_RANGE then
		return false, "Too far away."
	end
	if root.Position.Y < surface + 0.5 then
		return false, "Get out of the water first."
	end
	waterRay.FilterDescendantsInstances = { player.Character :: any }
	local hit = workspace:Raycast(target + Vector3.new(0, 9, 0), Vector3.new(0, -14, 0), waterRay)
	if not hit or hit.Material ~= Enum.Material.Water then
		return false, "Aim at the water."
	end
	return true, zoneId, surface
end

local function bite(player: Player, session)
	if sessions[player] ~= session then
		return
	end
	local data = Profiles.get(player)
	local root = rootOf(player)
	if not data or not root or (root.Position - session.target).Magnitude > DRIFT_RANGE then
		finish(player, "cancelled")
		Net.push(player, "reelTimeout", true)
		return
	end
	-- Bait is only used up when something bites, so reeling in early costs nothing.
	local baitId = session.bait
	if not Gear.baits[baitId].endless then
		if (data.baits[baitId] or 0) < 1 then
			baitId = "Worm"
		else
			data.baits[baitId] -= 1
		end
		if (data.baits[session.bait] or 0) < 1 and data.bait == session.bait then
			data.bait = "Worm"
		end
		Profiles.changed(player)
	end
	local rolled = CatchRoll.roll(session.zoneId, data.rod, baitId, WorldState.read(), roll)
	if data.stats.catches == 0 then
		-- The very first fish is always an easy one.
		rolled.s, rolled.m = "PebbleMinnow", nil
		rolled.w = CatchRoll.weight(rolled.s, data.rod, roll)
	end
	local fight = Rarity.defs[Species.defs[rolled.s].rarity].fight
	if data.stats.catches < 3 then
		fight = math.min(fight, 0.05)
	end
	session.phase = "reel"
	session.rolled = rolled
	session.params = ReelSim.params(fight, Zones.defs[session.zoneId].index, Gear.rods[data.rod].bar)
	session.seed = random:NextInteger(1, 2 ^ 30)
	session.startedAt = os.clock()
	Net.push(player, "bite", { params = session.params, seed = session.seed })
	Net.broadcast("cast", { userId = player.UserId, phase = "reel" })
	task.delay(REEL_TIMEOUT, function()
		if sessions[player] == session then
			finish(player, "escaped")
			Net.push(player, "reelTimeout", true)
		end
	end)
end

function FishingService.cast(player: Player, payload): (boolean, any)
	local data = Profiles.get(player)
	if not data then
		return false, "Still loading, one moment."
	end
	if sessions[player] then
		return false, "Your line is already out."
	end
	if Collection.isFull(data) then
		return false, "Your bag is full. Sell some fish first."
	end
	local ok, zoneId = checkTarget(player, payload.target)
	if not ok then
		return false, zoneId
	end
	if not data.zones[zoneId] then
		return false, "Unlock " .. Zones.defs[zoneId].name .. " on the map to fish here."
	end
	local _, surface = Zones.at(payload.target)
	local target = Vector3.new(payload.target.X, surface :: number, payload.target.Z)
	-- The bait is fixed at the cast; swapping it before the bite would give its speed for free.
	local session = { phase = "waiting", zoneId = zoneId, target = target, bait = data.bait }
	sessions[player] = session
	local seconds = CatchRoll.biteTime(data.rod, data.bait, zoneId, WorldState.read(), roll)
	if data.stats.catches < 3 then
		seconds = math.min(seconds, 2)
	end
	-- The lure needs a moment to fly and land.
	task.delay(seconds + 0.9, bite, player, session)
	Net.broadcast(
		"cast",
		{ userId = player.UserId, phase = "waiting", target = target, rod = data.rod, skin = data.rodSkin }
	)
	return true, { target = target }
end

function FishingService.cancel(player: Player): (boolean, any)
	local session = sessions[player]
	-- Reeling in at the very moment of the bite: the bite wins and the fight goes on.
	if session and session.phase == "waiting" then
		finish(player, "cancelled")
	end
	return true
end

local function announce(player: Player, result)
	local fish = result.fish
	local def = Species.defs[fish.s]
	local rarity = Rarity.defs[def.rarity]
	if rarity.rank >= 4 or fish.m == "Crystal" or fish.m == "Abyssal" then
		Net.broadcast("announce", {
			userId = player.UserId,
			text = string.format(
				"%s caught %s! (%s)",
				player.DisplayName,
				Format.article(FishMath.fullName(fish)),
				rarity.name
			),
			color = rarity.color,
		})
	end
end

function FishingService.reel(player: Player, payload): (boolean, any)
	local session = sessions[player]
	local data = Profiles.get(player)
	if not session or session.phase ~= "reel" or not data then
		return false, "There is nothing on the line."
	end
	local outcome = ReelSim.replay(session.params, session.seed, payload.steps, payload.toggles)
	local elapsed = os.clock() - session.startedAt
	if outcome == "won" and payload.steps * ReelSim.STEP > elapsed + TIME_SLACK then
		outcome = nil -- nobody can play faster than time
	end
	if outcome ~= "won" then
		finish(player, "escaped")
		return true, { caught = false }
	end
	local crew = math.clamp(player:GetAttribute("Crew") or 1, 1, Gear.BOAT_SEATS)
	local result: any = Collection.add(data, session.rolled, 1 + (crew - 1) * CREW_XP)
	result.caught = true
	result.value = FishMath.value(result.fish)
	Profiles.changed(player)
	finish(player, "caught", { s = result.fish.s, m = result.fish.m })
	announce(player, result)
	Bus.fire("catch", player, {
		fish = result.fish,
		isNew = result.isNew,
		record = result.record,
		zoneId = session.zoneId,
	})
	if result.level then
		Bus.fire("level", player, { level = result.level })
	end
	return true, result
end

function FishingService.phase(player: Player): string?
	return sessions[player] and sessions[player].phase
end

function FishingService.start()
	Router.on("cast", FishingService.cast)
	Router.on("cancelCast", FishingService.cancel)
	Router.on("reel", FishingService.reel)
	Players.PlayerRemoving:Connect(function(player)
		if sessions[player] then
			finish(player, "cancelled")
		end
	end)
	local function watch(player: Player)
		player.CharacterRemoving:Connect(function()
			if sessions[player] then
				finish(player, "cancelled")
				Net.push(player, "reelTimeout", true)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return FishingService
