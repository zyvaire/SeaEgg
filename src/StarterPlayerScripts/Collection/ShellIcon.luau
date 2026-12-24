--!strict
-- The Shell: a golden scallop drawn with plain frames, so it is sharp at any size and needs no uploaded picture.
-- Everything is in fractions of the holder, which can be scaled, turned and faded as one.
local ShellIcon = {}

local OUTLINE = Color3.fromRGB(72, 38, 14)
local GOLD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 250, 206)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 214, 92)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(226, 128, 34)),
})
local HINGE = Vector2.new(0.5, 0.86)
-- Side ribs first, so the middle one lies on top.
local RIBS = { { -68, 0.5 }, { 68, 0.5 }, { -46, 0.62 }, { 46, 0.62 }, { -23, 0.71 }, { 23, 0.71 }, { 0, 0.75 } }

local function pill(parent: Instance, middle: Vector2, size: Vector2, turn: number, z: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(middle.X, middle.Y)
	frame.Size = UDim2.fromScale(size.X, size.Y)
	frame.Rotation = turn
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function golden(frame: Frame)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Color = GOLD
	gradient.Rotation = 90
	gradient.Parent = frame
end

-- `size` is in pixels. The parent's gui must use sibling ZIndex.
function ShellIcon.new(parent: Instance, size: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Shell"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	pill(holder, HINGE + Vector2.new(0, -0.01), Vector2.new(0.5, 0.27), 0, 1).BackgroundColor3 = OUTLINE
	for i, rib in RIBS do
		local angle, length = math.rad(rib[1]), rib[2]
		local middle = HINGE + Vector2.new(math.sin(angle), -math.cos(angle)) * length / 2
		pill(holder, middle, Vector2.new(0.33, length + 0.13), rib[1], 1).BackgroundColor3 = OUTLINE
		-- A dark sliver under each rib separates it from its neighbour.
		pill(holder, middle, Vector2.new(0.235, length + 0.02), rib[1], 1 + i).BackgroundColor3 = Color3.fromRGB(176, 88, 22)
		golden(pill(holder, middle, Vector2.new(0.185, length), rib[1], 1 + i))
	end
	golden(pill(holder, HINGE + Vector2.new(0, -0.01), Vector2.new(0.38, 0.15), 0, 9))
	local shine = pill(holder, Vector2.new(0.36, 0.33), Vector2.new(0.07, 0.2), -23, 10)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.15
	return holder
end

return ShellIcon
