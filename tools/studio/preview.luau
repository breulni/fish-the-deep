-- Builds one part of the game in Edit mode so it can be looked at without a playtest. Run through execute_luau:
--   local m = Instance.new("ModuleScript")
--   m.Source = game:GetService("HttpService"):GetAsync("http://localhost:<port>/preview")
--   return require(m)(<port>, { zone = "CoralReef", look = "surface" })   -- or look = "deep"
-- Scripts go to ServerStorage.Preview_<port>, so agents never touch each other's code or the real scripts.
-- The model lands in workspace.Preview.<zone>. Other options: extra = "AquariumHall"; run = function body as string
-- that receives (Shared, Server, Client, folder) and may build anything in folder; name = folder name for run.
local HttpService = game:GetService("HttpService")

return function(port: number, options: any): string
	local files = HttpService:JSONDecode(HttpService:GetAsync(`http://localhost:{port}/files`, true))
	local rootName = "Preview_" .. port
	local storage = game:GetService("ServerStorage")
	local old = storage:FindFirstChild(rootName)
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = rootName
	-- ReplicatedStorage/Shared -> Preview_<port>/Shared, and scripts are pointed at it.
	for _, file in files do
		local names = string.split(file.path, "/")
		local start = table.find(names, "Shared")
			or table.find(names, "Server")
			or table.find(names, "Client")
		if start and (file.class == "ModuleScript" or file.class == "Model") then
			local parent: Instance = root
			for index = start, #names - 1 do
				local child = parent:FindFirstChild(names[index])
				if not child then
					child = Instance.new("Folder")
					child.Name = names[index]
					child.Parent = parent
				end
				parent = child
			end
			if file.class == "Model" then
				local data = game:GetService("EncodingService"):Base64Decode(buffer.fromstring(file.source))
				local model = game:GetService("SerializationService"):DeserializeInstancesAsync(data)[1]
				model.Name = names[#names]
				model.Parent = parent
				continue
			end
			local source = file.source
			local here = `game:GetService("ServerStorage").{rootName}`
			source = string.gsub(source, 'game:GetService%("ReplicatedStorage"%)%.Shared', here .. ".Shared")
			source = string.gsub(
				source,
				'game:GetService%("ReplicatedStorage"%):WaitForChild%("Shared"%)',
				here .. ".Shared"
			)
			source = string.gsub(source, "ReplicatedStorage%.Shared", here .. ".Shared")
			source = string.gsub(source, 'ReplicatedStorage:WaitForChild%("Shared"%)', here .. ".Shared")
			local module = Instance.new("ModuleScript")
			module.Name = names[#names]
			module.Source = source
			module.Parent = parent
		end
	end
	root.Parent = storage
	local Shared, Server, Client = root.Shared, root.Server, root.Client
	local preview = workspace:FindFirstChild("Preview")
	if not preview then
		preview = Instance.new("Folder")
		preview.Name = "Preview"
		preview.Parent = workspace
	end
	local name = options.zone or options.extra or options.name or rootName
	local previous = preview:FindFirstChild(name)
	if previous then
		previous:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = preview

	if options.zone then
		local Zones = require(Shared.config.Zones)
		local center, deep = Zones.center(options.zone), Zones.deepCenter(options.zone)
		-- Clean water and sand again, because builders may shape the terrain.
		local terrain = workspace.Terrain
		for x = -480, 480, 160 do
			for z = -300, 300, 200 do
				local at = center + Vector3.new(x, 0, z)
				terrain:FillBlock(
					CFrame.new(at + Vector3.new(0, 60, 0)),
					Vector3.new(160, 120, 200),
					Enum.Material.Air
				)
				terrain:FillBlock(
					CFrame.new(at + Vector3.new(0, -20, 0)),
					Vector3.new(160, 40, 200),
					Enum.Material.Water
				)
				terrain:FillBlock(
					CFrame.new(at + Vector3.new(0, -44, 0)),
					Vector3.new(160, 8, 200),
					Enum.Material.Sand
				)
			end
			task.wait()
		end
		if Zones.defs[options.zone].deep then
			terrain:FillBlock(CFrame.new(deep), Vector3.new(400, 400, 400), Enum.Material.Air)
		end
		require(Server.world.zones[options.zone]).build(folder, center, deep)
	elseif options.extra then
		require(Server.world.extras[options.extra]).build(folder)
	elseif options.run then
		local module = Instance.new("ModuleScript")
		module.Source = "return function(Shared, Server, Client, folder)\n" .. options.run .. "\nend"
		require(module)(Shared, Server, Client, folder)
	end
	if options.look then
		-- clock = hour of the day; the light in the game itself also changes with night and rain.
		game:GetService("Lighting").ClockTime = options.clock or (if options.look == "deep" then 0 else 15.5)
		local zoneId = options.zone or "SunnyShallows"
		local ambience = Shared.config:FindFirstChild("ambience")
		local module = ambience and ambience:FindFirstChild(zoneId)
		if module then
			require(Client.world.Look).apply(require(module)[options.look])
		end
	end
	local parts, lights = 0, 0
	for _, item in folder:GetDescendants() do
		parts += if item:IsA("BasePart") then 1 else 0
		lights += if item:IsA("Light") then 1 else 0
	end
	return `{name}: {parts} parts, {lights} lights`
end
