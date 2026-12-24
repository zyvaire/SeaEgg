--!strict
-- The hold prompts (steal an egg, pick up a creature) in the game's own style, always in the same clear place: above the
-- hotbar, or on a phone by the right thumb. Roblox still decides when one shows and when it fires.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FilmSet = require(script.Parent:WaitForChild("FilmSet"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))
local UiKit = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("UiKit"))

local HEIGHT = 54
local PromptView = {}

local screen = UiKit.screen("Prompts", Enum.ScreenInsets.DeviceSafeInsets, 5)
local pill = Instance.new("TextButton")
pill.Name = "Prompt"
pill.Text = ""
pill.AutoButtonColor = false
pill.BackgroundColor3 = UiKit.Navy
pill.BackgroundTransparency = 0.1
pill.Visible = false
pill.Parent = screen
local edge = UiKit.round(pill, UDim.new(0.5, 0), UiKit.Teal, 3)
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.BackgroundTransparency = 0.45
fill.Visible = false
fill.Parent = pill
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0.5, 0)
fillCorner.Parent = fill
local badge = Instance.new("Frame")
badge.Name = "Key"
badge.Position = UDim2.fromOffset(7, 7)
badge.Size = UDim2.fromOffset(HEIGHT - 14, HEIGHT - 14)
badge.BackgroundColor3 = UiKit.Cream
badge.ZIndex = 2
badge.Parent = pill
UiKit.round(badge, UDim.new(0.5, 0), UiKit.Deep, 2)
local key = UiKit.text(badge, 24, UiKit.Navy)
key.Size = UDim2.fromScale(1, 1)
key.ZIndex = 3
local function line(name: string, y: number, size: number, colour: Color3): TextLabel
	local label = UiKit.text(pill, size, colour, 2)
	label.Name = name
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, size + 2)
	label.ZIndex = 3
	return label
end
local action, detail = line("Action", 7, 21, UiKit.Cream), line("Detail", 30, 15, UiKit.Teal)
UiKit.keepClear(pill)

local current: ProximityPrompt? = nil
local pressed: InputObject? = nil
local holdFrom: number? = nil

local function arrange()
	local prompt = current
	pill.Visible = prompt ~= nil
	if not prompt then
		return
	end
	local input = UserInputService.PreferredInput
	local touch = input == Enum.PreferredInput.Touch
	key.Text = if input == Enum.PreferredInput.Gamepad then prompt.GamepadKeyCode.Name:gsub("^Button", "") else prompt.KeyboardKeyCode.Name
	badge.Visible = not touch
	action.Text = prompt.ActionText:upper()
	local how = if prompt.HoldDuration > 0 then "Hold" elseif touch then "Tap" else "Press"
	detail.Text = if prompt.ObjectText ~= "" then `{how} · {prompt.ObjectText}` else how
	edge.Color = if prompt.Name == "PickUp" then UiKit.Teal else UiKit.Amber
	fill.BackgroundColor3 = edge.Color
	local left = if touch then 20 else HEIGHT + 4
	local wide = math.max(action.TextBounds.X, detail.TextBounds.X, 84) + left + 22
	for _, label in { action, detail } do
		label.Position = UDim2.fromOffset(left, label.Position.Y.Offset)
		label.Size = UDim2.new(1, -left - 22, 0, label.Size.Y.Offset)
	end
	pill.Size = UDim2.fromOffset(wide, HEIGHT)
	if touch then -- beside the swim buttons, above PLACE and TURN
		pill.AnchorPoint = Vector2.new(1, 1)
		pill.Position = UDim2.new(1, -98, 1, -204)
	else
		pill.AnchorPoint = Vector2.new(0.5, 1)
		pill.Position = UDim2.new(0.5, 0, 1, -130)
	end
end

local function release()
	pressed = nil
	if current then
		current:InputHoldEnd()
	end
end

function PromptView.update()
	local prompt, from = current, holdFrom
	fill.Visible = prompt ~= nil and from ~= nil
	pill.Visible = prompt ~= nil and not FilmSet.filming() and not Hotbar.isBagOpen() -- not over what is hatching, nor over the bag
	if prompt and from then
		local done = math.clamp((os.clock() - from) / math.max(0.05, prompt.HoldDuration), 0, 1)
		fill.Size = UDim2.new(done, HEIGHT * (1 - done), 1, 0)
	end
end

function PromptView.start()
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			current, holdFrom = prompt, nil
			arrange()
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if prompt == current then
			current, holdFrom, pressed = nil, nil, nil
			arrange()
		end
	end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, who)
		if prompt == current and who == Players.LocalPlayer then
			holdFrom = os.clock()
		end
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		if prompt == current then
			holdFrom = nil
		end
	end)
	pill.InputBegan:Connect(function(input)
		local press = input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
		if press and input.UserInputState == Enum.UserInputState.Begin and current and not pressed then
			pressed = input
			current:InputHoldBegin()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == pressed then
			release()
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)
	for _, label in { action, detail } do
		label:GetPropertyChangedSignal("TextBounds"):Connect(arrange)
	end
end

return PromptView
