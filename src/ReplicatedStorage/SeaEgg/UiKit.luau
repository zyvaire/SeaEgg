--!strict
-- Client only. The shared look of the collection screens: colours, rounded navy panels and outlined lettering.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local UiKit = {
	Navy = Color3.fromRGB(18, 44, 78),
	Deep = Color3.fromRGB(10, 26, 50),
	Cream = Color3.fromRGB(255, 244, 222),
	Teal = Color3.fromRGB(70, 224, 232),
	Amber = Color3.fromRGB(255, 190, 84),
	Coral = Color3.fromRGB(255, 92, 92),
	Green = Color3.fromRGB(96, 232, 130),
	Font = Font.fromEnum(Enum.Font.FredokaOne),
}

function UiKit.screen(name: string, insets: Enum.ScreenInsets, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ScreenInsets = insets
	gui.DisplayOrder = order
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

function UiKit.round(parent: GuiObject, radius: UDim, colour: Color3, thickness: number): UIStroke
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = colour
	edge.Thickness = thickness
	edge.Parent = parent
	return edge
end

-- Lettering with a dark outline, readable over any water.
function UiKit.text(parent: Instance, size: number, colour: Color3, outline: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = UiKit.Font
	label.TextSize = size
	label.TextColor3 = colour
	label.Parent = parent
	if outline then
		local edge = Instance.new("UIStroke")
		edge.Color = UiKit.Deep
		edge.Thickness = outline
		edge.Parent = label
	end
	return label
end

-- The upper right corner: the Shell counter with the egg countdown beside it. They live in Roblox's own top strip, right of
-- its buttons: the player list opens just below that strip, and on a phone the swim buttons reach up to it.
UiKit.Corner = { Width = 214, Height = 60, Gap = 10, Insets = Enum.ScreenInsets.TopbarSafeInsets }
function UiKit.compact(): boolean
	local view = workspace.CurrentCamera.ViewportSize
	return view.Y < 500 or view.X < 760
end
-- Fits `frame`, a corner's worth of space, to the height of the strip. `changed` hears how much room is left beside it.
function UiKit.fitCorner(screen: ScreenGui, frame: GuiObject, changed: ((room: number) -> ())?)
	local scale = Instance.new("UIScale")
	frame.AnchorPoint = Vector2.new(1, 0.5)
	frame.Position = UDim2.new(1, -12, 0.5, 0)
	frame.Size = UDim2.fromOffset(UiKit.Corner.Width, UiKit.Corner.Height)
	local function fit()
		local strip = screen.AbsoluteSize
		scale.Scale = math.clamp((strip.Y - 6) / UiKit.Corner.Height, 0.7, 1)
		if changed then
			changed((strip.X - 12) / scale.Scale - UiKit.Corner.Width)
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	scale.Parent = frame
end

-- Buttons and counters that nothing in the world may be written over. `controls` is where the visible ones are now, in the
-- same pixels as Camera:WorldToViewportPoint.
local kept: { GuiObject } = {}
local probe: ScreenGui? = nil
function UiKit.keepClear(object: GuiObject)
	table.insert(kept, object)
end
function UiKit.controls(): { Rect }
	local origin = probe or UiKit.screen("Probe", Enum.ScreenInsets.DeviceSafeInsets, -10)
	probe = origin
	local list = {}
	for _, object in kept do
		local above: Instance? = object
		while above and above:IsA("GuiObject") and above.Visible do
			above = above.Parent
		end
		if above and above:IsA("ScreenGui") and above.Enabled then
			local at = object.AbsolutePosition - origin.AbsolutePosition
			table.insert(list, Rect.new(at, at + object.AbsoluteSize))
		end
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then -- where the thumbstick appears
		local view = origin.AbsoluteSize
		table.insert(list, Rect.new(0, view.Y - 140, 150, view.Y))
	end
	return list
end

function UiKit.button(parent: Instance, name: string, text: string, size: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = size
	button.BackgroundColor3 = UiKit.Navy
	button.BackgroundTransparency = 0.2
	button.FontFace = UiKit.Font
	button.TextSize = 17
	button.TextColor3 = UiKit.Cream
	button.Text = text
	button.Parent = parent
	return button
end

return UiKit
