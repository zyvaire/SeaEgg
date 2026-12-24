--!strict
-- Where eggs and creatures may go inside a base. The preview and the server both use this, so a green ring
-- means the server will agree. Positions are x to the right of the gate and z into the base.
local Items = require(script.Parent.Items)
local Layout = require(script.Parent.BaseLayout)

export type Rect = { x0: number, x1: number, z0: number, z1: number }
-- Something round, or longer one way than the other: then it is everything within `r` of the line from -d to +d.
export type Circle = { x: number, z: number, r: number, dx: number?, dz: number? }
export type Ground = { rects: { Rect }, plants: { Circle } }

local PlacementRules = {}

function PlacementRules.toLocal(origin: CFrame, at: Vector3): (number, number)
	local p = origin:PointToObjectSpace(at)
	return p.X, -p.Z
end

function PlacementRules.toWorld(origin: CFrame, x: number, z: number, yaw: number, height: number): CFrame
	return origin * CFrame.new(x, height, -z) * CFrame.Angles(0, math.rad(yaw), 0)
end

-- Reads the plot's own rocks and coral, so new planting is respected without more settings.
function PlacementRules.survey(plot: Instance): Ground
	local origin = (plot:WaitForChild("Origin") :: BasePart).CFrame
	local plants: { Circle } = {}
	local planting = plot:FindFirstChild("Planting")
	for _, part in if planting then planting:GetDescendants() else {} do
		if part:IsA("BasePart") and not string.find(part.Name, "Far$") then
			local x, z = PlacementRules.toLocal(origin, part.Position)
			table.insert(plants, { x = x, z = z, r = math.max(part.Size.X, part.Size.Z) * 0.45 })
		end
	end
	return { rects = Layout.Blocked, plants = plants }
end

-- The space an egg or creature takes when it stands there, turned that way.
function PlacementRules.body(kind: string, species: string, size: string, x: number, z: number, yaw: number): Circle
	local across, along = Items.body(kind, species, size)
	local r = math.min(across, along)
	local a = math.rad(yaw)
	if along > across then
		return { x = x, z = z, r = r, dx = -math.sin(a) * (along - r), dz = math.cos(a) * (along - r) }
	end
	return { x = x, z = z, r = r, dx = math.cos(a) * (across - r), dz = math.sin(a) * (across - r) }
end

-- From a point to the line between two others.
local function toLine(x: number, z: number, x0: number, z0: number, x1: number, z1: number): number
	local dx, dz = x1 - x0, z1 - z0
	local long = dx * dx + dz * dz
	local t = if long > 1e-9 then math.clamp(((x - x0) * dx + (z - z0) * dz) / long, 0, 1) else 0
	return math.sqrt((x - x0 - dx * t) ^ 2 + (z - z0 - dz * t) ^ 2)
end

-- Between two such lines, each given by its middle and half its length. 0 when they cross.
local function between(ax: number, az: number, adx: number, adz: number, bx: number, bz: number, bdx: number, bdz: number): number
	local cross = adx * bdz - adz * bdx
	if math.abs(cross) > 1e-9 then
		local gx, gz = bx - ax, bz - az
		if math.abs((gx * bdz - gz * bdx) / cross) <= 1 and math.abs((gx * adz - gz * adx) / cross) <= 1 then
			return 0
		end
	end
	return math.min(
		toLine(ax - adx, az - adz, bx - bdx, bz - bdz, bx + bdx, bz + bdz), toLine(ax + adx, az + adz, bx - bdx, bz - bdz, bx + bdx, bz + bdz),
		toLine(bx - bdx, bz - bdz, ax - adx, az - adz, ax + adx, az + adz), toLine(bx + bdx, bz + bdz, ax - adx, az - adz, ax + adx, az + adz))
end

-- Free space round a point, or round the line through it, and what limits it: Edge, Station, Plant or Creature. Negative when
-- inside something. A body fits when this is at least its `r`.
function PlacementRules.clearance(ground: Ground, x: number, z: number, others: { Circle }, lineX: number?, lineZ: number?): (number, string)
	local area = Layout.Area
	local lx, lz = lineX or 0, lineZ or 0
	local wide, deep = math.abs(lx), math.abs(lz)
	local free, why = math.min(x - area.x0 - wide, area.x1 - x - wide, z - area.z0 - deep, area.z1 - z - deep), "Edge"
	local function limit(space: number, reason: string)
		if space < free then
			free, why = space, reason
		end
	end
	for _, r in ground.rects do
		for step = if wide + deep > 0 then -1 else 0, if wide + deep > 0 then 1 else 0 do
			local px, pz = x + lx * step, z + lz * step
			local dx = math.max(r.x0 - px, 0, px - r.x1)
			local dz = math.max(r.z0 - pz, 0, pz - r.z1)
			limit(math.sqrt(dx * dx + dz * dz), "Station")
		end
	end
	for _, c in ground.plants do
		limit(toLine(c.x, c.z, x - lx, z - lz, x + lx, z + lz) - c.r, "Plant")
	end
	for _, c in others do
		limit(between(x, z, lx, lz, c.x, c.z, c.dx or 0, c.dz or 0) - c.r, "Creature")
	end
	return free, why
end

PlacementRules.Reasons = {
	Edge = "Too close to the edge of your reef",
	Station = "Keep the gate and the stations clear",
	Plant = "That spot is full of coral",
	Creature = "Too close to another creature",
	Outside = "Go to your own reef first",
	Far = "Swim closer to that spot",
	Water = "The giants here leave no open water for one this big. Store one of them first",
	Full = "Your reef is full. Store a creature first",
}

return PlacementRules
