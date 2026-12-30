-- Builds one boat ("skiff", "reef", "kelp", "abyss") or one rod (its id, like "Coral") as joined parts, named
-- Gear<Boat> or GearRod<Id>. Usage: see save.luau. The chair in assets/Gear.rbxm comes from generate_mesh.
return function(load: (string) -> any, name: string): (Model, string)
	local Kit, Rods = load("kit"), load("rods")
	if Rods.LENGTH[name] then
		local kit = Kit.new("GearRod" .. name)
		kit.fine, kit.scale = true, 10
		Rods[name](kit)
		return kit:finish()
	end
	local kit = Kit.new("Gear" .. string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2))
	load(name)(kit, load("hull"), load("props"))
	return kit:finish()
end
