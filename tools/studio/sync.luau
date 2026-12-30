-- Pulls scripts from tools/serve into the open place. Run in Edit mode through execute_luau:
--   local m = Instance.new("ModuleScript")
--   m.Source = game:GetService("HttpService"):GetAsync("http://localhost:35810/sync")
--   return require(m)(35810, "")           -- everything
--   return require(m)(35810, "ServerScriptService/Server/world/zones/CoralReef")   -- one part
-- Everything below the given path is replaced, so removed files disappear and require() never returns old code.
local EncodingService = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")
local SerializationService = game:GetService("SerializationService")

return function(port: number, only: string): string
	local url = `http://localhost:{port}/files?only={HttpService:UrlEncode(only)}`
	local files = HttpService:JSONDecode(HttpService:GetAsync(url, true))
	local function split(path)
		local names = string.split(path, "/")
		local parent = game:GetService(names[1])
		return names, parent
	end
	if only == "" then
		for _, root in
			{
				"ReplicatedStorage/Shared",
				"ServerScriptService/Server",
				"ServerScriptService/StudioTest",
				"StarterPlayer/StarterPlayerScripts/Client",
				"StarterPlayer/StarterPlayerScripts/StudioTest",
				"ServerStorage/UnitTest",
			}
		do
			local names, at = split(root)
			for index = 2, #names do
				at = at and at:FindFirstChild(names[index])
			end
			if at then
				at:Destroy()
			end
		end
	end
	for _, file in files do
		local names, parent = split(file.path)
		for index = 2, #names - 1 do
			local child = parent:FindFirstChild(names[index])
			if not child then
				child = Instance.new("Folder")
				child.Name = names[index]
				child.Parent = parent
			end
			parent = child
		end
		local old = parent:FindFirstChild(names[#names])
		if old then
			old:Destroy()
		end
		if file.class == "Model" then
			local data = EncodingService:Base64Decode(buffer.fromstring(file.source))
			local model = SerializationService:DeserializeInstancesAsync(data)[1]
			model.Name = names[#names]
			model.Parent = parent
			continue
		end
		local script = Instance.new(file.class)
		script.Name = names[#names]
		script.Source = file.source
		script.Parent = parent
	end
	return `{#files} scripts synced`
end
