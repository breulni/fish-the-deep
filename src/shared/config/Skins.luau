-- Every look in the game: rods, boats, bobbers and boat wakes. A skin never changes speed, bites, odds or coins.
-- Each one has exactly one free road: coins, or need (something to reach by playing, see shared/SkinNeeds).
-- Fields: id, name, colors { main, trim, glow }, text? (what is special about it) and
--   coins | need  price, or { kind, n, of? }
--   finish?       { main?, trim?, glow? } materials instead of the ones of the model; shine? = reflectance of main
--   cycle?        { main?, trim?, glow? } lists of colours it slowly moves through; seconds? for one round
--   fx?           particles around it: a name from client/world/SkinFx
--   shape?        bobbers only: a form from models/BobberModels; light? = it is a small lamp
--   emission?     wakes only: how much the trail gives light, 0..1
local looks = script.Parent.looks

local Skins = {}

Skins.KINDS = { "rod", "boat", "bobber", "wake" }
Skins.names = { rod = "Rods", boat = "Boats", bobber = "Bobbers", wake = "Wakes" }
Skins.order = {} -- [kind] = ids in the order of the shop
Skins.defs = {}

local FILES = { rod = looks.Rods, boat = looks.Boats, bobber = looks.Bobbers, wake = looks.Wakes }

for _, kind in Skins.KINDS do
	Skins.order[kind] = {}
	for _, def in require(FILES[kind]) :: { any } do
		assert(not Skins.defs[def.id], `two skins are called {def.id}`)
		def.kind = kind
		Skins.defs[def.id] = def
		table.insert(Skins.order[kind], def.id)
	end
end

-- The definition when id is a skin of this kind, otherwise nil. Takes anything.
function Skins.get(kind: string, id: any): any
	local def = if type(id) == "string" then Skins.defs[id] else nil
	return if def and def.kind == kind then def else nil
end

return Skins
