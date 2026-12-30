-- Saves generated meshes from the open place into the repo as one .rbxm. Run in Edit mode through execute_luau:
--   local m = Instance.new("ModuleScript")
--   m.Source = game:GetService("HttpService"):GetAsync("http://localhost:PORT/export")
--   return require(m)(PORT, "src/server/assets/Reef.rbxm", {
--       { name = "Hut", from = workspace.SomeModel, turn = 90, collision = "PreciseConvexDecomposition" },
--   })
-- The file holds a Folder with one MeshPart per item: anchored, front towards -Z after `turn` degrees around Y.
-- Items already in the file and not in the list are kept, so a zone can grow in steps.
-- collision: "Box" (default, cheap), "Hull", "PreciseConvexDecomposition" (walk on it), or false for scenery.
local EncodingService = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")
local SerializationService = game:GetService("SerializationService")

return function(port: number, path: string, items: { any }): string
	local url = `http://localhost:{port}`
	local folder
	local names = string.split(string.gsub(path, "%.rbxm$", ""), "/")
	local mount = if names[2] == "shared" then "ReplicatedStorage/Shared" else "ServerScriptService/Server"
	local target = mount .. "/" .. table.concat(names, "/", 3)
	for _, file in
		HttpService:JSONDecode(HttpService:GetAsync(`{url}/files?only={HttpService:UrlEncode(target)}`, true))
	do
		if file.class == "Model" and file.path == target then
			local data = EncodingService:Base64Decode(buffer.fromstring(file.source))
			folder = SerializationService:DeserializeInstancesAsync(data)[1]
		end
	end
	if not folder then
		folder = Instance.new("Folder")
	end
	folder.Name = names[#names]
	folder.Parent = workspace -- a collision shape is only worked out for parts in the world
	for _, item in items do
		local source = if item.from:IsA("MeshPart")
			then item.from
			else item.from:FindFirstChildWhichIsA("MeshPart", true)
		local old = folder:FindFirstChild(item.name)
		if old then
			old:Destroy()
		end
		local part = source:Clone()
		part:ClearAllChildren()
		for _, look in source:GetChildren() do
			if look:IsA("SurfaceAppearance") then
				look:Clone().Parent = part
			end
		end
		part.Name = item.name
		part.Anchored = true
		part.CanTouch = false
		part.CanCollide = item.collision ~= false
		part.RenderFidelity = Enum.RenderFidelity.Automatic
		part.PivotOffset = CFrame.Angles(0, math.rad(item.turn or 0), 0)
		part.CFrame = CFrame.new()
		part.Parent = folder
		part.CollisionFidelity = Enum.CollisionFidelity[item.collision or "Box"]
	end
	task.wait(4) -- the shapes are worked out in the background; saving too early stores "Default"
	folder.Parent = nil
	local data = SerializationService:SerializeInstancesAsync({ folder })
	local body = buffer.tostring(EncodingService:Base64Encode(data))
	return HttpService:PostAsync(
		`{url}/save?path={HttpService:UrlEncode(path)}`,
		body,
		Enum.HttpContentType.TextPlain
	) .. ` with {#folder:GetChildren()} meshes`
end
