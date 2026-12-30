-- Serves this folder to Studio: lune run tools/serve [port]. Studio pulls with tools/studio/sync.luau.
-- GET /files?only=ServerScriptService/Server/world returns every matching script as JSON; /sync returns the puller.
-- POST /save?path=src/server/assets/X.rbxm with a base64 body writes a model that tools/studio/export.luau sends.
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

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function base64(data: string): string
	local out = {}
	for i = 1, #data, 3 do
		local a, b, c = string.byte(data, i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		for shift = 3, 0, -1 do
			local index = n // 64 ^ shift % 64 + 1
			local missing = (shift == 0 and not c) or (shift == 1 and not b)
			table.insert(out, if missing then "=" else string.sub(ALPHABET, index, index))
		end
	end
	return table.concat(out)
end

local VALUES = {}
for i = 1, 64 do
	VALUES[string.byte(ALPHABET, i)] = i - 1
end

local function unbase64(text: string): string
	local out = {}
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = VALUES[a] * 262144 + VALUES[b] * 4096 + (VALUES[c] or 0) * 64 + (VALUES[d] or 0)
		local bytes = string.char(n // 65536, n // 256 % 256, n % 256)
		table.insert(out, string.sub(bytes, 1, if VALUES[d] then 3 elseif VALUES[c] then 2 else 1))
	end
	return table.concat(out)
end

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
			local model = string.match(entry, "^(.-)%.rbxm$")
			local modelPath = if model then target .. "/" .. model else ""
			if model and string.sub(modelPath, 1, #only) == only then
				local data = base64(fs.readFile(full))
				table.insert(out, { path = modelPath, class = "Model", source = data })
			end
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
	if request.path == "/export" then
		return { status = 200, body = fs.readFile("tools/studio/export.luau") }
	end
	if request.path == "/save" then
		local path = request.query.path or ""
		-- only model files inside src, never a path that climbs out of the repo
		if not string.match(path, "^src/[%w_/]+%.rbxm$") then
			return { status = 400, body = "bad path" }
		end
		fs.writeFile(path, unbase64(request.body))
		return { status = 200, body = "saved " .. path }
	end
	-- the workshop of the boats and rods, see tools/studio/gear/save.luau
	local gear = string.match(request.path, "^/gear/(%w+)$")
	if gear and fs.isFile(`tools/studio/gear/{gear}.luau`) then
		return { status = 200, body = fs.readFile(`tools/studio/gear/{gear}.luau`) }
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
