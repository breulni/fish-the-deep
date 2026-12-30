-- Keyboard, mouse, gamepad and touch for fishing, through the Input Action System.
-- Cast: left mouse, F, gamepad X, or a button bound with bindCast. Hold while reeling: the same plus Space.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Fishing = require(script.Parent.Fishing)
local Store = require(script.Parent.Store)

local Controls = {}

local function context(name: string, priority: number, sink: boolean, parent: Instance): InputContext
	local instance = Instance.new("InputContext")
	instance.Name = name
	instance.Priority = priority
	instance.Sink = sink
	instance.Parent = parent
	return instance
end

local function action(name: string, keys: { Enum.KeyCode }, parent: Instance): InputAction
	local instance = Instance.new("InputAction")
	instance.Name = name
	instance.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = instance
	end
	instance.Parent = parent
	return instance
end

local function bindButton(to: InputAction, button: GuiButton)
	local binding = Instance.new("InputBinding")
	binding.UIButton = button
	binding.Parent = to
end

local castAction, clickAction, holdAction, castContext, reelContext

-- Mouse clicks on a button or an open panel are not meant for the water.
local function overInterface(): boolean
	local position = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	for _, object in Players.LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		if object.Active or object:IsA("GuiButton") then
			return true
		end
	end
	return false
end

-- Touch: the big round button on the right.
function Controls.bindCast(button: GuiButton)
	bindButton(castAction, button)
end

-- Touch: during a fight the whole screen is the button.
function Controls.bindHold(button: GuiButton)
	bindButton(holdAction, button)
end

function Controls.start()
	local folder = Instance.new("Folder")
	folder.Name = "Inputs"
	folder.Parent = ReplicatedStorage
	castContext = context("Fishing", 1500, false, folder)
	castAction = action("Cast", { Enum.KeyCode.F, Enum.KeyCode.ButtonX }, castContext)
	clickAction = action("Click", { Enum.KeyCode.MouseLeftButton }, castContext)
	reelContext = context("Reel", 2500, true, folder)
	reelContext.Enabled = false
	holdAction = action("Hold", {
		Enum.KeyCode.MouseLeftButton,
		Enum.KeyCode.Space,
		Enum.KeyCode.F,
		Enum.KeyCode.ButtonX,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonR2,
	}, reelContext)
	castAction.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() and not Store.get("screen") then
			Fishing.primary()
		end
	end)
	clickAction.Pressed:Connect(function()
		if
			UserInputService.PreferredInput == Enum.PreferredInput.Touch
			or Store.get("screen")
			or overInterface()
		then
			return
		end
		local target = Fishing.aimAt(UserInputService:GetMouseLocation())
		-- Only the button reels in early; a stray click on the water must not lose the cast.
		if target then
			Fishing.cast(target)
		end
	end)
	holdAction.StateChanged:Connect(function(pressed)
		Fishing.holding = pressed
	end)
	Store.observe("fishing", function(state)
		local reeling = state ~= nil and state.phase == "reel"
		reelContext.Enabled = reeling
		castContext.Enabled = not reeling
		if not reeling then
			Fishing.holding = false
		end
	end)
end

return Controls
