-- The surface of a skinned model: material and shine per role, and colours that move. Shared by rods, boats, bobbers
-- and the pictures in the menu, so a skin looks the same everywhere.
local Finish = {}

-- shade -1 is black, 1 is white.
function Finish.shade(color: Color3, shade: number?): Color3
	local s = shade or 0
	return color:Lerp(if s < 0 then Color3.new() else Color3.new(1, 1, 1), math.abs(s))
end

-- Gives one piece the material of the skin. Without a skin the piece keeps its own.
function Finish.apply(part: BasePart, role: string, skin: any)
	local material = skin and skin.finish and skin.finish[role]
	if material then
		part.Material = (Enum.Material :: any)[material]
	end
	if skin and skin.shine and role == "main" then
		part.Reflectance = skin.shine
	end
end

-- The colour of a role at a moment, or nil when it stands still. The list is a circle, so it never jumps.
function Finish.cycle(skin: any, role: string, now: number): Color3?
	local colors = skin.cycle and skin.cycle[role]
	if not colors then
		return nil
	end
	local at = now / (skin.seconds or 6) % 1 * #colors
	local index = math.floor(at)
	return colors[index + 1]:Lerp(colors[(index + 1) % #colors + 1], at - index)
end

-- The pieces that move with the colours of this skin: { { part, role, shade } }.
function Finish.moving(model: Instance, skin: any): { any }
	local list = {}
	if skin and skin.cycle then
		for _, part in model:GetDescendants() do
			local role = part:IsA("BasePart") and part:GetAttribute("role")
			if role and skin.cycle[role] then
				table.insert(list, { part = part, role = role, shade = part:GetAttribute("shade") or 0 })
			elseif part:IsA("Light") and skin.cycle.glow then
				table.insert(list, { part = part, role = "glow", shade = 0 })
			end
		end
	end
	return list
end

function Finish.paint(list: { any }, skin: any, now: number)
	for _, item in list do
		local color = Finish.cycle(skin, item.role, now)
		if color then
			item.part.Color = Finish.shade(color, item.shade)
		end
	end
end

return Finish
