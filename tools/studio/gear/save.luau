-- Builds boats or rods and stores each as a Model in src/shared/assets/Gear<Name>.rbxm. Studio can post 1 MB at
-- most, so every model has its own file. In Edit mode, through execute_luau, with `lune run tools/serve PORT` running:
--   local function load(name)
--       local m = Instance.new("ModuleScript")
--       m.Source = game:GetService("HttpService"):GetAsync(`http://localhost:PORT/gear/{name}`, true)
--       return require(m)
--   end
--   return load("save")(load, PORT, { "skiff", "Coral" })
local EncodingService = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")
local SerializationService = game:GetService("SerializationService")

return function(load: (string) -> any, port: number, names: { string }): string
	local url = `http://localhost:{port}`
	local report = {}
	for _, name in names do
		local model = load("build")(load, name)
		local parts, triangles = 0, 0
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				parts += 1
				triangles += if part:IsA("PartOperation") then part.TriangleCount else 12
			end
		end
		table.insert(report, `{model.Name}: {parts} parts, {triangles} triangles`)
		local data = SerializationService:SerializeInstancesAsync({ model })
		local body = buffer.tostring(EncodingService:Base64Encode(data))
		local path = HttpService:UrlEncode(`src/shared/assets/{model.Name}.rbxm`)
		local answer = HttpService:PostAsync(`{url}/save?path={path}`, body, Enum.HttpContentType.TextPlain)
		table.insert(report, `{answer}, {buffer.len(data) // 1024} KB`)
	end
	return table.concat(report, "\n")
end
