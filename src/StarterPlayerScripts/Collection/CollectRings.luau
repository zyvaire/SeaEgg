--!strict
-- The patch of light on the sand under each earning creature. It belongs to the spot the creature was placed on, so it
-- stays put while the creature swims. A turquoise rim, with gold light growing inside it as Shells pile up. Only close ones
-- exist. Turquoise never blends into gold directly: halfway between them is a muddy green.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local ReefCapacity = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("ReefCapacity"))
local Shells = require(script.Parent.Shells)

local MAX = ReefCapacity.limit() + 2 -- a full reef plus two at a neighbour's
local WITHIN = 95
local PARTICLES_WITHIN = 60
local CANVAS = 420
local TEAL = Color3.fromRGB(40, 206, 214) -- deep enough to read on pale sand
local GOLD = Color3.fromRGB(255, 166, 28)
local PALE = Color3.fromRGB(255, 246, 214)

type Ring = {
	part: Part, water: Frame, glow: Frame, rim: UIStroke, inner: UIStroke, shimmer: UIGradient, pearls: Frame, scale: UIScale,
	motes: ParticleEmitter, burst: ParticleEmitter, glint: ParticleEmitter,
	of: BasePart?, at: CFrame, warm: number, collected: number,
}

local CollectRings = {}
local rings: { Ring } = {}
local spots: { [BasePart]: boolean } = {}
local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "ShellRings"
folder.Parent = workspace

local function circle(parent: Instance, size: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(size, size)
	frame.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function stroke(parent: Instance, thickness: number): UIStroke
	local line = Instance.new("UIStroke")
	line.Thickness = thickness
	line.Color = TEAL
	line.Parent = parent
	return line
end

local function emitter(part: Part, texture: string, light: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.EmissionDirection = Enum.NormalId.Top
	e.Shape = Enum.ParticleEmitterShape.Disc
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Color = ColorSequence.new(PALE, GOLD)
	e.LightEmission = light
	e.LightInfluence = 0
	e.Enabled = false
	e.Parent = part
	return e
end

local function build(): Ring
	local part = Instance.new("Part")
	part.Name = "ShellRing"
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(CANVAS, CANVAS)
	gui.LightInfluence = 0
	gui.MaxDistance = WITHIN + 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = part
	local all = circle(gui, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = all

	local water = circle(all, 0.74)
	water.BackgroundColor3 = TEAL
	local glow = circle(all, 0.98)
	glow.BackgroundColor3 = GOLD
	local soft = Instance.new("UIGradient")
	soft.Type = Enum.GradientType.Radial
	soft.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(0.78, 0.7), NumberSequenceKeypoint.new(1, 1),
	})
	soft.Parent = glow

	local rim = stroke(circle(all, 0.74), 8)
	local shimmer = Instance.new("UIGradient")
	shimmer.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 176, 180)), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 176, 180)),
	})
	shimmer.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.3) })
	shimmer.Parent = rim
	local inner = stroke(circle(all, 0.6), 3)
	inner.Color = GOLD

	-- Nine pearls lying along the rim.
	local pearls = circle(all, 0.74)
	for i = 1, 9 do
		local angle = i / 9 * math.pi * 2
		local dot = circle(pearls, if i % 3 == 0 then 0.075 else 0.05)
		dot.Position = UDim2.fromScale(0.5 + math.cos(angle) / 2, 0.5 + math.sin(angle) / 2)
		dot.BackgroundTransparency = 0.1
		dot.BackgroundColor3 = PALE
	end

	local motes = emitter(part, "rbxasset://textures/whiteCircle.png", 0.3)
	motes.Rate = 3
	motes.Lifetime = NumberRange.new(2, 3.4)
	motes.Speed = NumberRange.new(0.5, 1.1)
	motes.SpreadAngle = Vector2.new(12, 12)
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.13, 0.05), NumberSequenceKeypoint.new(1, 0.03) })
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 1) })
	local burst = emitter(part, "rbxasset://textures/whiteCircle.png", 0.4)
	burst.Lifetime = NumberRange.new(0.45, 1)
	burst.Speed = NumberRange.new(6, 13)
	burst.SpreadAngle = Vector2.new(50, 50)
	burst.Drag = 4
	burst.Acceleration = Vector3.new(0, 3, 0)
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.2, 0.3, 0.12), NumberSequenceKeypoint.new(1, 0) })
	burst.Transparency = NumberSequence.new(0.1, 0.7)
	local glint = emitter(part, "rbxasset://textures/particles/sparkles_main.dds", 0.7)
	glint.Lifetime = NumberRange.new(0.5, 1.1)
	glint.Speed = NumberRange.new(3, 9)
	glint.SpreadAngle = Vector2.new(40, 40)
	glint.Drag = 3
	glint.Rotation = NumberRange.new(0, 360)
	glint.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55, 0.2), NumberSequenceKeypoint.new(1, 0) })
	return {
		part = part, water = water, glow = glow, rim = rim, inner = inner, shimmer = shimmer, pearls = pearls, scale = scale,
		motes = motes, burst = burst, glint = glint, of = nil, at = CFrame.identity, warm = 0, collected = -10,
	}
end

local function seat(ring: Ring, of: BasePart)
	ring.of, ring.warm, ring.collected = of, 0, -10
	local width = (of:GetAttribute("Radius") :: number) * 2.3 + 1.5
	ring.part.Size = Vector3.new(width, 0.05, width)
	ring.at = of.CFrame
	ring.part.CFrame = ring.at * CFrame.new(0, 0.12, 0)
	ring.part.Parent = folder
end

-- Gives the rings to the nearest creatures, this player's own first.
local function share(eye: Vector3)
	local near = {}
	for spot in spots do
		local away = (spot.Position - eye).Magnitude
		if away < WITHIN then
			table.insert(near, { spot = spot, rank = away + (if spot:GetAttribute("Owner") == player.UserId then 0 else 200) })
		end
	end
	table.sort(near, function(a, b)
		return a.rank < b.rank
	end)
	local wanted = {}
	for i = 1, math.min(#near, MAX) do
		wanted[near[i].spot] = true
	end
	local free = {}
	for _, ring in rings do
		if ring.of and wanted[ring.of] then
			wanted[ring.of] = nil
		else
			ring.of = nil
			table.insert(free, ring)
		end
	end
	for spot in wanted do
		local ring = table.remove(free)
		if not ring then
			ring = build()
			table.insert(rings, ring)
		end
		seat(ring :: Ring, spot)
	end
	for _, ring in free do
		ring.motes.Enabled = false
		ring.part.Parent = nil
	end
end

-- `force` is 0 for a small pile, 1 for a large one.
function CollectRings.collect(spot: BasePart, force: number)
	for _, ring in rings do
		if ring.of == spot then
			ring.collected = os.clock()
			ring.burst:Emit(math.floor(12 + 14 * force))
			ring.glint:Emit(math.floor(4 + 8 * force))
		end
	end
end

local looked = 0
function CollectRings.update(dt: number)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	if now - looked > 0.25 then
		looked = now
		share(eye)
	end
	local calm = GuiService.ReducedMotionEnabled
	for i, ring in rings do
		local spot = ring.of
		if spot then
			if spot.CFrame ~= ring.at then -- its creature was moved
				ring.at = spot.CFrame
				ring.part.CFrame = ring.at * CFrame.new(0, 0.12, 0)
			end
			local id = spot:GetAttribute("ItemId") :: string
			local pile = Shells.earned(id) or 0
			local ready = pile >= 1
			-- Warms for a minute, so a glance tells which ones are worth a visit.
			local want = if ready then 0.35 + 0.65 * math.min(1, pile / math.max(1, Shells.rateOf(id) * 60)) else 0
			ring.warm += (want - ring.warm) * (1 - math.exp(-4 * dt))
			local warm = ring.warm
			local pulse = if calm or not ready then 0 else math.sin(now * 2.1 + i)
			local age = now - ring.collected
			local flash = math.clamp(1 - age / 0.7, 0, 1)
			if calm then
				ring.scale.Scale = 1
			elseif age < 0.16 then
				ring.scale.Scale = 1 - 0.42 * math.sin(age / 0.16 * math.pi / 2)
			elseif age < 0.9 then -- out again past its size, then to rest
				local t = (age - 0.16) / 0.74
				ring.scale.Scale = 1 - 0.42 * math.exp(-5.5 * t) * math.cos(t * 9)
			else
				ring.scale.Scale = 1 + pulse * 0.018
			end
			ring.water.BackgroundTransparency = 0.8 + 0.2 * warm
			ring.glow.BackgroundTransparency = math.clamp(1 - 0.85 * warm - 0.1 * pulse * warm - 0.6 * flash, 0, 1)
			ring.rim.Color = TEAL:Lerp(PALE, flash)
			ring.rim.Transparency = math.clamp(0.4 - 0.35 * warm - 0.3 * flash, 0, 1)
			ring.inner.Transparency = math.clamp(1 - 0.8 * warm - flash, 0, 1)
			if not calm then
				ring.shimmer.Rotation = now * 38 % 360
				ring.pearls.Rotation = now * 4 % 360
			end
			ring.motes.Enabled = ready and not calm and (spot.Position - eye).Magnitude < PARTICLES_WITHIN
		end
	end
end

local function add(spot: Instance)
	if spot:IsA("BasePart") and spot:IsDescendantOf(workspace) then
		spots[spot] = true
	end
end
function CollectRings.start()
	CollectionService:GetInstanceAddedSignal("SeaEggCreature"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SeaEggCreature"):Connect(function(spot)
		spots[spot :: BasePart] = nil
		looked = 0
	end)
	for _, spot in CollectionService:GetTagged("SeaEggCreature") do
		add(spot)
	end
end

return CollectRings
