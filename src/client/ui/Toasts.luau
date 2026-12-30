-- Short messages under the top of the screen, and the server's announcements in the chat.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Client = script.Parent.Parent
local Kit = require(script.Parent.Kit)
local Store = require(Client.Store)

local Toasts = {}

local MAX = 3
local SECONDS = 3
local BANNER_SECONDS = 4.5
local COLORS = { good = Kit.colors.good, bad = Kit.colors.red, info = Kit.accents.sea }
local ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }

local holder: Frame
local shown = {} -- oldest first: { gui, text, expires }
local order = 0

local function remove(entry)
	local index = table.find(shown, entry)
	if index then
		table.remove(shown, index)
		entry.gui:Destroy()
	end
end

local function expire(entry)
	local left = entry.expires - os.clock()
	if left > 0 then
		task.delay(left, expire, entry)
	else
		remove(entry)
	end
end

function Toasts.show(text: string, color: Color3, seconds: number)
	for _, entry in shown do
		if entry.text == text then
			entry.expires = os.clock() + seconds
			Kit.bump(entry.gui, 1.04)
			return
		end
	end
	if #shown >= MAX then
		remove(shown[1])
	end
	order += 1
	local toast = Kit.glass({
		Name = "Toast",
		Active = false,
		BackgroundTransparency = 0.12,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromOffset(520, 48),
		LayoutOrder = order,
		Parent = holder,
	})
	-- The colour of the news is a thin bar at the left; the words stay easy to read.
	Kit.make("Frame", {
		BackgroundColor3 = color,
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(0, 3, 1, -24),
		Parent = toast,
	}, { Kit.corner(2) })
	Kit.label({
		Text = text,
		FontFace = Kit.fontStrong,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, -44, 0, 48),
		Parent = toast,
	}).LineHeight =
		1.1
	Kit.make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4), Parent = toast })
	Kit.popIn(toast)
	local entry = { gui = toast, text = text, expires = os.clock() + seconds }
	table.insert(shown, entry)
	task.delay(seconds, expire, entry)
end

local function chat(text: string, color: Color3)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		-- The text holds a player's display name, which may contain rich text characters.
		local safe = string.gsub(text, "[&<>\"']", ESCAPES)
		general:DisplaySystemMessage(`<font color="#{color:ToHex()}">{safe}</font>`)
	end
end

function Toasts.start()
	local root = Kit.screen("Toasts", 40)
	holder = Kit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 128),
		Size = UDim2.fromOffset(520, 240),
		Parent = root,
	}, {
		Kit.make("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	Store.on("toast", function(toast)
		if toast then
			Toasts.show(toast.text, COLORS[toast.kind] or COLORS.info, SECONDS)
		end
	end)
	Store.on("announce", function(news)
		if news then
			-- The angler already looks at the big catch card.
			if news.userId ~= Players.LocalPlayer.UserId then
				Toasts.show(news.text, news.color, BANNER_SECONDS)
			end
			chat(news.text, news.color)
		end
	end)
end

return Toasts
