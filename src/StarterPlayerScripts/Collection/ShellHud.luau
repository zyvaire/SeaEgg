--!strict
-- The Shell counter in the upper right: balance, below it income and what still waits in the reef, and the reaction when Shells
-- arrive.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Format = require(shared:WaitForChild("CurrencyFormatter"))
local UiKit = require(shared:WaitForChild("UiKit"))
local ShellIcon = require(script.Parent.ShellIcon)

local GOLD = Color3.fromRGB(255, 214, 92)
local WHITE = Color3.new(1, 1, 1)

local ShellHud = {}

local screen = UiKit.screen("ShellHud", UiKit.Corner.Insets, 4)
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local holder = Instance.new("Frame")
holder.Name = "Shells"
holder.BackgroundTransparency = 1
holder.Parent = screen
UiKit.fitCorner(screen, holder)
UiKit.keepClear(holder)

local shadow = Instance.new("Frame")
shadow.Name = "Shadow"
shadow.Position = UDim2.fromOffset(0, 3)
shadow.Size = UDim2.fromScale(1, 1)
shadow.BackgroundColor3 = UiKit.Deep
shadow.BackgroundTransparency = 0.65
shadow.Parent = holder
local shadowCorner = Instance.new("UICorner")
shadowCorner.CornerRadius = UDim.new(0, 18)
shadowCorner.Parent = shadow

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = WHITE
panel.BackgroundTransparency = 0.16
panel.ZIndex = 2
panel.Parent = holder
local edge = UiKit.round(panel, UDim.new(0, 18), UiKit.Teal, 1.5)
edge.Transparency = 0.3
local depth = Instance.new("UIGradient")
depth.Color = ColorSequence.new(Color3.fromRGB(30, 70, 112), UiKit.Deep)
depth.Rotation = 90
depth.Parent = panel
-- One soft line of light along the top, like the lip of a glass float.
local lip = Instance.new("Frame")
lip.Name = "Lip"
lip.AnchorPoint = Vector2.new(0.5, 0)
lip.Position = UDim2.new(0.5, 0, 0, 4)
lip.Size = UDim2.new(1, -36, 0, 2)
lip.BackgroundColor3 = WHITE
lip.BorderSizePixel = 0
lip.Parent = panel
local lipFade = Instance.new("UIGradient")
lipFade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.68), NumberSequenceKeypoint.new(1, 1) })
lipFade.Parent = lip

local icon = ShellIcon.new(panel, 46)
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Position = UDim2.new(0, 34, 0.5, -1)
local iconScale = Instance.new("UIScale")
iconScale.Parent = icon

local amount = UiKit.text(panel, 27, WHITE, 2)
amount.Name = "Balance"
amount.Position = UDim2.fromOffset(64, 7)
amount.Size = UDim2.new(1, -74, 0, 28)
amount.TextXAlignment = Enum.TextXAlignment.Left
amount.Text = "0"
local income = UiKit.text(panel, 15, UiKit.Teal, 1.5)
income.Name = "Income"
income.Position = UDim2.fromOffset(65, 36)
income.Size = UDim2.fromOffset(66, 16)
income.TextXAlignment = Enum.TextXAlignment.Left
income.Text = "+0 /s"
local waiting = UiKit.text(panel, 13, GOLD, 1.5) -- not in the wallet yet: smaller, and named
waiting.Name = "Waiting"
waiting.AnchorPoint = Vector2.new(1, 0)
waiting.Position = UDim2.new(1, -12, 0, 36)
waiting.Size = UDim2.fromOffset(80, 16)
waiting.TextXAlignment = Enum.TextXAlignment.Right
waiting.Text = ""

local gain = UiKit.text(holder, 20, GOLD, 2)
gain.Name = "Gain"
gain.AnchorPoint = Vector2.new(1, 0.5)
gain.Size = UDim2.fromOffset(140, 24)
gain.TextXAlignment = Enum.TextXAlignment.Right
gain.Visible = false
local gainEdge = gain:FindFirstChildOfClass("UIStroke") :: UIStroke

local shown, target, balance = 0, 0, 0
local incoming = 0 -- Shells still flying, already in `balance`
local bounce, warmth = 0, 0
local gained, gainAge = 0, 10
local known = false -- nothing is shown before the first real balance

local function settle()
	if incoming <= 0 then
		incoming = 0
		target = balance
	end
end

-- The true balance. Shells still in flight are held back until they land.
function ShellHud.setBalance(value: number)
	balance = value
	if not known then
		known = true
		target, shown = value, value
		amount.Text = Format.short(value)
	end
	settle()
	if target > balance then
		target = balance
	end
end

function ShellHud.setIncome(rate: number)
	income.Text = `+{Format.short(rate)} /s`
end

-- What the creatures have ready. Swimming past them brings it in.
function ShellHud.setWaiting(value: number)
	local text = if value >= 1 then `{Format.short(math.floor(value))} waiting` else ""
	if waiting.Text ~= text then
		waiting.Text = text
	end
end

-- Shows `value` less than the true balance until those Shells land.
function ShellHud.hold(value: number)
	incoming += value
	target = math.max(0, balance - incoming)
	shown = target
	amount.Text = Format.short(shown)
end

-- `held` Shells were already kept back with hold.
function ShellHud.expect(value: number, held: boolean?)
	incoming += if held then 0 else value
	if gainAge > 1.1 then
		gained = 0
	end
	gained += value
end

-- `value` Shells touch the counter.
function ShellHud.land(value: number)
	incoming -= value
	target = math.min(balance, target + value)
	settle()
	gainAge = 0
	gain.Text = `+{Format.short(gained)}`
	bounce, warmth = 1, 1
end

function ShellHud.iconAt(): Vector2
	-- In the coordinates of a screen without insets, where the flying Shells live.
	return icon.AbsolutePosition + icon.AbsoluteSize / 2 + GuiService:GetGuiInset()
end

function ShellHud.setVisible(on: boolean)
	screen.Enabled = on and known
end

function ShellHud.update(dt: number)
	local calm = GuiService.ReducedMotionEnabled
	if shown ~= target then
		local step = (target - shown) * (1 - math.exp(-9 * dt))
		shown += if step >= 0 then math.max(step, dt * 12) else step
		if calm or math.abs(target - shown) < 0.6 or (step > 0 and shown > target) then
			shown = target
		end
		amount.Text = Format.short(math.floor(shown))
	end
	if bounce > 0 then
		bounce = math.max(0, bounce - dt * 4.5)
		iconScale.Scale = if calm then 1 else 1 + 0.24 * math.sin(bounce * math.pi) * bounce ^ 0.5
	end
	if warmth > 0 then
		warmth = math.max(0, warmth - dt * 2.2)
		amount.TextColor3 = WHITE:Lerp(GOLD, warmth)
		edge.Color = UiKit.Teal:Lerp(GOLD, warmth * 0.7)
	end
	if gainAge < 1.6 then
		gainAge += dt
		local fade = math.clamp((gainAge - 1) / 0.5, 0, 1)
		gain.Visible = gainAge < 1.5
		gain.TextTransparency, gainEdge.Transparency = fade, fade
		gain.Position = UDim2.new(0, -12, 0.5, if calm then 0 else -10 * fade)
	end
end

return ShellHud
