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
		row.rank.Text = if entry then "#" .. entry.rank else ""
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
		CanvasSize = Vector2.new(600, 400),
		LightInfluence = 0,
		MaxDistance = 300,
		ResetOnSpawn = false,
		Parent = part,
	})
	local back = Kit.make("Frame", {
		BackgroundColor3 = Kit.colors.paper,
		Size = UDim2.fromScale(1, 1),
		Parent = gui,
	}, { Kit.stroke(Kit.colors.glow, 8) })
	Kit.title({
		Text = "Heaviest Fish This Week",
		TextSize = 38,
		TextColor3 = Kit.colors.gold,
		Size = UDim2.new(1, 0, 0, 64),
		Parent = back,
	})
	local rows = {}
	for index = 1, ROWS do
		local y = 66 + (index - 1) * 41
		local function column(x: number, width: number, align: Enum.TextXAlignment): TextLabel
			return Kit.label({
				Text = "",
				TextSize = 30,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = align,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(width, 40),
				Parent = back,
			})
		end
		rows[index] = {
			rank = column(24, 60, Enum.TextXAlignment.Left),
			name = column(92, 310, Enum.TextXAlignment.Left),
			weight = column(410, 166, Enum.TextXAlignment.Right),
		}
	end
	local status = Kit.label({
		TextSize = 34,
		TextColor3 = Kit.colors.soft,
		Position = UDim2.fromOffset(0, 180),
		Size = UDim2.new(1, 0, 0, 50),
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
