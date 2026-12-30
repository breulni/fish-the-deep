-- A rod or boat from the shop as a small 3D picture. GearIcon.new({ Size =, Parent = }, "rod", "Coral", skinId?)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BoatModels = require(Shared.models.BoatModels)
local RodModels = require(Shared.models.RodModels)
local Kit = require(script.Parent.Kit)

local GearIcon = {}

local FOV = 24
local ROD_CLOSE = 3.4 -- studs of a rod in view: the grip and the reel tell rods apart, the thin tip does not

function GearIcon.new(props: Kit.Props, kind: "rod" | "boat", id: string, skinId: string?): ViewportFrame
	local base: Kit.Props = {
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(128, 138, 154),
		LightColor = Color3.fromRGB(255, 240, 214),
		LightDirection = Vector3.new(-0.5, -1, -0.7),
	}
	for key, value in props do
		base[key] = value
	end
	local frame = Kit.make("ViewportFrame", base)
	local model = if kind == "rod" then RodModels.build(id, skinId) else BoatModels.build(id, skinId)
	-- Welds do not move anything in a picture, but the assembly has to stand at the origin.
	model:PivotTo(CFrame.identity)
	model.Parent = frame
	local box, size = model:GetBoundingBox()
	local camera = Kit.make("Camera", { FieldOfView = FOV, Parent = frame })
	local slope = 2 * math.tan(math.rad(FOV / 2))
	if kind == "rod" then
		-- Lying diagonally with the grip in the lower left corner.
		local center = Vector3.new(0, 0, -ROD_CLOSE * 0.32)
		local view = CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-24))
		camera.CFrame = CFrame.new(center) * view * CFrame.new(0, 0, ROD_CLOSE * 0.62 / slope)
	else
		local view = CFrame.Angles(0, math.rad(-128), 0) * CFrame.Angles(math.rad(-14), 0, 0)
		camera.CFrame = CFrame.new(box.Position) * view * CFrame.new(0, 0, size.Magnitude * 0.72 / slope)
	end
	frame.CurrentCamera = camera
	return frame
end

return GearIcon
