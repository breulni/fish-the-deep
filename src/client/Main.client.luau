-- Client entry point: feeds server pushes into the Store and starts every screen and view.
-- Any module in ui/ or world/ with start() is started; adding a screen never means editing this file.
local Store = require(script.Parent.Store)
local Api = require(script.Parent.Api)

local waiting, started = {}, false
Api.push.OnClientEvent:Connect(function(channel, data)
	if started then
		Store.set(channel, data)
	else
		table.insert(waiting, { channel, data })
	end
end)

require(script.Parent.Fishing).start()
require(script.Parent.MonsterFight).start()
require(script.Parent.Controls).start()
for _, name in { "world", "ui" } do
	local folder = script.Parent:FindFirstChild(name)
	for _, module in if folder then folder:GetChildren() else {} do
		if module:IsA("ModuleScript") then
			-- One broken screen should not take the others down.
			local ok, err = pcall(function()
				local view = require(module)
				if view.start then
					view.start()
				end
			end)
			if not ok then
				warn("[Client]", module.Name, "failed to start:", err)
			end
		end
	end
end

started = true
for _, item in waiting do
	Store.set(item[1], item[2])
end
waiting = {}
