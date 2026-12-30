-- Small building helpers shared by all zone builders.
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local WorldKit = {}

-- WorldKit.part({ Size =, CFrame =, Color =, Material =, Parent =, ... }). Anchored; no shadow for tiny parts.
function WorldKit.part(props: { [string]: any }): any
	local part = Instance.new(props.ClassName or "Part") :: any
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		if key ~= "Parent" and key ~= "ClassName" then
			part[key] = value
		end
	end
	if props.CastShadow == nil and part.Size.Magnitude < 3 then
		part.CastShadow = false
	end
	part.Parent = props.Parent
	return part
end

-- Pure scenery: no collision and, importantly, invisible to the cast check, so it never blocks a line.
function WorldKit.decor(props: { [string]: any }): any
	local part = WorldKit.part(props)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- Places a mesh from server/assets/<library>.rbxm, standing with its foot on the given CFrame, front towards -Z.
-- options: height or length (studs, keeps proportions) or scale; decor = true for scenery without collision that
-- never blocks a line; color tints; sink = studs below the ground.
function WorldKit.mesh(
	library: string,
	name: string,
	cframe: CFrame,
	parent: Instance,
	options: any?
): MeshPart
	local o = options or {}
	local source = script.Parent.Parent.assets[library][name] :: MeshPart
	local part = source:Clone()
	local size = source.Size
	local scale = o.scale
		or (o.height and o.height / size.Y)
		or (o.length and o.length / math.max(size.X, size.Z))
		or 1
	part.Size = size * scale
	part.Anchored = true
	part.CFrame = cframe
		* CFrame.new(0, part.Size.Y / 2 - (o.sink or 0), 0)
		* source.PivotOffset.Rotation:Inverse()
	if o.color then
		part.Color = o.color
	end
	if o.decor then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	if part.Size.Magnitude < 3 then
		part.CastShadow = false
	end
	part.Parent = parent
	return part
end

function WorldKit.folder(name: string, parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function WorldKit.light(parent: BasePart, color: Color3, range: number, brightness: number?): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 1
	light.Shadows = false
	light.Parent = parent
	return light
end

function WorldKit.tag(instance: Instance, tag: string)
	CollectionService:AddTag(instance, tag)
end

-- Where players appear. Its front (-Z of the CFrame) should look at the water.
function WorldKit.arrival(cframe: CFrame, parent: Instance, name: string?): SpawnLocation
	return WorldKit.part({
		ClassName = "SpawnLocation",
		Name = name or "Arrival",
		CFrame = cframe,
		Size = Vector3.new(10, 1, 8),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Neutral = true,
		Duration = 0,
		Parent = parent,
	})
end

-- A prompt that opens a client screen ("Market", "Shop", "Book", ...). The client reads the Screen attribute.
function WorldKit.station(
	part: BasePart,
	screen: string,
	actionText: string,
	objectText: string
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY -- X casts the line
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Screen", screen)
	prompt.Parent = part
	return prompt
end

-- Weathered wooden board with painted Oswald letters and an iron-dark rail along the top and bottom. color is the
-- paint: it tints the letters a little and draws the thin line around them.
function WorldKit.sign(text: string, cframe: CFrame, size: Vector3, color: Color3, parent: Instance): BasePart
	local linen = Color3.fromRGB(232, 222, 200)
	local board = WorldKit.decor({
		Name = "Sign",
		CFrame = cframe,
		Size = size,
		Color = Color3.fromRGB(68, 53, 41):Lerp(color, 0.08),
		Material = Enum.Material.WoodPlanks,
		Parent = parent,
	})
	local rail = math.clamp(size.Y * 0.1, 0.15, 0.4)
	for _, side in { -1, 1 } do
		WorldKit.decor({
			Name = "SignRail",
			CFrame = cframe * CFrame.new(0, side * (size.Y - rail) / 2, 0),
			Size = Vector3.new(size.X + rail * 1.6, rail, size.Z + rail * 0.8),
			Color = Color3.fromRGB(50, 38, 30),
			Material = Enum.Material.Wood,
			CastShadow = false,
			Parent = parent,
		})
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = math.clamp(120 / size.Y, 10, 40) -- scaled text stops at 100 pixels
		gui.LightInfluence = 0.7 -- painted wood goes dark at night, but never unreadable
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.new(1, -16, 0.7, 0)
		frame.Parent = gui
		local line = Instance.new("UIStroke")
		line.Color = linen:Lerp(color, 0.5)
		line.Thickness = 2
		line.Transparency = 0.45
		line.Parent = frame
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.new(1, -24, 0.92, 0)
		label.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
		label.TextScaled = true
		label.TextColor3 = linen:Lerp(color, 0.12)
		label.TextTransparency = 0.08 -- the grain shows through old paint
		label.Text = string.upper(text)
		label.Parent = frame
		gui.Parent = board
	end
	return board
end

-- Terrain in chunks, because one very large fill freezes the server.
function WorldKit.fill(cframe: CFrame, size: Vector3, material: Enum.Material)
	local step = 256
	for x = 0, math.ceil(size.X / step) - 1 do
		for z = 0, math.ceil(size.Z / step) - 1 do
			local width = math.min(step, size.X - x * step)
			local depth = math.min(step, size.Z - z * step)
			local offset =
				Vector3.new(-size.X / 2 + x * step + width / 2, 0, -size.Z / 2 + z * step + depth / 2)
			Workspace.Terrain:FillBlock(
				cframe * CFrame.new(offset),
				Vector3.new(width, size.Y, depth),
				material
			)
		end
	end
end

return WorldKit
