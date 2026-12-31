-- Studio multiplayer test, client half. Does exactly what the server half asks, through the real client code.
-- Never part of the game: tools/studio is only pushed into Studio for a test session.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StudioTestService = game:GetService("StudioTestService")
local channel = ReplicatedStorage:WaitForChild("TestChannel", 10)
if not channel then
	return
end
local bridge = ReplicatedStorage:WaitForChild("DevClient")
local Client = script.Parent.Parent:WaitForChild("Client")
local Api = require(Client.Api)
local Fishing = require(Client.Fishing)
local Store = require(Client.Store)

local seen = { casts = 0, announces = 0, errors = {} }
Store.on("cast", function()
	seen.casts += 1
end)
Store.on("announce", function()
	seen.announces += 1
end)
game:GetService("LogService").MessageOut:Connect(function(message, kind)
	-- Studio's own CoreGui logs errors for the fake test accounts.
	local ours = kind == Enum.MessageType.MessageError or string.find(message, "[Client]", 1, true)
	if ours and not string.find(message, "[Roblox]", 1, true) then
		table.insert(seen.errors, message)
	end
end)

local fishing = false
local steering
task.spawn(function()
	bridge:Invoke("auto", true)
	while true do
		task.wait(0.3)
		if fishing and (Store.get("fishing") or {}).phase == "idle" then
			Fishing.cast()
		end
	end
end)

channel.OnClientInvoke = function(command, a, b)
	if command == "request" then
		return Api.request(a, b)
	elseif command == "fishing" then
		fishing = a
		return true
	elseif command == "cast" then
		Fishing.cast()
		local phase = Store.get("fishing").phase
		return phase == "waiting" or phase == "reel" or phase == "monster", phase
	elseif command == "steer" then
		local humanoid = Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		-- The engine fills these from real keys every frame, so hold them the same way.
		if steering then
			steering:Disconnect()
			steering = nil
		end
		if a ~= 0 and seat and seat:IsA("VehicleSeat") then
			steering = RunService.PreSimulation:Connect(function()
				seat.ThrottleFloat = a
			end)
		end
		return seat ~= nil
	elseif command == "flood" then
		local limited, answered = 0, 0
		for _ = 1, 80 do
			task.spawn(function()
				local _, message = Api.request("keep", { id = -1, keep = true })
				answered += 1
				if message == "Slow down a little." then
					limited += 1
				end
			end)
		end
		repeat
			task.wait(0.1)
		until answered == 80
		return limited
	elseif command == "report" then
		local state = ReplicatedStorage:FindFirstChild("WorldState")
		return {
			casts = seen.casts,
			announces = seen.announces,
			errors = seen.errors,
			monsters = if workspace:FindFirstChild("Monsters") then #workspace.Monsters:GetChildren() else 0,
			screens = #Players.LocalPlayer.PlayerGui:GetChildren(),
			event = state and state:GetAttribute("EventId") or "",
		}
	elseif command == "looks" then
		local player = Players:GetPlayerByUserId(a)
		local rod = player and player.Character and player.Character:FindFirstChild("Rod")
		local seenLooks = { rod = rod and rod:GetAttribute("Skin") }
		for _, model in workspace.CastViews:GetChildren() do
			if model.Name == "Bobber" and model:GetAttribute("Skin") then
				seenLooks.bobber = model:GetAttribute("Skin")
			end
		end
		return seenLooks
	elseif command == "leaveTest" then
		task.delay(0.1, function()
			StudioTestService:LeaveTest()
		end)
		return true
	end
	return nil
end
