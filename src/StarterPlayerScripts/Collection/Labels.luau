--!strict
-- The label over a living creature: name in its rarity or mutation colour, rarity and size, income, and for its owner
-- the Shells waiting to be collected. CreatureView decides how much of it to show; every line folds away smoothly. It is
-- lettering on the screen that follows the creature, so no fish or plant in front ever cuts through it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local Format = require(shared:WaitForChild("CurrencyFormatter"))
local Items = require(shared:WaitForChild("Items"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local ShellIcon = require(script.Parent.ShellIcon)

type Line = { frame: GuiObject, text: TextLabel, edge: UIStroke, height: number, from: number, open: number, beside: number, extra: { GuiObject } }
export type Label = {
	gui: Frame, -- visible while any of it is
	above: Vector3, -- its place over the middle of the creature
	level: number, -- 0 nothing, 1 the name, 2 with the waiting Shells, 3 everything, 4 with how to collect
	lift: number, -- pixels above its usual place, to clear a neighbour's label
	slide: number, -- pixels sideways, to stay whole at the edge of the screen
	width: (level: number) -> number,
	height: (level: number) -> number, -- in pixels before scaling
	setEarned: (amount: number) -> (),
	pop: () -> (), -- a small bounce when it is collected
	update: (dt: number, scale: number, calm: boolean) -> (),
	size: () -> (number, number), -- in pixels, as it is drawn now
	at: () -> (number, number), -- pixels sideways and up from its usual place, on its way to `slide` and `lift`
	move: (slide: number, lift: number) -> (), -- there at once
	put: (at: Vector3) -> (), -- where on the screen its usual place is now
	hide: () -> (), -- at once; it folds open again when it gets a level
}
export type Info = { species: string, rarity: string, mutation: string, size: string, weight: number, income: number, own: boolean }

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
local WIDE, TALL = 360, 130
local BIG, SMALL = 24, 17 -- the two sizes of lettering, and their outlines
local BIG_EDGE, SMALL_EDGE = 3, 2.5
local MARGIN = 14 -- outlines and a little air, both sides together

-- Dark colours, such as Abyssal's purple, are lifted until they stand out from the water.
local function clear(colour: Color3): Color3
	local light = 0.3 * colour.R + 0.59 * colour.G + 0.11 * colour.B
	return if light < 0.68 then colour:Lerp(Color3.new(1, 1, 1), (0.68 - light) / (1 - light)) else colour
end
local function amountText(amount: number): string
	return if amount >= 10_000 then Format.short(amount) else Format.full(amount)
end
local holder: ScreenGui? = nil

function Labels.creature(info: Info, height: number): Label
	local screen = holder or UiKit.screen("CreatureLabels", Enum.ScreenInsets.DeviceSafeInsets, -2) -- what the camera counts from
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	holder = screen
	local gui = Instance.new("Frame")
	gui.Name = "CreatureLabel"
	gui.AnchorPoint = Vector2.new(0.5, 1)
	gui.Size = UDim2.fromOffset(WIDE, TALL)
	gui.BackgroundTransparency = 1
	gui.Visible = false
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
		table.insert(lines, { frame = text, text = text, edge = text:FindFirstChildOfClass("UIStroke") :: UIStroke, height = size + 2, from = from, open = 0, beside = 0, extra = {} })
		return text
	end
	local earned: TextLabel? = nil
	if info.own then
		line(SMALL, UiKit.Teal, SMALL_EDGE, 4).Text = "SWIM CLOSE TO COLLECT"
		local text = line(BIG, GOLD, BIG_EDGE, 2)
		text.Name = "Earned"
		text.AutomaticSize = Enum.AutomaticSize.X
		text.Size = UDim2.fromOffset(0, BIG + 2)
		text.Position = UDim2.new(0.5, 12, 1, 0)
		local icon = ShellIcon.new(text, BIG + 1)
		icon.AnchorPoint = Vector2.new(1, 0.5)
		icon.Position = UDim2.new(0, -5, 0.5, 0)
		table.insert(lines[2].extra, icon)
		lines[2].beside = BIG + 8
		earned = text
	end
	line(SMALL, UiKit.Green, SMALL_EDGE, 3).Text = `+{amountText(info.income)} Shells/s`
	line(SMALL, clear(CreatureConfig.Rarities[info.rarity].colour), SMALL_EDGE, 3).Text =
		`{info.rarity:upper()}{if info.size == "Normal" then "" else " · " .. info.size:upper()} · {Items.weightText(info.weight)}`
	local title = line(BIG, UiKit.Cream, BIG_EDGE, 1)
	title.Name = "Title"
	title.Text = Items.creatureName(info.species, info.mutation):upper()
	Labels.tint(title, info.rarity, info.mutation)
	title.TextColor3 = clear(title.TextColor3)
	gui.Parent = screen

	local label: Label
	local settled, written, raised, slid, popped = -1, "", 0, 0, -1
	label = {
		gui = gui,
		above = Vector3.new(0, height, 0),
		level = 0,
		lift = 0,
		slide = 0,
		width = function(level)
			local widest = 110
			for _, l in lines do
				widest = if level >= l.from then math.max(widest, l.text.TextBounds.X / zoom.Scale + l.beside) else widest
			end
			return widest + MARGIN
		end,
		height = function(level)
			local total = 0
			for _, l in lines do
				total += if level >= l.from then l.height else 0
			end
			return total
		end,
		setEarned = function(amount)
			local text = amountText(math.floor(amount + 1e-6))
			if earned and written ~= text then
				written = text
				earned.Text = text
			end
		end,
		pop = function()
			popped = os.clock()
		end,
		update = function(dt, scale, calm)
			local bounce = if calm then 1 else math.clamp((os.clock() - popped) / 0.35, 0, 1)
			zoom.Scale = scale * (1 + 0.25 * math.sin(bounce * math.pi))
			if raised ~= label.lift or slid ~= label.slide then
				local step = if calm then 1 else 1 - math.exp(-9 * dt)
				raised += (label.lift - raised) * step
				slid += (label.slide - slid) * step
				if math.abs(label.lift - raised) < 0.5 and math.abs(label.slide - slid) < 0.5 then
					raised, slid = label.lift, label.slide
				end
				label.move(slid, raised)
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
			gui.Visible = y > 0
			settled = if moving then -1 else label.level
		end,
		size = function()
			local widest, y, top = 0, 0, 0
			for _, l in lines do
				if l.frame.Visible then
					widest = math.max(widest, l.text.TextBounds.X + (l.beside + MARGIN) * zoom.Scale)
					top = math.max(top, y + l.height) -- letters are full height from the start, however faint
					y += l.height * l.open * l.open * (3 - 2 * l.open)
				end
			end
			return widest, top * zoom.Scale
		end,
		at = function()
			return slid, raised
		end,
		move = function(slide, lift)
			slid, raised = slide, lift
		end,
		put = function(at)
			gui.Position = UDim2.fromOffset(math.round(at.X + slid), math.round(at.Y - raised))
		end,
		hide = function()
			label.level = 0
			for _, l in lines do
				l.open = 0
				l.frame.Visible = false
			end
			gui.Visible = false
			settled = 0
		end,
	}
	return label
end

return Labels
