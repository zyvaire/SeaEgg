--!strict
-- Dash, rise and dive buttons for touch players. Each button owns the finger that pressed it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("UiKit"))

export type TouchControls = {
	releaseAll: () -> (),
	setDashReady: (ready: boolean) -> (),
}

local BUTTON_SIZE = 64
local GAP = 12
local NARROW = 540 -- on a screen this narrow, held upright, the hotbar reaches the right edge
local ABOVE_BAR = 104 -- so the buttons start above it and the line of text over it
local NAVY = Color3.fromRGB(12, 34, 64)
local CYAN = Color3.fromRGB(72, 220, 240)

local TouchControls = {}

function TouchControls.start(bindings: { [string]: InputBinding }): TouchControls
	local gui = Instance.new("ScreenGui")
	gui.Name = "SwimTouchControls"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.DisplayOrder = 5

	local releases: { () -> () } = {}
	local places: { [TextButton]: number } = {}
	local function arrange()
		local first = if gui.AbsoluteSize.X < NARROW then ABOVE_BAR else 20
		for button, slot in places do
			button.Position = UDim2.new(1, -20, 1, -first - slot * (BUTTON_SIZE + GAP))
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)

	local function addButton(name: string, label: string, slotFromBottom: number): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(1, 1)
		places[button] = slotFromBottom
		button.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
		button.BackgroundColor3 = NAVY
		button.BackgroundTransparency = 0.2
		button.AutoButtonColor = false
		button.Active = true -- the press never reaches the camera
		button.FontFace = UiKit.Font
		button.Text = label
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 18
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = CYAN
		stroke.Thickness = 3
		stroke.Parent = button
		button.Parent = gui
		UiKit.keepClear(button)

		local held: InputObject? = nil
		local function release()
			if held then
				held = nil
				button.BackgroundColor3 = NAVY
				bindings[name]:Fire(false)
			end
		end
		table.insert(releases, release)

		button.InputBegan:Connect(function(input)
			local isPress = input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			if not isPress or held or input.UserInputState ~= Enum.UserInputState.Begin then
				return
			end
			held = input
			button.BackgroundColor3 = Color3.fromRGB(30, 110, 150)
			bindings[name]:Fire(true)
		end)
		-- Covers lifting anywhere on screen and the system cancelling the touch.
		UserInputService.InputEnded:Connect(function(input)
			if input == held then
				release()
			end
		end)
		return button
	end

	addButton("Dive", "DIVE", 0)
	addButton("Rise", "RISE", 1)
	local dashButton = addButton("Dash", "DASH", 2)

	local function releaseAll()
		for _, release in releases do
			release()
		end
	end

	local function updateVisibility()
		gui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if not gui.Enabled then
			releaseAll()
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateVisibility)
	updateVisibility()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	arrange()

	return {
		releaseAll = releaseAll,
		setDashReady = function(ready: boolean)
			dashButton.TextTransparency = if ready then 0 else 0.6
			dashButton.BackgroundTransparency = if ready then 0.2 else 0.6
		end,
	}
end

return TouchControls
