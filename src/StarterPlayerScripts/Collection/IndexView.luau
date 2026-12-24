--!strict
-- The collection index: every creature this player has ever hatched, and with which mutations. The server keeps the list.
-- Creatures not found yet are dark shapes. An exotic is left out until it has been found, as no wild egg holds one yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))

type Found = { [string]: { [string]: boolean } }

local IndexView = {}
local found: Found = {}
local scroll: ScrollingFrame? = nil
local label: TextLabel? = nil

local order: { string } = {}
for id, kind in CreatureConfig.Species do
	if kind.finished then
		table.insert(order, id)
	end
end
table.sort(order, function(a, b)
	local x, y = CreatureConfig.Species[a], CreatureConfig.Species[b]
	return if x.income == y.income then a < b else x.income < y.income
end)

local function card(id: string, place: number, parent: Instance)
	local kind, page = CreatureConfig.Species[id], found[id]
	local frame = Instance.new("Frame")
	frame.Name = id
	frame.LayoutOrder = place
	frame.BackgroundColor3 = UiKit.Deep
	frame.BackgroundTransparency = 0.25
	frame.Parent = parent
	UiKit.round(frame, UDim.new(0, 14), if page then CreatureConfig.Rarities[kind.rarity].colour else Color3.fromRGB(74, 120, 160), 2)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Position = UDim2.fromOffset(4, 2)
	view.Size = UDim2.new(1, -8, 1, -38)
	view.Ambient = Color3.fromRGB(190, 205, 220)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(0.4, -1, 0.8)
	view.ImageColor3 = if page then Color3.new(1, 1, 1) else Color3.fromRGB(6, 16, 32)
	view.Parent = frame
	-- Shown with the rarest mutation found.
	local shown = "Normal"
	for _, mutation in MutationConfig.List do
		if page and page[mutation.id] then
			shown = mutation.id
		end
	end
	local model = ItemModels.creature(id, "Normal", shown)
	model:PivotTo(CFrame.identity)
	local box, size = model:GetBoundingBox()
	model:PivotTo(CFrame.new(-box.Position))
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 25
	camera.CFrame = CFrame.lookAt(Vector3.new(-0.55, 0.3, -1).Unit * math.max(size.X, size.Y, size.Z) * 2.45, Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera

	local name = UiKit.text(frame, 13, if page then CreatureConfig.Rarities[kind.rarity].colour else UiKit.Cream)
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -19)
	name.Size = UDim2.new(1, -6, 0, 14)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = if page then kind.name else "???"
	-- One pearl for each mutation.
	for i, mutation in MutationConfig.List do
		local pearl = Instance.new("Frame")
		pearl.AnchorPoint = Vector2.new(0.5, 0.5)
		pearl.Position = UDim2.new(0.5, (i - 3.5) * 14, 1, -10)
		pearl.Size = UDim2.fromOffset(9, 9)
		local got = page ~= nil and page[mutation.id] == true
		pearl.BackgroundColor3 = if got then mutation.colour else UiKit.Navy
		pearl.Parent = frame
		UiKit.round(pearl, UDim.new(0.5, 0), if got then UiKit.Cream else Color3.fromRGB(74, 120, 160), 1)
	end
end

local function clear()
	for _, thing in if scroll then scroll:GetChildren() else {} do
		if thing:IsA("Frame") then
			thing:Destroy()
		end
	end
end

local function render()
	local list = scroll
	if not list or not list.Visible then
		return
	end
	clear()
	local have, of, place = 0, 0, 0
	for _, id in order do
		if found[id] or not ExoticConfig.Kinds[id] then
			place += 1
			of += 1
			have += if found[id] then 1 else 0
			card(id, place, list)
		end
	end
	if label then
		label.Text = `Index {have}/{of}`
	end
end

-- Lives in the bag's panel, in place of its items.
function IndexView.attach(panel: Frame, title: TextLabel)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Index"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(12, 50)
	list.Size = UDim2.new(1, -24, 1, -60)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = UiKit.Teal
	list.Visible = false
	list.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(98, 112)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = list
	local inset = Instance.new("UIPadding")
	inset.PaddingTop, inset.PaddingBottom = UDim.new(0, 4), UDim.new(0, 6)
	inset.Parent = list
	scroll, label = list, title
end

function IndexView.show(open: boolean)
	if scroll then
		scroll.Visible = open
		clear() -- pictures are only kept while they can be seen
		render()
	end
end

-- How many different species have been hatched, as far as this screen has been told.
function IndexView.kinds(): number
	local count = 0
	for _ in found do
		count += 1
	end
	return count
end

function IndexView.update(new: Found)
	found = new
	render()
end

return IndexView
