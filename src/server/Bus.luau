-- Events between server systems, so quests, daily tasks and the tournament never touch the fishing code.
-- "catch"  (player, { fish, isNew, record, zoneId })
-- "sell"   (player, { count, coins })
-- "buy"    (player, { kind = "rod"|"bag"|"bait"|"boat", id })
-- "unlock" (player, { zoneId })
-- "level"  (player, { level })
-- "page"   (player, { zoneId })
-- "loaded" (player, {})
local Bus = {}
local listeners = {}

function Bus.on(event: string, fn: (Player, any) -> ())
	listeners[event] = listeners[event] or {}
	table.insert(listeners[event], fn)
end

function Bus.fire(event: string, player: Player, info: any)
	for _, fn in listeners[event] or {} do
		local ok, err = pcall(fn, player, info)
		if not ok then
			warn(string.format("[Bus] %s listener failed: %s", event, tostring(err)))
		end
	end
end

return Bus
