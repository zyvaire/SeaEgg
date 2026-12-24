--!strict
-- The first steps of a new player: one small line in the upper left, and a marker to where it can be done. Which step it is
-- comes from the server (Player attribute GuideStep). Nothing stops the diver from doing something else.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("GuideConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local EggHud = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggHud"))
local FilmSet = require(script.Parent:WaitForChild("FilmSet"))

local THERE = 34 -- studs at which a marker has done its work
local player = Players.LocalPlayer
local GuideView = {}

local screen = UiKit.screen("Guide", Enum.ScreenInsets.CoreUISafeInsets, 3)
screen.Enabled = false
local pill = Instance.new("Frame")
pill.Name = "Step"
pill.Position = UDim2.fromOffset(12, 10)
pill.BackgroundColor3 = UiKit.Navy
pill.BackgroundTransparency = 0.18
pill.Parent = screen
local edge = UiKit.round(pill, UDim.new(0, 18), UiKit.Teal, 1.5)
UiKit.keepClear(pill)
local scale = Instance.new("UIScale")
scale.Parent = pill
local count = UiKit.text(pill, 17, UiKit.Deep)
count.Name = "Count"
count.Position = UDim2.fromOffset(9, 10)
count.Size = UDim2.fromOffset(38, 38)
count.BackgroundTransparency = 0
count.BackgroundColor3 = UiKit.Teal
local countCorner = Instance.new("UICorner")
countCorner.CornerRadius = UDim.new(0.5, 0)
countCorner.Parent = count
local title = UiKit.text(pill, 18, UiKit.Cream)
title.Name = "Title"
title.Position = UDim2.fromOffset(56, 9)
title.Size = UDim2.new(1, -66, 0, 20)
title.TextXAlignment = Enum.TextXAlignment.Left
local hint = UiKit.text(pill, 13, UiKit.Teal)
hint.Name = "Hint"
hint.Position = UDim2.fromOffset(56, 31)
hint.Size = UDim2.new(1, -66, 0, 16)
hint.TextXAlignment = Enum.TextXAlignment.Left
local skip = UiKit.button(pill, "Skip", "Skip", UDim2.fromOffset(56, 28))
skip.Position = UDim2.new(0, 10, 1, 6)
skip.TextSize = 13
UiKit.round(skip, UDim.new(0.5, 0), UiKit.Teal, 1)

local shown = 0
local function arrange()
	local step = Config.Steps[shown]
	if step then
		count.Text = `{shown}/{#Config.Steps}`
		title.Text = step.title
		hint.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then step.touch or step.hint else step.hint
		local size = if UiKit.compact() then 0.8 else 1
		pill.Size = UDim2.fromOffset(math.ceil(math.max(title.TextBounds.X, hint.TextBounds.X) / size) + 74, 58) -- TextBounds are scaled
		scale.Scale = size
	end
end

local function change()
	local step = player:GetAttribute("GuideStep") :: number? or 0
	local before = shown
	shown = step
	arrange()
	if step > before and before > 0 and not GuiService.ReducedMotionEnabled then
		EggEffects.play("Safe")
		edge.Color = UiKit.Green
		TweenService:Create(edge, TweenInfo.new(1.2), { Color = UiKit.Teal }):Play()
		scale.Scale *= 1.08
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if UiKit.compact() then 0.8 else 1 }):Play()
	end
end

-- Where the step can be done, and what is written on the marker.
local function goal(): (string?, Vector3?)
	if shown == 1 or shown == 2 then
		return "GUARDIAN", shared:GetAttribute("FirstNest") :: Vector3?
	elseif shown == #Config.Steps then
		local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
		local plots = sanctuary and sanctuary:FindFirstChild("Plots")
		for _, plot in if plots then plots:GetChildren() else {} do
			local origin = plot:FindFirstChild("Origin")
			local anchor = origin and origin:FindFirstChild("TrainerAnchor") -- the first thing anybody can afford is there
			if anchor and plot:GetAttribute("OwnerUserId") == player.UserId then
				return "TRAINER", (anchor :: Attachment).WorldPosition + Vector3.yAxis * 8
			end
		end
	end
	return nil, nil
end

-- After EggClient, which clears the marker while nothing is carried.
function GuideView.update(busy: boolean)
	local on = shown > 0 and shown <= #Config.Steps and player:GetAttribute("LoadingDone") == true and not FilmSet.filming()
	screen.Enabled = on
	if not on or busy or player:GetAttribute("CarriedEgg") then
		return
	end
	local name, at = goal()
	local character = player.Character
	if name and at and character and (character:GetPivot().Position - at).Magnitude > THERE then
		EggHud.point(name, at)
	end
end

function GuideView.start()
	player:GetAttributeChangedSignal("GuideStep"):Connect(change)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	for _, label in { title, hint } do
		label:GetPropertyChangedSignal("TextBounds"):Connect(arrange)
	end
	skip.Activated:Connect(function()
		(shared:WaitForChild("Remotes"):WaitForChild("SkipGuide") :: RemoteEvent):FireServer()
	end)
	change()
end

return GuideView
