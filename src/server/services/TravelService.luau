-- Moves players: spawning, fast travel between unlocked zones and the diving bells to the deep areas.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Server.Net)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)
local Zones = require(Shared.config.Zones)

local TravelService = {}

local BELL_RANGE = 25
local RESPAWN_SECONDS = 3
local busy = {} -- [player] = true during a move

local function arrival(zoneId: string, deep: boolean?): BasePart?
	local world = workspace:FindFirstChild("World")
	local folder = world and world:FindFirstChild(zoneId)
	local part = folder and folder:FindFirstChild(if deep then "DeepArrival" else "Arrival", true)
	return if part and part:IsA("BasePart") then part else nil
end

function TravelService.move(player: Player, zoneId: string, deep: boolean?): boolean
	local target, character = arrival(zoneId, deep), player.Character
	if busy[player] or not target or not character or not character.PrimaryPart then
		return false
	end
	busy[player] = true
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		humanoid.Sit = false
		task.wait(0.2) -- the seat weld has to break before the character moves
	end
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 4)
	end)
	if character.Parent then
		local offset = CFrame.new((math.random() - 0.5) * 6, 3.5, (math.random() - 0.5) * 4)
		character:PivotTo(target.CFrame * offset)
		player.RespawnLocation = arrival(zoneId, deep) :: any
	end
	busy[player] = nil
	Net.push(player, "arrived", { zoneId = zoneId, deep = deep == true, at = target.CFrame })
	return true
end

local function travel(player: Player, payload): (boolean, any)
	local data = Profiles.get(player)
	local zone = type(payload.zoneId) == "string" and Zones.defs[payload.zoneId]
	if not data or not zone then
		return false, "Unknown zone."
	elseif not data.zones[payload.zoneId] then
		return false, "Unlock this zone first."
	end
	return TravelService.move(player, payload.zoneId), "One moment, try again."
end

local function dive(player: Player): (boolean, any)
	local data = Profiles.get(player)
	local root = player.Character and player.Character.PrimaryPart
	if not data or not root then
		return false, "Wait until you are back."
	end
	for _, bell in CollectionService:GetTagged("DiveBell") do
		if bell:IsA("BasePart") and (bell.Position - root.Position).Magnitude <= BELL_RANGE then
			local zoneId = bell:GetAttribute("ZoneId")
			if not data.zones[zoneId] then
				return false, "Unlock " .. Zones.defs[zoneId].name .. " first."
			end
			return TravelService.move(player, zoneId, bell:GetAttribute("Down") == true),
				"One moment, try again."
		end
	end
	return false, "Stand next to a diving bell."
end

-- New and returning players always start in Sunny Shallows.
function TravelService.spawn(player: Player)
	local start = arrival("SunnyShallows")
	if start then
		player.RespawnLocation = start :: any
	end
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.Died:Once(function()
				task.wait(RESPAWN_SECONDS)
				if player.Parent == Players and player.Character == character then
					player:LoadCharacterAsync()
				end
			end)
		end
	end)
	player:LoadCharacterAsync()
end

function TravelService.start()
	Router.on("travel", travel)
	Router.on("dive", dive)
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
end

return TravelService
