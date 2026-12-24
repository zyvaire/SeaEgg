--!strict
-- The label over an egg or creature: name in its rarity or mutation colour, then rarity, weight and income.
-- Far away only the name shows, and farther still nothing does.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local Items = require(shared:WaitForChild("Items"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))

export type Label = { gui: BillboardGui, detail: Frame, setDetail: (on: boolean) -> () }
export type Info = { species: string, rarity: string, mutation: string, size: string, weight: number, income: number }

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

local holder: ScreenGui? = nil

function Labels.creature(part: BasePart, info: Info, height: number, distance: number): Label
	holder = holder or UiKit.screen("CreatureLabels", Enum.ScreenInsets.None, -1)
	local gui = Instance.new("BillboardGui")
	gui.Name = "CreatureLabel"
	gui.Adornee = part
	gui.Size = UDim2.fromOffset(230, 78)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = distance
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local title = UiKit.text(gui, 19, UiKit.Cream, 2.5)
	title.Name = "Title"
	title.AnchorPoint = Vector2.new(0, 1)
	title.Position = UDim2.new(0, 0, 1, -54)
	title.Size = UDim2.new(1, 0, 0, 22)
	title.Text = Items.creatureName(info.species, info.mutation):upper()
	Labels.tint(title, info.rarity, info.mutation)
	local detail = Instance.new("Frame")
	detail.Name = "Detail"
	detail.BackgroundTransparency = 1
	detail.Position = UDim2.new(0, 0, 1, -54)
	detail.Size = UDim2.new(1, 0, 0, 54)
	detail.Parent = gui
	for i, line in {
		{ info.rarity, CreatureConfig.Rarities[info.rarity].colour },
		{ `{if info.size == "Normal" then "" else info.size .. " · "}{Items.weightText(info.weight)}`, UiKit.Cream },
		{ `+{Items.number(info.income)} Shells/s`, UiKit.Green },
	} do
		local text = UiKit.text(detail, 15, line[2] :: Color3, 2)
		text.Position = UDim2.fromOffset(0, (i - 1) * 17)
		text.Size = UDim2.new(1, 0, 0, 17)
		text.Text = line[1] :: string
	end
	gui.Parent = holder
	return {
		gui = gui,
		detail = detail,
		setDetail = function(on)
			detail.Visible = on
			title.Position = UDim2.new(0, 0, 1, if on then -54 else -4)
		end,
	}
end

return Labels
