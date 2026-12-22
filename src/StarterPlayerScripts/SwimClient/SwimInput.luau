--!strict
-- Turns keyboard, gamepad and touch into one swim intent. Created once per session.
-- Steering is not read here: the stock controls (keys, gamepad, mobile thumbstick) already feed
-- Humanoid.MoveDirection, relative to camera yaw. This module adds rise, dive and dash.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local TouchControls = require(script.Parent.TouchControls)

export type SwimInput = {
	isActive: () -> boolean, -- false while a menu, text box or another window has focus
	getVertical: () -> number, -- -1 dive, +1 rise
	setDashHandler: (handler: (() -> boolean)?) -> (),
	setDashReady: (ready: boolean) -> (),
}

local SwimInput = {}

local function addAction(context: InputContext, name: string, keys: { Enum.KeyCode }): (InputAction, InputBinding)
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.Name = key.Name
		binding.KeyCode = key
		binding.Parent = action
	end
	local touch = Instance.new("InputBinding")
	touch.Name = "Touch"
	touch.Type = Enum.InputBindingType.Scriptable
	touch.Parent = action
	action.Parent = context
	return action, touch
end

function SwimInput.start(): SwimInput
	local context = Instance.new("InputContext")
	context.Name = "SwimContext"
	context.Priority = 2000
	context.Sink = true -- keeps Space away from the default jump
	local rise, riseTouch = addAction(context, "Rise", { Enum.KeyCode.Space, Enum.KeyCode.ButtonR2 })
	local dive, diveTouch =
		addAction(context, "Dive", { Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl, Enum.KeyCode.ButtonL2 })
	local dash, dashTouch =
		addAction(context, "Dash", { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonX })
	context.Parent = ReplicatedStorage

	local touchControls = TouchControls.start({ Rise = riseTouch, Dive = diveTouch, Dash = dashTouch })

	local windowFocused = true
	local function refresh()
		local allowed = windowFocused
			and not GuiService.MenuIsOpen
			and UserInputService:GetFocusedTextBox() == nil
		if not allowed then
			touchControls.releaseAll()
		end
		context.Enabled = allowed
	end

	UserInputService.WindowFocusReleased:Connect(function()
		windowFocused = false
		refresh()
	end)
	UserInputService.WindowFocused:Connect(function()
		windowFocused = true
		refresh()
	end)
	UserInputService.TextBoxFocused:Connect(refresh)
	UserInputService.TextBoxFocusReleased:Connect(function()
		task.defer(refresh)
	end)
	GuiService.MenuOpened:Connect(refresh)
	GuiService.MenuClosed:Connect(refresh)

	local dashHandler: (() -> boolean)? = nil
	dash.Pressed:Connect(function()
		if dashHandler then
			dashHandler()
		end
	end)

	return {
		isActive = function(): boolean
			return context.Enabled
		end,
		getVertical = function(): number
			if not context.Enabled then
				return 0
			end
			return (if rise:GetState() then 1 else 0) - (if dive:GetState() then 1 else 0)
		end,
		setDashHandler = function(handler: (() -> boolean)?)
			dashHandler = handler
		end,
		setDashReady = touchControls.setDashReady,
	}
end

return SwimInput
