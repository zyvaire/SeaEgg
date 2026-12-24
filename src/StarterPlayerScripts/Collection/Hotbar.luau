--!strict
-- The hotbar and the bag. Slots are this player's own arrangement, kept by the server between visits; what they own and
-- hold comes from the server.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local IndexView = require(script.Parent:WaitForChild("IndexView"))
local Labels = require(script.Parent.Labels)

export type State = { items: { Items.Item }, equipped: string?, hotbar: { string }?, slots: number, capacity: number }
type Cell = { button: TextButton, edge: UIStroke, view: ViewportFrame, tag: TextLabel, id: string? }

local Hotbar = {}
Hotbar.onSelect = nil :: ((id: string?) -> ())?
Hotbar.onArranged = nil :: ((slots: { string }) -> ())?

local COUNT = ReefConfig.HotbarSlots
local NUMBERS = {
	Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine,
}
local EMPTY_EDGE = Color3.fromRGB(74, 120, 160)

local slots: { string } = table.create(COUNT, "") -- item ids; "" is empty
local owned: { [string]: Items.Item } = {}
local arranged: string? = nil -- the slots as the server last heard them; nil until the first update
local state: State = { items = {}, equipped = nil, slots = ReefConfig.InventorySlots, capacity = ReefConfig.ActiveCreatures }

------------------------------------------------------------------ pictures
local function draw(view: ViewportFrame, item: Items.Item?)
	view:ClearAllChildren()
	if not item then
		return
	end
	local model = ItemModels.build(item)
	model:PivotTo(CFrame.identity)
	local box, size = model:GetBoundingBox()
	model:PivotTo(CFrame.new(-box.Position))
	local camera = Instance.new("Camera")
	camera.FieldOfView = 25
	local reach = math.max(size.X, size.Y, size.Z) * 2.45
	camera.CFrame = CFrame.lookAt(Vector3.new(-0.55, 0.3, -1).Unit * reach, Vector3.zero)
	camera.Parent = view
	model.Parent = view
	view.CurrentCamera = camera
end

local function newCell(parent: Instance, name: string, size: number): Cell
	local button = UiKit.button(parent, name, "", UDim2.fromOffset(size, size))
	button.AutoButtonColor = false
	local edge = UiKit.round(button, UDim.new(0, 14), EMPTY_EDGE, 2)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(190, 205, 220)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(0.4, -1, 0.8)
	view.Parent = button
	local tag = UiKit.text(button, 12, UiKit.Cream, 1.5)
	tag.Name = "Size"
	tag.AnchorPoint = Vector2.new(1, 1)
	tag.Position = UDim2.new(1, -5, 1, -3)
	tag.Size = UDim2.new(1, -8, 0, 13)
	tag.TextXAlignment = Enum.TextXAlignment.Right
	tag.ZIndex = 3
	return { button = button, edge = edge, view = view, tag = tag, id = nil }
end

local function fill(cell: Cell, item: Items.Item?)
	local id = if item then item.id else nil
	if cell.id ~= id then
		cell.id = id
		draw(cell.view, item)
	end
	cell.tag.Text = if item and item.size ~= "Normal" then item.size else ""
end

------------------------------------------------------------------ layout
local screen = UiKit.screen("Hotbar", Enum.ScreenInsets.DeviceSafeInsets, 4)
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -10)
bar.BackgroundTransparency = 1
bar.AutomaticSize = Enum.AutomaticSize.XY
bar.Parent = screen
UiKit.keepClear(bar)
local row = Instance.new("UIListLayout")
row.FillDirection = Enum.FillDirection.Horizontal
row.SortOrder = Enum.SortOrder.LayoutOrder
row.Padding = UDim.new(0, 6)
row.Parent = bar

local cells: { Cell } = {}
for i = 1, COUNT do
	local cell = newCell(bar, "Slot" .. i, 58)
	cell.button.LayoutOrder = i
	local number = UiKit.text(cell.button, 13, UiKit.Cream, 1.5)
	number.Name = "Number"
	number.Position = UDim2.fromOffset(6, 3)
	number.Size = UDim2.fromOffset(14, 14)
	number.TextXAlignment = Enum.TextXAlignment.Left
	number.ZIndex = 3
	number.Text = tostring(i)
	cells[i] = cell
end
local bagButton = UiKit.button(bar, "Bag", "Bag", UDim2.fromOffset(58, 58))
bagButton.LayoutOrder = COUNT + 1
bagButton.TextYAlignment = Enum.TextYAlignment.Top
bagButton.TextSize = 16
UiKit.round(bagButton, UDim.new(0, 14), UiKit.Teal, 2)
local bagInset = Instance.new("UIPadding")
bagInset.PaddingTop = UDim.new(0, 10)
bagInset.Parent = bagButton
local bagCount = UiKit.text(bagButton, 13, UiKit.Teal)
bagCount.Position = UDim2.fromOffset(0, 20)
bagCount.Size = UDim2.new(1, 0, 0, 16)

-- What is in hand, and what to do with it.
local caption = UiKit.text(screen, 17, UiKit.Cream, 2.5)
caption.Name = "Held"
caption.AnchorPoint = Vector2.new(0.5, 1)
caption.Size = UDim2.fromOffset(420, 20)
local hint = UiKit.text(screen, 15, UiKit.Teal, 2)
hint.Name = "Hint"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Size = UDim2.fromOffset(420, 18)

------------------------------------------------------------------ bag
local panel = Instance.new("Frame")
panel.Name = "BagPanel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.BackgroundColor3 = UiKit.Navy
panel.BackgroundTransparency = 0.08
panel.Active = true
panel.Visible = false
panel.Parent = screen
UiKit.round(panel, UDim.new(0, 22), UiKit.Teal, 3)
local title = UiKit.text(panel, 20, UiKit.Cream)
title.Position = UDim2.fromOffset(18, 10)
title.Size = UDim2.new(1, -150, 0, 24)
title.TextXAlignment = Enum.TextXAlignment.Left
local close = UiKit.button(panel, "Close", "X", UDim2.fromOffset(38, 38))
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 6)
UiKit.round(close, UDim.new(0.5, 0), UiKit.Cream, 2)
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Items"
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.Position = UDim2.fromOffset(12, 50)
scroll.Size = UDim2.new(1, -24, 1, -60)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = UiKit.Teal
scroll.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(95, 106)
grid.CellPadding = UDim2.fromOffset(8, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.Parent = scroll
local gridInset = Instance.new("UIPadding")
gridInset.PaddingTop, gridInset.PaddingBottom = UDim.new(0, 4), UDim.new(0, 6)
gridInset.Parent = scroll
local empty = UiKit.text(panel, 16, UiKit.Cream)
empty.Position = UDim2.fromOffset(20, 60)
empty.Size = UDim2.new(1, -40, 1, -80)
empty.TextWrapped = true
empty.Text = "Nothing here yet. Steal an egg from the Coral Reef and bring it past the shell arch."

-- The same panel shows the collection index instead.
IndexView.attach(panel, title)
local indexOpen = false
local indexButton = UiKit.button(panel, "IndexButton", "Index", UDim2.fromOffset(72, 32))
indexButton.AnchorPoint = Vector2.new(1, 0)
indexButton.Position = UDim2.new(1, -54, 0, 9)
UiKit.round(indexButton, UDim.new(0.5, 0), UiKit.Amber, 2)

local bagCells: { [string]: { cell: Cell, name: TextLabel } } = {}

local function bag(): { Items.Item }
	local list = {}
	for _, item in state.items do
		if item.kind == "Egg" or not item.placed then
			table.insert(list, item)
		end
	end
	return list
end

local function select(id: string?)
	if Hotbar.onSelect then
		Hotbar.onSelect(id)
	end
end

-- Puts an item in the hotbar: where it already is, else an empty slot, else the slot in use, else the last one.
local function slotFor(id: string): number
	local place = table.find(slots, id) or table.find(slots, "")
	if not place then
		place = if state.equipped then table.find(slots, state.equipped) else nil
	end
	local chosen = place or COUNT
	slots[chosen] = id
	return chosen
end

local render: () -> ()

local function refreshBag()
	if not panel.Visible then
		return
	end
	local list = bag()
	local seen = {}
	for i, item in list do
		seen[item.id] = true
		local entry = bagCells[item.id]
		if not entry then
			local cell = newCell(scroll, "Item", 98)
			cell.view.Size = UDim2.new(1, 0, 1, -30)
			cell.tag.AnchorPoint = Vector2.new(0.5, 1)
			cell.tag.Position = UDim2.new(0.5, 0, 1, -4)
			cell.tag.TextXAlignment = Enum.TextXAlignment.Center
			local name = UiKit.text(cell.button, 13, UiKit.Cream)
			name.AnchorPoint = Vector2.new(0.5, 1)
			name.Position = UDim2.new(0.5, 0, 1, -17)
			name.Size = UDim2.new(1, -6, 0, 14)
			name.TextTruncate = Enum.TextTruncate.AtEnd
			name.Text = Items.name(item)
			Labels.tint(name, item.rarity, if item.kind == "Creature" then item.mutation else "Normal")
			cell.edge.Color = CreatureConfig.Rarities[item.rarity].colour
			fill(cell, item)
			cell.tag.Text = `{if item.size == "Normal" then "" else item.size .. " "}{Items.weightText(item.weight)}`
			cell.button.Activated:Connect(function()
				slotFor(item.id)
				select(item.id)
				Hotbar.setBag(false)
				render()
			end)
			entry = { cell = cell, name = name }
			bagCells[item.id] = entry
		end
		entry.cell.button.LayoutOrder = -i -- newest first
	end
	for id, entry in bagCells do
		if not seen[id] then
			entry.cell.button:Destroy()
			bagCells[id] = nil
		end
	end
	empty.Visible = #list == 0 and not indexOpen
	if indexOpen then
		return
	end
	title.Text = `Bag {#list}/{state.slots}   Reef {#state.items - #list}/{state.capacity}`
end

local function setIndex(open: boolean)
	indexOpen = open
	scroll.Visible = not open
	indexButton.Text = if open then "Bag" else "Index"
	IndexView.show(open)
	refreshBag()
end
indexButton.Activated:Connect(function()
	setIndex(not indexOpen)
end)

function Hotbar.setBag(open: boolean)
	panel.Visible = open
	setIndex(false)
	caption.Visible, hint.Visible = not open, not open
	if open then
		refreshBag()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = scroll:FindFirstChildWhichIsA("TextButton") or close
		end
	else
		GuiService.SelectedObject = nil
		for _, entry in bagCells do -- pictures are only kept while they can be seen
			entry.cell.button:Destroy()
		end
		table.clear(bagCells)
	end
end

function Hotbar.isBagOpen(): boolean
	return panel.Visible
end

------------------------------------------------------------------ updates
local function tell()
	local now = table.concat(slots, "\n")
	if arranged and arranged ~= now and Hotbar.onArranged then
		arranged = now
		Hotbar.onArranged(slots)
	end
end

function render()
	for i, cell in cells do
		local item = owned[slots[i]]
		fill(cell, item)
		local chosen = item ~= nil and item.id == state.equipped
		cell.edge.Color = if chosen then UiKit.Amber elseif item then CreatureConfig.Rarities[item.rarity].colour else EMPTY_EDGE
		cell.edge.Thickness = if chosen then 4 else 2
		cell.button.BackgroundColor3 = if chosen then Color3.fromRGB(44, 92, 136) else UiKit.Navy
		cell.button.BackgroundTransparency = if item then 0.2 else 0.45
	end
	local held = if state.equipped then owned[state.equipped] else nil
	for _, old in caption:GetChildren() do
		if old:IsA("UIGradient") then
			old:Destroy()
		end
	end
	caption.Text = ""
	if held then
		caption.Text = `{if held.size == "Normal" then "" else held.size .. " "}{Items.name(held)} · {Items.weightText(held.weight)}`
		Labels.tint(caption, held.rarity, if held.kind == "Creature" then held.mutation else "Normal")
	end
	bagCount.Text = `{#bag()}/{state.slots}`
	refreshBag()
	tell()
end

function Hotbar.update(new: State)
	state = new
	table.clear(owned)
	for _, item in bag() do
		owned[item.id] = item
	end
	if not arranged then -- as they left it last time
		slots = Items.arrangement(new.hotbar, COUNT, function(id)
			return owned[id] ~= nil
		end)
		arranged = table.concat(slots, "\n")
	end
	for i, id in slots do
		if id ~= "" and not owned[id] then
			slots[i] = ""
		end
	end
	for _, item in bag() do -- fill free slots, oldest first
		if not table.find(slots, item.id) and table.find(slots, "") then
			slotFor(item.id)
		end
	end
	if new.equipped and owned[new.equipped] and not table.find(slots, new.equipped) then
		slotFor(new.equipped)
	end
	render()
end

function Hotbar.setHint(text: string, colour: Color3?)
	hint.Text = text
	hint.TextColor3 = colour or UiKit.Teal
end

function Hotbar.held(): Items.Item?
	return if state.equipped then owned[state.equipped] else nil
end

-- Any item of this player's, in the bag or in the reef.
function Hotbar.find(id: string): Items.Item?
	for _, item in state.items do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Hotbar.capacity(): number
	return state.capacity
end

local function press(i: number)
	local id = slots[i]
	if id and id ~= "" then
		select(if id == state.equipped then nil else id)
	end
end
for i, cell in cells do
	cell.button.Activated:Connect(function()
		press(i)
	end)
end
bagButton.Activated:Connect(function()
	Hotbar.setBag(not panel.Visible)
end)
close.Activated:Connect(function()
	Hotbar.setBag(false)
end)

-- Moves along the filled slots; past either end the hands are empty.
local function cycle(step: number)
	local at = if state.equipped then table.find(slots, state.equipped) or 0 else (if step > 0 then 0 else COUNT + 1)
	local i = at + step
	while i >= 1 and i <= COUNT do
		if slots[i] ~= "" then
			return select(slots[i])
		end
		i += step
	end
	select(nil)
end

------------------------------------------------------------------ keys
local context = Instance.new("InputContext")
context.Name = "HotbarContext"
context.Priority = 1900
local function bind(name: string, keys: { Enum.KeyCode }, run: () -> ())
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Pressed:Connect(function()
		if UserInputService:GetFocusedTextBox() == nil and not GuiService.MenuIsOpen then
			run()
		end
	end)
	action.Parent = context
end
for i = 1, COUNT do
	bind("Slot" .. i, { NUMBERS[i] }, function()
		press(i)
	end)
end
bind("Next", { Enum.KeyCode.ButtonR1 }, function()
	cycle(1)
end)
bind("Previous", { Enum.KeyCode.ButtonL1 }, function()
	cycle(-1)
end)
bind("Bag", { Enum.KeyCode.B, Enum.KeyCode.DPadUp }, function()
	Hotbar.setBag(not panel.Visible)
end)
context.Parent = ReplicatedStorage

------------------------------------------------------------------ screen size
local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	local compact = view.Y < 500 or view.X < 760
	local size = if compact then 46 else 58
	for _, cell in cells do
		cell.button.Size = UDim2.fromOffset(size, size)
	end
	bagButton.Size = UDim2.fromOffset(size, size)
	bagInset.PaddingTop = UDim.new(0, if compact then 5 else 10)
	bagCount.Position = UDim2.fromOffset(0, if compact then 18 else 20)
	bar.Position = UDim2.new(0.5, 0, 1, if compact then -6 else -10)
	hint.Position = UDim2.new(0.5, 0, 1, -(size + (if compact then 12 else 18)))
	caption.Position = UDim2.new(0.5, 0, 1, -(size + (if compact then 30 else 38)))
	panel.Position = UDim2.new(0.5, 0, 1, -(size + 18))
	panel.Size = UDim2.fromOffset(math.min(470, view.X - 260), math.clamp(view.Y - size - 90, 150, 380))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
local function showNumbers()
	for _, cell in cells do
		local number = cell.button:FindFirstChild("Number") :: TextLabel
		number.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showNumbers)
showNumbers()
fit()
render()

return Hotbar
