-- Boats: calling, seats, skippers who leave, disappearing and cheating with the position.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local logic = game:GetService("ServerScriptService").Server.logic
	local BoatModels = require(Shared.models.BoatModels)
	local Boats = require(logic.Boats)
	local Gear = require(Shared.config.Gear)
	local PlayerData = require(logic.PlayerData)
	local expect = t.expect

	local OWNER, FRIEND, THIRD, FOURTH = 1, 2, 3, 4
	local HOME = CFrame.new(0, BoatModels.FLOAT_Y, 0)

	local function sailor(boatId: string?)
		local data = PlayerData.template()
		data.boat = boatId or "Skiff"
		data.boats[data.boat] = true
		return data
	end
	local function always()
		return true
	end
	local function launched(boatId: string?)
		local fleet = Boats.new()
		return Boats.launch(fleet, OWNER, boatId or "Skiff", HOME, 0), fleet
	end

	t.test("every boat in the shop has a model that fits a dock and grows with the price", function()
		local width, length = 0, 0
		for _, id in Gear.BOATS do
			local spec = BoatModels.specs[id]
			expect.truthy(spec.width > width and spec.length > length)
			expect.truthy(spec.width <= 16 and spec.length <= 30)
			width, length = spec.width, spec.length
		end
	end)

	t.test("a skin paints main, trim and lamps and leaves wood, rope and iron alone", function()
		local Paint = require(Shared.models.boats.Paint)
		local Skins = require(Shared.config.Skins)
		for _, id in Gear.BOATS do
			local own = Paint.colors(id)
			for _, skinId in Skins.order.boat do
				local skin = Skins.defs[skinId].colors
				local painted = Paint.colors(id, skin)
				for role, color in own do
					local slot = table.find({ "main", "trim", "glow" }, role)
					expect.equal(painted[role], if slot then skin[slot] else color)
				end
			end
			expect.equal(Paint.colors(id).main, own.main) -- painting one boat never changes the next
		end
	end)

	t.test("only an owned boat can be called, whatever the save says", function()
		local fleet, data = Boats.new(), PlayerData.template()
		expect.falsy(Boats.mayCall(fleet, OWNER, data, {}, 0))
		data.boat = "AbyssCruiser" -- equipped but never bought
		expect.falsy(Boats.mayCall(fleet, OWNER, data, {}, 0))
		data.boat = "Titanic"
		data.boats.Titanic = true
		expect.equal(Boats.choose(data), nil)
		expect.truthy(Boats.mayCall(fleet, OWNER, sailor(), {}, 0))
	end)

	t.test("a skin only shows when it is owned and meant for boats", function()
		local data = sailor()
		local function skin()
			local _, id = Boats.choose(data)
			return id
		end
		data.boatSkin = "RoyalPearl"
		expect.equal(skin(), nil)
		data.skins.boat.RoyalPearl = true
		expect.equal(skin(), "RoyalPearl")
		data.boatSkin, data.skins.boat.LavaVein = "LavaVein", true
		expect.equal(skin(), nil)
		data.boatSkin = 0 / 0
		expect.equal(skin(), nil)
	end)

	t.test("calling twice quickly brings one boat", function()
		local fleet = Boats.new()
		expect.truthy(Boats.mayCall(fleet, OWNER, sailor(), {}, 10))
		local first = Boats.launch(fleet, OWNER, "Skiff", HOME, 10)
		expect.falsy(Boats.mayCall(fleet, OWNER, sailor(), {}, 10.1))
		expect.truthy(Boats.mayCall(fleet, OWNER, sailor(), {}, 13))
		local second = Boats.launch(fleet, OWNER, "Skiff", HOME, 13)
		expect.equal(fleet.boats[OWNER], second)
		Boats.remove(fleet, first) -- cleaning up the old one leaves the new one alone
		expect.equal(fleet.boats[OWNER], second)
	end)

	t.test("a boat with somebody aboard stays where it is", function()
		local _, fleet = launched()
		expect.falsy(Boats.mayCall(fleet, OWNER, sailor(), { FRIEND }, 10))
		expect.falsy(Boats.mayCall(fleet, OWNER, sailor(), { OWNER, FRIEND }, 20))
		expect.falsy(Boats.mayCall(fleet, OWNER, sailor(), { OWNER }, 30))
		expect.truthy(Boats.mayCall(fleet, OWNER, sailor(), {}, 40))
		expect.truthy(Boats.mayCall(fleet, FRIEND, sailor(), {}, 40)) -- boats of others do not matter
	end)

	t.test("two people for one seat in the same frame: the first one gets it", function()
		local boat = launched()
		expect.truthy(Boats.claim(boat, {}, 3, FRIEND, 5))
		expect.falsy(Boats.claim(boat, {}, 3, THIRD, 5))
		expect.truthy(Boats.claim(boat, {}, 2, THIRD, 5))
		-- A claim that never led to sitting down runs out.
		expect.truthy(Boats.claim(boat, {}, 3, FOURTH, 5 + Boats.CLAIM_SECONDS + 0.1))
	end)

	t.test("changing your mind frees the first seat", function()
		local boat = launched()
		expect.truthy(Boats.claim(boat, {}, 3, FRIEND, 5))
		expect.truthy(Boats.claim(boat, {}, 4, FRIEND, 5))
		expect.truthy(Boats.claim(boat, {}, 3, THIRD, 5))
	end)

	t.test("nonsense seats and taken seats are refused", function()
		local boat = launched()
		for _, seat in { 0, 5, 1.5, 0 / 0, math.huge, "1", {}, false } do
			expect.falsy(Boats.claim(boat, {}, seat, FRIEND, 0))
		end
		expect.falsy(Boats.claim(boat, {}, nil, FRIEND, 0))
		expect.falsy(Boats.claim(boat, { [2] = THIRD }, 2, FRIEND, 0))
		expect.falsy(Boats.claim(boat, { [2] = FRIEND }, 2, FRIEND, 0))
	end)

	t.test("the wheel is for the owner while aboard, otherwise for anybody", function()
		local boat = launched()
		expect.falsy(Boats.claim(boat, { [2] = OWNER }, 1, FRIEND, 0))
		expect.truthy(Boats.claim(boat, { [3] = THIRD }, 1, FRIEND, 0))
	end)

	t.test("the owner takes the wheel back by sitting down, and places are traded", function()
		local boat = launched()
		local seats = { [1] = FRIEND, [3] = OWNER }
		local moves = Boats.reseat(boat, seats, true, 10)
		expect.deepEqual(moves, { { user = OWNER, seat = 1 }, { user = FRIEND, seat = 3 } })
		Boats.reserve(boat, moves, 10)
		expect.equal(Boats.reseat(boat, seats, true, 10.2), nil) -- already being done
		expect.falsy(Boats.claim(boat, {}, 3, THIRD, 10.2)) -- nobody slips in between
		expect.equal(Boats.reseat(boat, { [1] = OWNER, [3] = FRIEND }, true, 12), nil)
	end)

	t.test("skipper leaves the server mid-ride: a crew member takes over", function()
		local boat = launched()
		expect.equal(Boats.reseat(boat, { [3] = FRIEND, [4] = THIRD }, true, 0), nil) -- owner only stood up
		local moves = Boats.reseat(boat, { [3] = FRIEND, [4] = THIRD }, false, 0)
		expect.deepEqual(moves, { { user = FRIEND, seat = 1 } })
		Boats.reserve(boat, moves, 0)
		expect.equal(Boats.reseat(boat, { [4] = THIRD }, false, 0.2), nil)
		-- The new skipper leaves too before sitting down.
		local again = Boats.reseat(boat, { [4] = THIRD }, false, 3)
		expect.deepEqual(again, { { user = THIRD, seat = 1 } })
		expect.equal(Boats.reseat(boat, {}, false, 9), nil)
	end)

	t.test("the owner comes back to the server and still owns the boat", function()
		local boat, fleet = launched()
		Boats.forget(fleet, OWNER)
		expect.equal(fleet.boats[OWNER], boat)
		expect.falsy(Boats.mayCall(fleet, OWNER, sailor(), { FRIEND }, 100))
		local moves = Boats.reseat(boat, { [1] = FRIEND, [2] = OWNER }, true, 100)
		expect.equal(moves and moves[1].user, OWNER)
	end)

	t.test("the dead, dummies and doubles do not count as crew", function()
		local seats = Boats.seated({
			[1] = { user = OWNER, alive = true },
			[2] = { user = FRIEND, alive = false },
			[3] = { user = nil, alive = true },
			[4] = { user = OWNER, alive = true },
		})
		expect.deepEqual(seats, { [1] = OWNER })
		expect.equal(Boats.count(seats), 1)
		expect.equal(Boats.count({ OWNER, FRIEND, THIRD, FOURTH }), 4)
		expect.equal(Boats.seatOf({ [3] = FRIEND }, FRIEND), 3)
	end)

	t.test("an empty boat disappears after a minute, not while somebody needs it", function()
		local boat = launched()
		expect.falsy(Boats.expired(boat, 0, false, 59))
		expect.falsy(Boats.expired(boat, 1, false, 61)) -- somebody climbed on at the last moment
		expect.falsy(Boats.expired(boat, 0, false, 62))
		expect.falsy(Boats.expired(boat, 0, false, 121))
		expect.truthy(Boats.expired(boat, 0, false, 122))
		expect.falsy(Boats.expired(boat, 0, true, 500)) -- the owner stands next to it
	end)

	t.test("every boat at full speed is fine, also with a bad connection", function()
		for _, id in Gear.BOATS do
			local boat = launched(id)
			local z, now = 0, 0
			for step = 1, 200 do
				now += 0.2
				z -= Gear.boats[id].speed * 0.2
				-- Now and then two seconds of updates arrive at once.
				if step % 40 > 10 then
					expect.equal(Boats.check(boat, CFrame.new(0, 0.4, math.max(z, -3000)), now), nil)
				end
			end
		end
	end)

	t.test("teleporting, flying, diving, flipping and leaving the sea put the boat back", function()
		local function put(at: CFrame)
			local boat = launched()
			expect.equal(Boats.check(boat, CFrame.new(3, 0.4, -4), 0.2), nil)
			local back = Boats.check(boat, at, 0.4)
			expect.truthy(back)
			expect.near(back.X, 3, 0.01)
			expect.near(back.Z, -4, 0.01)
			expect.equal(Boats.check(boat, back, 0.6), nil) -- and all is well again
		end
		put(CFrame.new(0, 0.4, -900))
		put(CFrame.new(3, 40, -4))
		put(CFrame.new(3, -20, -4))
		put(CFrame.new(3, 0.4, -4) * CFrame.Angles(0, 0, math.pi))
		put(CFrame.new(0 / 0, 0.4, -4))
		put(CFrame.new(math.huge, 0.4, -4))
	end)

	t.test("a boat that is a bit too fast all the time gets caught", function()
		local boat, z, caught = launched(), 0, false
		for step = 1, 100 do
			z -= Gear.boats.Skiff.speed * 2 * 0.2
			caught = caught or Boats.check(boat, CFrame.new(0, 0.4, z), step * 0.2) ~= nil
		end
		expect.truthy(caught)
	end)

	t.test("the sea has an edge", function()
		local boat = launched()
		boat.last = Vector3.new(BoatModels.SEA.maxX, 0.4, 0)
		expect.equal(Boats.check(boat, CFrame.new(BoatModels.SEA.maxX + 10, 0.4, 0), 1), nil)
		expect.truthy(Boats.check(boat, CFrame.new(BoatModels.SEA.maxX + 30, 0.4, 0), 2))
	end)

	t.test("eight boats fit at one dock and a ninth hears it is full when there is no water left", function()
		local dock = CFrame.new(0, 0, 50)
		local spots = Boats.dockSpots(dock, 2, 30)
		local others = {}
		for _ = 1, 8 do
			local spot = Boats.freeSpot(spots, others, 19, always)
			expect.truthy(spot)
			table.insert(others, spot.Position)
		end
		-- The first one lies straight in front of the dock.
		expect.near(others[1].X, 0, 0.01)
		expect.near(others[1].Z, 50 - 1 - 1.5 - 15, 0.01)
		expect.equal(
			Boats.freeSpot(spots, others, 19, function()
				return false
			end),
			nil
		)
	end)

	t.test("a boat called without a dock appears close by, level and inside the sea", function()
		local edge = CFrame.new(BoatModels.SEA.maxX - 2, 3, 0) * CFrame.Angles(0.6, 1, 0.3)
		local spot = Boats.freeSpot(Boats.openSpots(edge, 24), {}, 19, always)
		expect.truthy(spot)
		expect.truthy(spot.X <= BoatModels.SEA.maxX)
		expect.near(spot.Y, BoatModels.FLOAT_Y, 0.001)
		expect.near(spot.UpVector.Y, 1, 0.001)
	end)

	t.test("standing on deck counts as aboard, swimming next to it does not", function()
		expect.truthy(Boats.onDeck("Skiff", Vector3.new(2, 4.3, -3)))
		expect.falsy(Boats.onDeck("Skiff", Vector3.new(9, 4.3, 0)))
		expect.falsy(Boats.onDeck("Skiff", Vector3.new(0, 0, 0)))
		expect.falsy(Boats.onDeck("Skiff", Vector3.new(0, 60, 0)))
	end)

	t.test(
		"handling: reaches top speed, stops, reverses slowly and turns right with the stick right",
		function()
			local state = { speed = 0, turn = 0 }
			local function sail(throttle, steer, seconds, blocked)
				for _ = 1, seconds * 60 do
					BoatModels.drive(state, throttle, steer, 80, if blocked then 0 else state.speed, 1 / 60)
				end
			end
			sail(1, 0, 3)
			expect.near(state.speed, 80, 0.1)
			sail(0, 0, 3)
			expect.near(state.speed, 0, 0.1)
			sail(-1, 0, 3)
			expect.near(state.speed, -32, 0.1)
			sail(5, 1, 3) -- a forged stick is no faster
			expect.near(state.speed, 80, 0.1)
			expect.truthy(state.turn < 0)
			sail(1, 0, 5, true) -- pushing against a dock stores nothing up
			expect.truthy(state.speed <= 12)
		end
	)

	t.test("the edge of the sea stops a boat going out, never one coming back", function()
		local sea = BoatModels.SEA
		local corner = Vector3.new(sea.maxX + 1, 0, sea.minZ - 1)
		local out = BoatModels.keepInside(corner, Vector3.new(10, 0, -10))
		expect.equal(out.Magnitude, 0)
		local home = BoatModels.keepInside(corner, Vector3.new(-10, 0, 10))
		expect.equal(home.X, -10)
		expect.equal(home.Z, 10)
	end)
end
