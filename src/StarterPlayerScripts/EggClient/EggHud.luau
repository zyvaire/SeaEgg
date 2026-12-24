--!strict
-- The escape display: egg name, distance, danger badge, drop button, home arrow, edge warning and short
-- messages. It sits along the top, away from the thumbstick and the swim buttons.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UiKit = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("UiKit"))

local NAVY = Color3.fromRGB(18, 44, 78)
local CREAM = Color3.fromRGB(255, 244, 222)
local TEAL = Color3.fromRGB(70, 224, 232)
local AMBER = Color3.fromRGB(255, 190, 84)
local CORAL = Color3.fromRGB(255, 92, 92)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local EggHud = {}

local function screen(name: string, insets: Enum.ScreenInsets, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ScreenInsets = insets
	gui.DisplayOrder = order
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function round(parent: GuiObject, colour: Color3, thickness: number): UIStroke
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = parent
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = colour
	edge.Thickness = thickness
	edge.Parent = parent
	return edge
end

local function text(parent: Instance, size: number, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextSize = size
	label.TextColor3 = colour
	label.Parent = parent
	return label
end

------------------------------------------------------------------ top bar
local top = screen("EggHud", Enum.ScreenInsets.CoreUISafeInsets, 4)
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 8)
bar.Size = UDim2.fromOffset(318, 48)
bar.BackgroundColor3 = NAVY
bar.BackgroundTransparency = 0.2
bar.Visible = false
bar.Parent = top
local barEdge = round(bar, TEAL, 2)

local badge = Instance.new("Frame")
badge.Name = "Danger"
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Position = UDim2.fromOffset(26, 24)
badge.Size = UDim2.fromOffset(32, 32)
badge.BackgroundColor3 = AMBER
badge.Parent = bar
round(badge, CREAM, 2)
local badgeScale = Instance.new("UIScale")
badgeScale.Parent = badge
local badgeText = text(badge, 22, NAVY)
badgeText.Size = UDim2.fromScale(1, 1)

local eggName = text(bar, 16, CREAM)
eggName.Name = "EggName"
eggName.Position = UDim2.fromOffset(52, 5)
eggName.Size = UDim2.fromOffset(160, 18)
eggName.TextXAlignment = Enum.TextXAlignment.Left
local guide = text(bar, 15, TEAL)
guide.Name = "Guide"
guide.Position = UDim2.fromOffset(52, 24)
guide.Size = UDim2.fromOffset(160, 18)
guide.TextXAlignment = Enum.TextXAlignment.Left

local drop = Instance.new("TextButton")
drop.Name = "Drop"
drop.AnchorPoint = Vector2.new(1, 0.5)
drop.Position = UDim2.new(1, -3, 0.5, 0)
drop.Size = UDim2.fromOffset(100, 42)
drop.BackgroundColor3 = Color3.fromRGB(36, 84, 124)
drop.FontFace = FONT
drop.TextSize = 16
drop.TextColor3 = CREAM
drop.Text = "Drop Egg"
drop.Parent = bar
round(drop, CREAM, 1.5)
EggHud.DropButton = drop

------------------------------------------------------------------ home arrow
local layer = screen("EggArrow", Enum.ScreenInsets.None, 3)
layer.Enabled = false
local arrow = Instance.new("Frame")
arrow.Name = "Home"
arrow.AnchorPoint = Vector2.new(0.5, 0.5)
arrow.Size = UDim2.fromOffset(112, 28)
arrow.BackgroundColor3 = NAVY
arrow.BackgroundTransparency = 0.2
arrow.Parent = layer
round(arrow, AMBER, 2)
local arrowText = text(arrow, 16, CREAM)
arrowText.Size = UDim2.fromScale(1, 1)
local pointer = text(arrow, 26, AMBER)
pointer.AnchorPoint = Vector2.new(0.5, 0.5)
pointer.Size = UDim2.fromOffset(26, 26)
pointer.Text = "▲"

-- Keeps the marker on the place when it is in view, and on an oval round the middle when it is not.
function EggHud.point(name: string?, at: Vector3?)
	layer.Enabled = name ~= nil and at ~= nil
	if not name or not at then
		return
	end
	arrowText.Text = name
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local spot = camera:WorldToViewportPoint(at)
	local middle = view / 2
	local offset = Vector2.new(spot.X, spot.Y) - middle
	if spot.Z < 0 then
		offset = Vector2.new(-offset.X, math.abs(offset.Y) + view.Y) -- behind: always points down
	end
	local reach = Vector2.new(view.X * 0.3, view.Y * 0.27)
	local far = (offset / reach).Magnitude
	local outside = spot.Z < 0 or far > 1
	if outside then
		offset /= far
	end
	arrow.Position = UDim2.fromOffset(middle.X + offset.X, middle.Y + offset.Y)
	local way = if outside and offset.Magnitude > 1 then offset.Unit else Vector2.new(0, 1)
	pointer.Position = UDim2.new(0.5, way.X * 72, 0.5, way.Y * 28)
	pointer.Rotation = math.deg(math.atan2(way.X, -way.Y))
end

------------------------------------------------------------------ edge warning
local edges = screen("EggWarning", Enum.ScreenInsets.None, -2)
local strips: { Frame } = {}
for i, side in {
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.13, 1), 0 },
	{ UDim2.fromScale(0.87, 0), UDim2.fromScale(0.13, 1), 180 },
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.16), 90 },
	{ UDim2.fromScale(0, 0.84), UDim2.fromScale(1, 0.16), 270 },
} do
	local strip = Instance.new("Frame")
	strip.Position, strip.Size = side[1], side[2]
	strip.BackgroundColor3 = CORAL
	strip.BackgroundTransparency = 1
	strip.BorderSizePixel = 0
	strip.Active = false
	local fade = Instance.new("UIGradient")
	fade.Rotation = side[3]
	fade.Transparency = NumberSequence.new(0, 1)
	fade.Parent = strip
	strip.Parent = edges
	strips[i] = strip
end

-- `danger` runs from 0 (far) to 1 (about to be caught). `lunging` is the guardian's wind-up and lunge.
function EggHud.setDanger(danger: number, lunging: boolean)
	local steady = GuiService.ReducedMotionEnabled
	local pulse = if steady then 0 else math.sin(os.clock() * (5 + danger * 9))
	local strength = if danger <= 0 then 0 else 0.04 + danger * 0.34 + pulse * 0.05 * danger
	for _, strip in strips do
		strip.BackgroundTransparency = 1 - strength
	end
	badge.BackgroundColor3 = if lunging then CORAL else AMBER:Lerp(CORAL, danger)
	badgeText.Text = if lunging then "!!" else "!"
	badgeScale.Scale = 1 + (if lunging then 0.25 else 0) + pulse * 0.08 * danger
	barEdge.Color = if lunging then CORAL else TEAL:Lerp(CORAL, danger)
end

------------------------------------------------------------------ content
function EggHud.show(name: string?, hint: string)
	bar.Visible = name ~= nil
	eggName.Text = name or ""
	guide.Text = hint
end

local big = text(top, 48, CREAM)
big.Name = "Big"
big.AnchorPoint = Vector2.new(0.5, 0.5)
big.Position = UDim2.new(0.5, 0, 0, 132) -- clear of the bar and the note, even on a short phone screen
big.Size = UDim2.fromOffset(400, 70)
big.TextTransparency = 1
local bigEdge = Instance.new("UIStroke")
bigEdge.Color = NAVY
bigEdge.Thickness = 4
bigEdge.Transparency = 1
bigEdge.Parent = big
local bigScale = Instance.new("UIScale")
bigScale.Parent = big

local shownBig = 0
local onShout: (() -> ())? = nil
function EggHud.shout(message: string, colour: Color3?, seconds: number?)
	if onShout then
		onShout()
	end
	shownBig += 1
	local mine = shownBig
	big.Text = message
	big.TextColor3 = colour or TEAL
	big.TextTransparency, bigEdge.Transparency = 0, 0
	local full = if UiKit.compact() then 0.7 else 1
	bigScale.Scale = if GuiService.ReducedMotionEnabled then full else full * 0.6
	TweenService:Create(bigScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = full }):Play()
	task.delay(seconds or 1.4, function()
		if mine == shownBig then
			TweenService:Create(big, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(bigEdge, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
	end)
end

local note = text(top, 17, CREAM)
note.Name = "Note"
note.AnchorPoint = Vector2.new(0.5, 0)
note.Position = UDim2.new(0.5, 0, 0, 64)
note.Size = UDim2.fromOffset(0, 32)
note.AutomaticSize = Enum.AutomaticSize.X
note.BackgroundColor3 = NAVY
note.BackgroundTransparency = 0.2
note.Visible = false
round(note, TEAL, 2)
local padding = Instance.new("UIPadding")
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
padding.Parent = note

local shownNote = 0
-- On a phone the middle of the screen belongs to the guardian: a shout replaces the note and stays close under the bar.
local function placeBig()
	big.Position = UDim2.new(0.5, 0, 0, if not UiKit.compact() then 132 elseif note.Visible then 116 else 78)
end
onShout = function()
	if UiKit.compact() then
		note.Visible = false
	end
	placeBig()
end
note:GetPropertyChangedSignal("Visible"):Connect(placeBig)

function EggHud.note(message: string)
	shownNote += 1
	local mine = shownNote
	note.Text = message
	note.Visible = true
	task.delay(3.5, function()
		if mine == shownNote then
			note.Visible = false
		end
	end)
end

-- Server-wide news about an exceptionally rare hatch. It slides in under the top edge and leaves by itself.
local news = text(top, 18, CREAM)
news.Name = "News"
news.RichText = true
news.AnchorPoint = Vector2.new(0.5, 0)
local function placeNews() -- at the very top, clear of the creature being shown; under the bar and note while escaping
	news.Position = UDim2.new(0.5, 0, 0, if bar.Visible then 104 else 8)
end
placeNews()
bar:GetPropertyChangedSignal("Visible"):Connect(placeNews)
news.Size = UDim2.fromOffset(0, 36)
news.AutomaticSize = Enum.AutomaticSize.X
news.BackgroundColor3 = NAVY
news.BackgroundTransparency = 0.1
news.Visible = false
local newsEdge = round(news, AMBER, 3)
local newsPadding = padding:Clone()
newsPadding.Parent = news

local shownNews = 0
function EggHud.announce(who: string, what: string, colour: Color3)
	shownNews += 1
	local mine = shownNews
	local safeName = who:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	news.Text = `★ {safeName} hatched a <font color="#{colour:ToHex()}">{what:upper()}</font>`
	newsEdge.Color = colour
	news.Visible = true
	task.delay(6, function()
		if mine == shownNews then
			news.Visible = false
		end
	end)
end

EggHud.Coral = CORAL
return EggHud
