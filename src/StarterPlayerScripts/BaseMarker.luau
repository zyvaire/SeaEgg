--!strict
-- Cosmetic only: the "YOUR REEF" marker above this player's base, and a short note about it.
-- The server decides the base and sends it as attributes on the Player.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiKit = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local NAVY = Color3.fromRGB(18, 44, 78)
local CREAM = Color3.fromRGB(255, 244, 222)
local TEAL = Color3.fromRGB(70, 224, 232)
local THERE = 80 -- studs; nobody needs to be shown the reef they are in

local function pill(parent: Instance, size: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.BackgroundColor3 = NAVY
	label.BackgroundTransparency = 0.2
	label.TextColor3 = CREAM
	label.TextSize = textSize
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	label.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = label
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = TEAL
	edge.Thickness = 2
	edge.Parent = label
	return label
end

------------------------------------------------------------------ marker
-- Screen UI that follows the base's position. It keeps one size at any distance, shows through
-- rocks, and works when the base itself is not streamed in.
local layer = Instance.new("ScreenGui")
layer.Name = "BaseMarker"
layer.ResetOnSpawn = false
layer.ScreenInsets = Enum.ScreenInsets.None
layer.DisplayOrder = -1 -- under every other screen
layer.Enabled = false
layer.Parent = playerGui

local marker = Instance.new("Frame")
marker.Name = "Marker"
marker.AnchorPoint = Vector2.new(0.5, 1)
marker.Size = UDim2.fromOffset(126, 46)
marker.BackgroundTransparency = 1
marker.Parent = layer
UiKit.keepClear(marker)

local title = pill(marker, UDim2.new(1, 0, 0, 32), 20)
title.Text = "YOUR REEF"
local pointer = Instance.new("TextLabel")
pointer.Size = UDim2.new(1, 0, 0, 14)
pointer.Position = UDim2.fromOffset(0, 33)
pointer.BackgroundTransparency = 1
pointer.TextColor3 = TEAL
pointer.TextSize = 14
pointer.Text = "▼"
pointer.Parent = marker

local home: Vector3? = nil
-- After the camera has moved, so the marker never trails behind the view.
RunService:BindToRenderStep("SeaEggBaseMarker", Enum.RenderPriority.Camera.Value + 1, function()
	if not home then
		return
	end
	local drift = if GuiService.ReducedMotionEnabled then 0 else math.sin(os.clock() * 1.7) * 0.6
	local at = workspace.CurrentCamera:WorldToViewportPoint(home + Vector3.new(0, drift, 0))
	local gap = (home - workspace.CurrentCamera.CFrame.Position) * Vector3.new(1, 0, 1)
	-- EggClient guides a carrier.
	marker.Visible = at.Z > 0 and gap.Magnitude > THERE and player:GetAttribute("CarriedEgg") == nil
	marker.Position = UDim2.fromOffset(at.X, at.Y)
end)

------------------------------------------------------------------ note
local screen = Instance.new("ScreenGui")
screen.Name = "BaseNote"
screen.ResetOnSpawn = false
screen.Enabled = false
screen.Parent = playerGui
local note = pill(screen, UDim2.fromOffset(0, 34), 17)
note.AnchorPoint = Vector2.new(0.5, 0)
note.Position = UDim2.new(0.5, 0, 0, 10)
note.AutomaticSize = Enum.AutomaticSize.X
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 18)
padding.PaddingRight = UDim.new(0, 18)
padding.Parent = note

local waited = false
local function update()
	local index = player:GetAttribute("BaseIndex")
	local at = player:GetAttribute("BaseMarkerAt")
	local owned = type(index) == "number" and index > 0 and typeof(at) == "Vector3"
	layer.Enabled = owned
	home = if owned then at :: Vector3 else nil
	if owned then
		screen.Enabled = waited
		if waited then
			waited = false
			note.Text = "A reef opened up. It's yours!"
			task.delay(6, function()
				screen.Enabled = false
			end)
		end
	elseif index == 0 then
		waited = true
		note.Text = "Every reef is taken. Explore while you wait for one."
		screen.Enabled = true
	end
end
player:GetAttributeChangedSignal("BaseIndex"):Connect(update)
update()
