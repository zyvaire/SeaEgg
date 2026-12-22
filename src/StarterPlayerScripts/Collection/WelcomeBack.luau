--!strict
-- The card that says what the creatures earned while the player was away. The Shells are already in the wallet when it
-- opens. COLLECT asks the server for nothing: it only lets the counter catch up and closes the card.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Format = require(shared:WaitForChild("CurrencyFormatter"))
local UiKit = require(shared:WaitForChild("UiKit"))
local CollectEffects = require(script.Parent.CollectEffects)
local ShellHud = require(script.Parent.ShellHud)
local ShellIcon = require(script.Parent.ShellIcon)

export type Welcome = { balance: number, amount: number, away: number, share: number, limit: number? }

local WIDTH, HEIGHT = 380, 426
local GOLD = Color3.fromRGB(255, 214, 92)
local WHITE = Color3.new(1, 1, 1)

type Card = {
	screen: ScreenGui, holder: Frame, scale: UIScale, icon: Frame, amount: TextLabel, button: TextButton,
	bubbles: { { frame: Frame, x: number, y: number, speed: number } },
	welcome: Welcome, held: number, opened: number, closing: boolean, fit: number, connections: { RBXScriptConnection },
}

local WelcomeBack = {}
local card: Card? = nil
local waiting: { welcome: Welcome, held: number }? = nil

local function duration(seconds: number): string
	local minutes = math.floor(seconds / 60)
	local hours, days = math.floor(minutes / 60), math.floor(minutes / 1440)
	return if days > 0
		then string.format("%dd %02dh", days, hours % 24)
		elseif hours > 0 then string.format("%dh %02dm", hours, minutes % 60)
		else `{minutes}m`
end

local function frame(parent: Instance, name: string, position: UDim2, size: UDim2, colour: Color3, transparency: number): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position = position
	new.Size = size
	new.BackgroundColor3 = colour
	new.BackgroundTransparency = transparency
	new.BorderSizePixel = 0
	new.Parent = parent
	return new
end

local function round(parent: Instance, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

local function write(parent: Instance, name: string, text: string, y: number, size: number, colour: Color3): TextLabel
	local label = UiKit.text(parent, size, colour, 2)
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0, y)
	label.Size = UDim2.new(1, -40, 0, size + 6)
	label.Text = text
	label.ZIndex = 3
	return label
end

local function collect()
	local now = card
	if not now or now.closing then
		return
	end
	now.closing = true
	local at = now.icon.AbsolutePosition + now.icon.AbsoluteSize / 2 + GuiService:GetGuiInset()
	now.icon.Visible = false
	CollectEffects.pour(now.held, at)
	if GuiService.SelectedObject == now.button then
		GuiService.SelectedObject = nil
	end
	for _, connection in now.connections do
		connection:Disconnect()
	end
	local ending = TweenService:Create(
		now.scale,
		if GuiService.ReducedMotionEnabled then TweenInfo.new(0) else TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
		{ Scale = 0.01 }
	)
	ending.Completed:Once(function()
		now.screen:Destroy()
		card = nil
	end)
	ending:Play()
end

local function open(welcome: Welcome, held: number)
	local calm = GuiService.ReducedMotionEnabled
	local screen = UiKit.screen("WelcomeBack", Enum.ScreenInsets.None, 6) -- under the flying Shells
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local holder = frame(screen, "Card", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(WIDTH, HEIGHT), WHITE, 1)
	holder.Active = true
	local shadow = frame(holder, "Shadow", UDim2.new(0.5, 0, 0.5, 6), UDim2.new(1, 6, 1, 6), UiKit.Deep, 0.6)
	round(shadow, UDim.new(0, 32))

	-- Glass, with light falling through it. A CanvasGroup keeps the light and bubbles inside the round corners.
	local glass = Instance.new("CanvasGroup")
	glass.Name = "Glass"
	glass.Size = UDim2.fromScale(1, 1)
	glass.BackgroundTransparency = 1
	glass.GroupTransparency = 0.07
	glass.ZIndex = 2
	glass.Parent = holder
	round(glass, UDim.new(0, 28))
	local depth = Instance.new("UIGradient")
	depth.Color = ColorSequence.new(Color3.fromRGB(34, 84, 130), UiKit.Deep)
	depth.Rotation = 90
	depth.Parent = frame(glass, "Water", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), WHITE, 0)
	for i, ray in { { 0.24, 16, 0.16 }, { 0.5, 3, 0.22 }, { 0.8, -14, 0.14 } } do
		local beam = frame(glass, "Light" .. i, UDim2.fromScale(ray[1], 0.3), UDim2.fromScale(ray[3], 0.95), Color3.fromRGB(180, 248, 255), 0)
		beam.Rotation = ray[2]
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new(0.84, 1)
		fade.Parent = beam
	end
	local bubbles = {}
	for i = 1, 9 do
		local size = 5 + (i * 5) % 11
		local x, y = (i * 0.381) % 1, (i * 0.27) % 1
		local bubble = frame(glass, "Bubble", UDim2.fromScale(x, y), UDim2.fromOffset(size, size), Color3.fromRGB(200, 250, 255), 0.8)
		UiKit.round(bubble, UDim.new(0.5, 0), Color3.fromRGB(210, 252, 255), 1).Transparency = 0.5
		bubbles[i] = { frame = bubble, x = x, y = y, speed = 0.04 + size * 0.005 }
	end

	local face = frame(holder, "Face", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), WHITE, 1)
	face.ZIndex = 3
	UiKit.round(face, UDim.new(0, 28), UiKit.Teal, 3)
	write(face, "Title", "WELCOME BACK!", 42, 36, UiKit.Cream)
	local line = write(face, "Line", "Your creatures earned Shells\nwhile you were away!", 88, 17, UiKit.Cream)
	line.Size = UDim2.new(1, -40, 0, 42)
	for i, glow in { { 150, 0.9 }, { 116, 0.86 } } do
		round(frame(face, "Glow" .. i, UDim2.new(0.5, 0, 0, 176), UDim2.fromOffset(glow[1], glow[1]), GOLD, glow[2]), UDim.new(0.5, 0))
	end
	local icon = ShellIcon.new(face, 112)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0.5, 0, 0, 176)
	icon.ZIndex = 3
	local amount = write(face, "Amount", "", 262, 44, GOLD)
	local limit = if welcome.limit then ` (first {math.floor(welcome.limit / 3600 + 0.5)} hours)` else ""
	write(face, "Away", `Time away: {duration(welcome.away)}`, 300, 17, UiKit.Teal)
	write(face, "Share", `Offline income: {math.floor(welcome.share * 100 + 0.5)}%{limit}`, 323, 17, UiKit.Teal)

	local button = UiKit.button(face, "Collect", "COLLECT", UDim2.fromOffset(230, 56))
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.new(0.5, 0, 0, 377)
	button.BackgroundColor3 = WHITE
	button.BackgroundTransparency = 0
	button.TextSize = 26
	button.TextColor3 = Color3.fromRGB(74, 36, 10)
	button.ZIndex = 4
	UiKit.round(button, UDim.new(0, 20), Color3.fromRGB(255, 240, 184), 2)
	local shine = Instance.new("UIGradient")
	shine.Color = ColorSequence.new(Color3.fromRGB(255, 226, 120), Color3.fromRGB(246, 164, 54))
	shine.Rotation = 90
	shine.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local new: Card = {
		screen = screen, holder = holder, scale = scale, icon = icon, amount = amount, button = button, bubbles = bubbles,
		welcome = welcome, held = held, opened = os.clock(), closing = false, fit = 1, connections = {},
	}
	local function fit()
		local view = screen.AbsoluteSize
		new.fit = math.clamp(math.min((view.Y - 28) / HEIGHT, (view.X - 32) / WIDTH), 0.4, 1.1)
		if os.clock() - new.opened > 0.6 or calm then
			scale.Scale = new.fit
		end
	end
	fit()
	table.insert(new.connections, screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	table.insert(new.connections, button.Activated:Connect(collect))
	card = new
	if not calm then
		scale.Scale = new.fit * 0.6
		TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = new.fit }):Play()
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = button
	end
end

-- Keeps the counter back by what the card is about to hand over, and opens once the loading screen is gone.
function WelcomeBack.show(welcome: Welcome)
	local held = math.min(welcome.amount, welcome.balance)
	ShellHud.hold(held)
	waiting = { welcome = welcome, held = held }
end

function WelcomeBack.update(dt: number)
	if waiting and Players.LocalPlayer:GetAttribute("LoadingDone") then
		local ready = waiting
		waiting = nil
		open(ready.welcome, ready.held)
	end
	local now = card
	if not now or now.closing then
		return
	end
	local calm = GuiService.ReducedMotionEnabled
	local age = os.clock() - now.opened
	local counted = if calm then 1 else 1 - (1 - math.clamp((age - 0.25) / 0.8, 0, 1)) ^ 3
	now.amount.Text = `+{Format.full(math.floor(now.welcome.amount * counted))}`
	if calm then
		return
	end
	now.icon.Position = UDim2.new(0.5, 0, 0, 176 + math.sin(age * 1.8) * 4)
	now.icon.Rotation = math.sin(age * 1.3) * 4
	for i, bubble in now.bubbles do
		bubble.y = (bubble.y - bubble.speed * dt) % 1.1
		bubble.frame.Position = UDim2.new(bubble.x, math.sin(age + i) * 5, bubble.y - 0.05, 0)
	end
end

return WelcomeBack
