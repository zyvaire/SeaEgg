--!strict
-- Client only. The shared look of the collection screens: colours, rounded navy panels and outlined lettering.
local Players = game:GetService("Players")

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
