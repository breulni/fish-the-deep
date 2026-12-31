-- The big picture of one skin: a model that turns slowly, with its moving colours.
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Finish = require(Shared.models.Finish)
local Kit = require(script.Parent.Parent.Kit)
local GearIcon = require(script.Parent.Parent.GearIcon)
local WakeArt = require(script.Parent.WakeArt)

local Stage = {}

-- Returns a function show(kind, gearId, skin?) that fills the frame; show(nil) empties it and stops all work.
function Stage.new(frame: Frame): (string?, string?, any) -> ()
	local holder =
		Kit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = frame })
	local connection: RBXScriptConnection?
	return function(kind, gearId, skin)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		Kit.clear(holder)
		if not kind then
			return
		elseif kind == "wake" then
			WakeArt.new(holder, skin)
			return
		end
		local view = GearIcon.new(
			{ Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = holder },
			kind,
			gearId :: string,
			if skin then skin.id else nil,
			if kind == "boat" then 0.62 else 0.8
		)
		local model = view:FindFirstChildOfClass("Model") :: Model
		local camera = view.CurrentCamera :: Camera
		local moving = Finish.moving(model, skin)
		local home = camera.CFrame
		-- A rod turns around itself, everything else around the upright axis.
		local center = if kind == "rod" then CFrame.identity else CFrame.new(model:GetBoundingBox().Position)
		local from, started = center:ToObjectSpace(home), os.clock()
		connection = RunService.PreRender:Connect(function()
			local time = os.clock() - started
			if not GuiService.ReducedMotionEnabled then
				local angle = if kind == "rod" then math.sin(time * 0.7) * 0.5 else time * 0.45
				local turn = if kind == "rod" then CFrame.Angles(0, 0, angle) else CFrame.Angles(0, angle, 0)
				camera.CFrame = center * turn * from
			end
			Finish.paint(moving, skin, workspace:GetServerTimeNow())
		end)
	end
end

return Stage
