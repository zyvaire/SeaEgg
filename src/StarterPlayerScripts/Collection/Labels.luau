--!strict
-- The label over a living creature: name in its rarity or mutation colour, rarity and size, income, and for its owner
-- the Shells waiting to be collected. CreatureView decides how much of it to show; every line folds away smoothly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local Format = require(shared:WaitForChild("CurrencyFormatter"))
local Items = require(shared:WaitForChild("Items"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local ShellIcon = require(script.Parent.ShellIcon)

type Line = { frame: GuiObject, text: TextLabel, edge: UIStroke, height: number, from: number, open: number, extra: { GuiObject } }
export type Label = {
	gui: BillboardGui,
	level: number, -- 0 nothing, 1 name and waiting Shells, 2 everything
	lift: number, -- pixels above its usual place, to clear a neighbour's label
	width: () -> number,
	height: (level: number) -> number, -- in pixels before scaling
	setEarned: (amount: number) -> (),
	update: (dt: number, scale: number, calm: boolean) -> (),
}
export type Info = { species: string, rarity: string, mutation: string, size: string, income: number, own: boolean }

local Labels = {}

local rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 120)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 90)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 240, 140)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(100, 190, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 130, 255)),
})
local divine = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 205, 80))

function Labels.tint(label: TextLabel, rarity: string, mutation: string)
	local colours = if mutation == "Rainbow" then rainbow elseif rarity == "Divine" then divine else nil
	if colours then
		label.TextColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Color = colours
		gradient.Parent = label
	else
		label.TextColor3 = if mutation == "Normal" then CreatureConfig.Rarities[rarity].colour else MutationConfig.ById[mutation].colour
	end
end

local GOLD = Color3.fromRGB(255, 214, 92)
local TALL = 90
local holder: ScreenGui? = nil

function Labels.creature(part: BasePart, info: Info, height: number, distance: number): Label
	holder = holder or UiKit.screen("CreatureLabels", Enum.ScreenInsets.None, -1)
	local gui = Instance.new("BillboardGui")
	gui.Name = "CreatureLabel"
	gui.Adornee = part
	gui.Size = UDim2.fromOffset(250, TALL)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = distance
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local all = Instance.new("Frame")
	all.AnchorPoint = Vector2.new(0.5, 1)
	all.Position = UDim2.fromScale(0.5, 1)
	all.Size = UDim2.fromScale(1, 1)
	all.BackgroundTransparency = 1
	all.Parent = gui
	local zoom = Instance.new("UIScale")
	zoom.Parent = all

	local lines: { Line } = {} -- from the bottom up
	local function line(size: number, colour: Color3, outline: number, from: number): TextLabel
		local text = UiKit.text(all, size, colour, outline)
		text.AnchorPoint = Vector2.new(0.5, 1)
		text.Size = UDim2.new(1, 0, 0, size + 2)
		table.insert(lines, { frame = text, text = text, edge = text:FindFirstChildOfClass("UIStroke") :: UIStroke, height = size + 2, from = from, open = 0, extra = {} })
		return text
	end
	local earned: TextLabel? = nil
	if info.own then
		local text = line(21, GOLD, 2.5, 1)
		text.Name = "Earned"
		text.AutomaticSize = Enum.AutomaticSize.X
		text.Size = UDim2.fromOffset(0, 23)
		text.Position = UDim2.new(0.5, 12, 1, 0)
		local icon = ShellIcon.new(text, 22)
		icon.AnchorPoint = Vector2.new(1, 0.5)
		icon.Position = UDim2.new(0, -5, 0.5, 0)
		table.insert(lines[1].extra, icon)
		earned = text
	end
	line(15, UiKit.Green, 2, 2).Text = `+{Format.full(info.income)} Shells/s`
	line(13, CreatureConfig.Rarities[info.rarity].colour, 2, 2).Text =
		`{info.rarity:upper()}{if info.size == "Normal" then "" else " · " .. info.size:upper()}`
	local title = line(20, UiKit.Cream, 2.5, 1)
	title.Name = "Title"
	title.Text = Items.creatureName(info.species, info.mutation):upper()
	Labels.tint(title, info.rarity, info.mutation)
	gui.Parent = holder

	local label: Label
	local settled, written, raised = -1, "", 0
	label = {
		gui = gui,
		level = 0,
		lift = 0,
		width = function()
			return math.max(110, title.TextBounds.X / zoom.Scale) + 14
		end,
		height = function(level)
			local total = 0
			for _, l in lines do
				total += if level >= l.from then l.height else 0
			end
			return total
		end,
		setEarned = function(amount)
			local text = Format.full(math.floor(amount + 1e-6))
			if earned and written ~= text then
				written = text
				earned.Text = text
			end
		end,
		update = function(dt, scale, calm)
			zoom.Scale = scale
			if raised ~= label.lift then
				raised += (label.lift - raised) * (if calm then 1 else 1 - math.exp(-9 * dt))
				if math.abs(label.lift - raised) < 0.5 then
					raised = label.lift
				end
				gui.SizeOffset = Vector2.new(0, 0.5 + raised / TALL)
			end
			if settled == label.level then
				return
			end
			local y, moving = 0, false
			for _, l in lines do
				local goal = if label.level >= l.from then 1 else 0
				local step = if calm then 1 else dt * 6
				l.open += math.clamp(goal - l.open, -step, step)
				moving = moving or l.open ~= goal
				local shown = l.open * l.open * (3 - 2 * l.open)
				l.frame.Visible = shown > 0.02
				l.text.TextTransparency, l.edge.Transparency = 1 - shown, 1 - shown
				l.frame.Position = UDim2.new(0.5, l.frame.Position.X.Offset, 1, -y)
				for _, extra in l.extra do
					extra.Visible = shown > 0.6
				end
				y += l.height * shown
			end
			gui.Enabled = y > 0
			settled = if moving then -1 else label.level
		end,
	}
	return label
end

return Labels
