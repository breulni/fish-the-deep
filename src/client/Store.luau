-- Tiny observable store. Server pushes land here under their channel name and every screen listens.
-- Keys are listed in docs/ARCHITECTURE.md.
local Store = {}
local values = {}
local listeners = {}

function Store.get(key: string): any
	return values[key]
end

function Store.set(key: string, value: any)
	values[key] = value
	for _, fn in table.clone(listeners[key] or {}) do
		task.spawn(fn, value)
	end
end

-- Calls fn on every following change. Returns a disconnect function.
function Store.on(key: string, fn: (any) -> ()): () -> ()
	listeners[key] = listeners[key] or {}
	table.insert(listeners[key], fn)
	return function()
		local index = table.find(listeners[key], fn)
		if index then
			table.remove(listeners[key], index)
		end
	end
end

-- Like on, but also calls fn right now with the current value (may be nil).
function Store.observe(key: string, fn: (any) -> ()): () -> ()
	local disconnect = Store.on(key, fn)
	task.spawn(fn, values[key])
	return disconnect
end

-- kind: "good", "bad" or "info"
function Store.toast(text: string, kind: string?)
	Store.set("toast", { text = text, kind = kind or "info" })
end

-- True while a fish or a monster is on the line; also while it is landing when landing is true.
function Store.fighting(landing: boolean?): boolean
	local state = values.fishing
	local phase = if state then state.phase else nil
	return phase == "reel" or phase == "monster" or (landing == true and phase == "landing")
end

return Store
