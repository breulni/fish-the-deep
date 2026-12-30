-- Things in the world that make sound: water against the docks, cloth at the stalls, the diving bells, the aquarium,
-- and the wash and engine of every boat. Found by their tags; only the nearest few really play.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent.Parent
local BoatModels = require(Shared.models.BoatModels)
local FishingFeel = require(Shared.FishingFeel)
local SoundScape = require(Shared.SoundScape)
local Sounds = require(Shared.config.Sounds)
local Store = require(Client.Store)
local Voices = require(script.Parent.Voices)

local WorldSources = {}

local TICK = 0.2
local MAX = 6
local FADE = 0.6
local FORGET = 20 -- seconds out of earshot before the player objects go
local TAGS = { BoatDock = "dock", Market = "stall", DiveBell = "bell", AquariumTank = "tank" }

local slots = {} -- [part] = { [source name] = { loop, seen } }

local function partOf(object: Instance): BasePart?
	if object:IsA("BasePart") then
		return object
	end
	return if object:IsA("Model") then object.PrimaryPart else nil
end

local function add(
	list: { any },
	eye: Vector3,
	part: BasePart?,
	name: string,
	strength: number,
	speed: number
)
	if part and strength > 0 then
		table.insert(list, {
			part = part,
			name = name,
			strength = strength,
			speed = speed,
			range = Sounds.sources[name].range,
			distance = (part.Position - eye).Magnitude,
		})
	end
end

local function manned(model: Model): boolean
	for _, seat in model:GetChildren() do
		if seat:IsA("VehicleSeat") and seat.Occupant then
			return true
		end
	end
	return false
end

local function boat(list: { any }, eye: Vector3, model: Model)
	local id = model:GetAttribute("BoatId")
	local def = type(id) == "string" and Sounds.boats[id] :: any
	local hull = model.PrimaryPart
	if not def or not hull then
		return
	end
	local speed, top = hull.AssemblyLinearVelocity.Magnitude, BoatModels.topSpeed(id :: string)
	local strength, pitch = FishingFeel.wash(speed, top)
	add(list, eye, hull, def.wash, strength, pitch)
	if def.engine then
		strength, pitch = FishingFeel.engine(speed, top, manned(model))
		add(list, eye, hull, def.engine, strength, pitch * def.pitch)
	end
end

local function play(item: any, now: number)
	local mine = slots[item.part] or {}
	slots[item.part] = mine
	local slot = mine[item.name]
	if not slot then
		slot = { loop = Voices.loop(Sounds.sources[item.name], "world", 5, item.part) }
		mine[item.name] = slot
	end
	slot.seen = now
	-- Follow a boat in steps too small to hear.
	local strength = math.round(item.strength * 20) / 20
	slot.loop.speed(item.speed)
	slot.loop.set(strength, if slot.loop.strength == 0 then FADE else TICK)
end

function WorldSources.update()
	local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
	local list = {}
	for tag, name in TAGS do
		for _, object in CollectionService:GetTagged(tag) do
			add(list, eye, partOf(object), name, 1, 1)
		end
	end
	for _, model in CollectionService:GetTagged(BoatModels.TAG) do
		if model:IsA("Model") then
			boat(list, eye, model)
		end
	end
	for _, item in SoundScape.nearest(list, MAX) do
		play(item, now)
	end
	for part, mine in slots do
		for name, slot in mine do
			if not part:IsDescendantOf(workspace) or now - slot.seen > FORGET then
				slot.loop.destroy()
				mine[name] = nil
			elseif slot.seen < now then
				slot.loop.set(0, FADE)
			end
		end
		if not next(mine) then
			slots[part] = nil
		end
	end
end

-- A trip with the diving bell: the door, the winch and the water rushing past, then air on arrival.
local function onArrived(info: any)
	local wasDeep = WorldSources.wasDeep
	WorldSources.wasDeep = info ~= nil and info.deep == true
	if info and (info.deep or wasDeep) then
		Voices.shot("bellRide")
		Voices.shot("bellBubbles")
		task.delay(1.6, Voices.shot, "bellAir")
	end
end

function WorldSources.start()
	Store.on("arrived", onArrived)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt:GetAttribute("Action") == "dive" then
			Voices.shot("bellDoor")
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(WorldSources.update)
			if not ok then
				warn("[WorldSources]", err)
				task.wait(5)
			end
			task.wait(TICK)
		end
	end)
end

return WorldSources
