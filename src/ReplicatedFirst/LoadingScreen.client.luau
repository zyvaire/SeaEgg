--!strict
-- What a player sees until their own reef is really there. It follows what is happening (the attributes DataReady and
-- DataState from PlayerDataService, ScreenReady from Collection) and never waits for its own sake.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local SLOW_AFTER = 12 -- seconds before it says that it is still working
local SCREEN_WAIT = 15 -- the most it waits for the counters after the reef is ready
local TROUBLE = {
	Retrying = "The sea is a little rough. Trying again...",
	Locked = "Tidying up after your last visit...",
}
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local CREAM = Color3.fromRGB(255, 244, 222)
local TEAL = Color3.fromRGB(70, 224, 232)

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 1000
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local water = Instance.new("CanvasGroup")
water.Name = "Water"
water.Active = true -- touches and clicks stop here
water.BackgroundTransparency = 1
water.Size = UDim2.fromScale(1, 1)
water.Parent = gui
local sea = Instance.new("Frame") -- on its own, because a gradient on a CanvasGroup colours everything in it
sea.Name = "Sea"
sea.BackgroundColor3 = Color3.new(1, 1, 1)
sea.BorderSizePixel = 0
sea.Size = UDim2.fromScale(1, 1)
sea.Parent = water
local deep = Instance.new("UIGradient")
deep.Rotation = 90
deep.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 142, 178)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(20, 78, 124)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 24, 50)),
})
deep.Parent = sea

for i, ray in { { 0.18, 14 }, { 0.42, 5 }, { 0.72, -11 } } do -- light from the surface
	local beam = Instance.new("Frame")
	beam.Name = "Light" .. i
	beam.AnchorPoint = Vector2.new(0.5, 0.2)
	beam.Position = UDim2.fromScale(ray[1], 0)
	beam.Size = UDim2.fromScale(0.13, 1)
	beam.Rotation = ray[2]
	beam.BackgroundColor3 = Color3.fromRGB(190, 250, 255)
	beam.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new(0.86, 1)
	fade.Parent = beam
	beam.Parent = water
end

local bubbles: { { frame: Frame, x: number, y: number, speed: number, sway: number } } = {}
for i = 1, 14 do
	local size = 6 + (i * 7) % 17
	local frame = Instance.new("Frame")
	frame.Name = "Bubble"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = Color3.fromRGB(200, 250, 255)
	frame.BackgroundTransparency = 0.82
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.fromRGB(210, 252, 255)
	rim.Transparency = 0.45
	rim.Thickness = 1.5
	rim.Parent = frame
	local bubble = { frame = frame, x = (i * 0.381) % 1, y = (i * 0.617) % 1, speed = 0.05 + size * 0.004, sway = i }
	frame.Position = UDim2.fromScale(bubble.x, bubble.y)
	frame.Parent = water
	bubbles[i] = bubble
end

local function text(name: string, y: number, size: number, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.5, y)
	label.Size = UDim2.new(1, -32, 0, size + 8)
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextColor3 = colour
	label.TextSize = size
	label.Text = ""
	label.Parent = water
	return label
end
local title = text("Title", -46, 40, CREAM)
title.Text = "STEAL A SEA EGG"
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(10, 26, 50)
outline.Thickness = 3
outline.Parent = title
local message = text("Message", 12, 24, CREAM)
local detail = text("Detail", 78, 16, TEAL)

local track = Instance.new("Frame")
track.Name = "Track"
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.new(0.5, 0, 0.5, 46)
track.Size = UDim2.fromOffset(220, 8)
track.BackgroundColor3 = Color3.fromRGB(10, 26, 50)
track.BackgroundTransparency = 0.35
track.Parent = water
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(0.5, 0)
trackCorner.Parent = track
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0.06, 1)
fill.BackgroundColor3 = TEAL
fill.Parent = track
trackCorner:Clone().Parent = fill

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local began, readyAt = os.clock(), nil :: number?
local moving: RBXScriptConnection
local shown = 0.06
moving = RunService.RenderStepped:Connect(function(dt)
	local calm = GuiService.ReducedMotionEnabled
	local now = os.clock()
	for _, bubble in bubbles do
		if not calm then
			bubble.y = (bubble.y - bubble.speed * dt) % 1.1
			bubble.frame.Position = UDim2.new(bubble.x, math.sin(now * 0.9 + bubble.sway) * 10, bubble.y - 0.05, 0)
		end
	end

	local state = player:GetAttribute("DataState")
	local goal
	if player:GetAttribute("DataReady") then
		readyAt = readyAt or now
		message.Text, goal = "Gathering your creatures...", 0.85
	elseif state and game:IsLoaded() then
		message.Text, goal = "Restoring your sanctuary...", 0.6
	else
		message.Text, goal = "Diving into the ocean...", 0.3
	end
	detail.Text = if readyAt then "" elseif TROUBLE[state] then TROUBLE[state] elseif now - began > SLOW_AFTER then "Still on it. Your reef is safe." else ""
	local done = readyAt and (player:GetAttribute("ScreenReady") or now - readyAt > SCREEN_WAIT)
	if done then
		message.Text, goal = "Ready to swim!", 1
	end
	shown = if calm or done then goal else shown + (goal - shown) * (1 - math.exp(-4 * dt))
	fill.Size = UDim2.fromScale(shown, 1)
	if done then
		moving:Disconnect()
		player:SetAttribute("LoadingDone", true) -- on this client only
		water.Active = false
		local fade = TweenService:Create(water, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { GroupTransparency = 1 })
		fade.Completed:Once(function()
			gui:Destroy()
		end)
		fade:Play()
	end
end)
