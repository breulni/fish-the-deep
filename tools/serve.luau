-- Serves this folder to Studio: lune run tools/serve [port]. Studio pulls with tools/studio/sync.luau.
-- GET /files?only=ServerScriptService/Server/world returns every matching script as JSON; /sync returns the puller.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")

local port = tonumber(process.args[1]) or 35810
local MOUNTS = {
	{ "src/shared", "ReplicatedStorage/Shared" },
	{ "src/server", "ServerScriptService/Server" },
	{ "src/client", "StarterPlayer/StarterPlayerScripts/Client" },
	{ "tests", "ServerStorage/UnitTest" },
	{ "tools/studio/server", "ServerScriptService/StudioTest" },
	{ "tools/studio/client", "StarterPlayer/StarterPlayerScripts/StudioTest" },
}

local function collect(dir: string, target: string, only: string, out)
	if not fs.isDir(dir) then
		return
	end
	for _, entry in fs.readDir(dir) do
		local full = dir .. "/" .. entry
		if fs.isDir(full) then
			collect(full, target .. "/" .. entry, only, out)
		else
			local base = string.match(entry, "^(.-)%.luau$")
			if base then
				local class = "ModuleScript"
				if string.match(base, "%.server$") then
					class, base = "Script", string.gsub(base, "%.server$", "")
				elseif string.match(base, "%.client$") then
					class, base = "LocalScript", string.gsub(base, "%.client$", "")
				end
				local path = target .. "/" .. base
				if string.sub(path, 1, #only) == only then
					table.insert(out, { path = path, class = class, source = fs.readFile(full) })
				end
			end
		end
	end
end

net.serve(port, function(request)
	if request.path == "/sync" then
		return { status = 200, body = fs.readFile("tools/studio/sync.luau") }
	end
	if request.path == "/preview" then
		return { status = 200, body = fs.readFile("tools/studio/preview.luau") }
	end
	local out = {}
	for _, mount in MOUNTS do
		collect(mount[1], mount[2], request.query.only or "", out)
	end
	return {
		status = 200,
		body = serde.encode("json", out),
		headers = { ["content-type"] = "application/json" },
	}
end)
print("serving on http://localhost:" .. port)
