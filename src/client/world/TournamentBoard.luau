-- The top 8 of the week on the board in Sunny Shallows. Only asks the server while the player stands near.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Parent.Api)
local Format = require(Shared.Format)
local Kit = require(script.Parent.Parent.ui.Kit)

local TournamentBoard = {}

local TAG = "TournamentBoard"
local RANGE = 120
local REFRESH = 60
local ROWS = 8

local boards = {} -- [part] = { gui, rows, status }
local latest = nil

local function fill(board)
	local entries = latest and latest.entries or {}
	board.status.Visible = #entries == 0
	board.status.Text = if latest then "No fish yet. Be the first!" else "Catch a big fish!"
	for index, row in board.rows do
		local entry = entries[index]
		row.rank.Text = if entry then tostring(entry.rank) else ""
		row.name.Text = if entry then entry.name else ""
		row.weight.Text = if entry then Format.weight(entry.weight) else ""
	end
end

local function add(part: Instance)
	if not part:IsA("BasePart") or boards[part] then
		return
	end
	local gui = Kit.make("SurfaceGui", {
		Name = "TournamentBoardGui",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(900, 600),
		LightInfluence = 0.35,
		MaxDistance = 300,
		ResetOnSpawn = false,
		Parent = part,
	})
	-- A slate the harbour master writes on: dark stone, chalk letters, a thin brass line.
	local back = Kit.make("Frame", {
		BackgroundColor3 = Color3.fromRGB(26, 32, 36),
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	})
	Kit.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.new(1, -32, 1, -32),
		Parent = back,
	}, { Kit.stroke(Kit.accents.brass, 0.35, 2) })
	Kit.title({
		Text = "HEAVIEST FISH THIS WEEK",
		TextSize = 54,
		TextColor3 = Kit.accents.brass,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 76),
		Parent = back,
	})
	local rows = {}
	for index = 1, ROWS do
		local y = 108 + (index - 1) * 57
		Kit.make("Frame", {
			BackgroundColor3 = Kit.colors.white,
			BackgroundTransparency = 0.88,
			Position = UDim2.fromOffset(44, y),
			Size = UDim2.new(1, -88, 0, 2),
			Parent = back,
		})
		local function column(x: number, width: number, align: Enum.TextXAlignment): TextLabel
			return Kit.label({
				Text = "",
				TextSize = 38,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = align,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(width, 56),
				Parent = back,
			})
		end
		rows[index] = {
			rank = column(50, 70, Enum.TextXAlignment.Left),
			name = column(130, 480, Enum.TextXAlignment.Left),
			weight = column(620, 230, Enum.TextXAlignment.Right),
		}
		rows[index].rank.TextColor3 = Kit.accents.brass
		rows[index].weight.FontFace = Kit.fontStrong
	end
	local status = Kit.label({
		TextSize = 44,
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(0, 280),
		Size = UDim2.new(1, 0, 0, 60),
		Parent = back,
	})
	local board = { gui = gui, rows = rows, status = status }
	boards[part] = board
	fill(board)
end

local function remove(part: Instance)
	local board = boards[part]
	if board then
		boards[part] = nil
		board.gui:Destroy()
	end
end

local function near(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	for part in boards do
		if (part.Position - root.Position).Magnitude <= RANGE then
			return true
		end
	end
	return false
end

function TournamentBoard.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, part in CollectionService:GetTagged(TAG) do
		add(part)
	end
	task.spawn(function()
		local nextFetch = 0
		while true do
			if os.clock() >= nextFetch and near() then
				local ok, result = Api.request("getTournament")
				-- A refusal (profile still loading) is worth a quicker second try.
				nextFetch = os.clock() + (if ok then REFRESH else 10)
				if ok then
					latest = result
					for _, board in boards do
						fill(board)
					end
				end
			end
			task.wait(2)
		end
	end)
end

return TournamentBoard
