--!strict
-- Finds clear water for a guardian. Movement is by sphere cast, so it can slide along rock but not enter
-- it. Around obstacles it follows a path over a coarse 3D grid whose cells are checked when first needed.
local GuardianNav = {}
GuardianNav.__index = GuardianNav

local CELL = 8
local MIN, MAX = Vector3.new(-140, 76, 538), Vector3.new(140, 156, 834)
local LIMIT = 3000 -- cells looked at before giving up
local SKIN = 0.3

type Fields = {
	radius: number,
	minZ: number,
	cast: RaycastParams,
	overlap: OverlapParams,
	free: { [number]: boolean },
	size: Vector3,
}
export type GuardianNav = typeof(setmetatable({} :: Fields, GuardianNav))

function GuardianNav.new(solids: { Instance }, radius: number, minZ: number): GuardianNav
	local cast = RaycastParams.new()
	cast.FilterType = Enum.RaycastFilterType.Include
	cast.FilterDescendantsInstances = solids
	cast.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = solids
	overlap.RespectCanCollide = true
	overlap.MaxParts = 1
	local span = (MAX - MIN) / CELL
	return setmetatable({
		radius = radius,
		minZ = minZ,
		cast = cast,
		overlap = overlap,
		free = {},
		size = Vector3.new(math.floor(span.X) + 1, math.floor(span.Y) + 1, math.floor(span.Z) + 1),
	} :: Fields, GuardianNav)
end

-- The nearest place its centre can be to reach `at`: off the sand and outside the sanctuary.
function GuardianNav.aim(self: GuardianNav, at: Vector3): Vector3
	local ground = workspace:Raycast(at + Vector3.yAxis * 2, Vector3.yAxis * -40, self.cast)
	local y = if ground then math.max(at.Y, ground.Position.Y + self.radius + 1) else at.Y
	return Vector3.new(at.X, y, math.max(at.Z, self.minZ))
end

-- True when it can swim straight there. `near` is how close counts as arriving.
function GuardianNav.isClear(self: GuardianNav, from: Vector3, to: Vector3, near: number): boolean
	local offset = to - from
	local distance = offset.Magnitude
	if distance <= near then
		return true
	end
	local hit = workspace:Spherecast(from, self.radius, offset, self.cast)
	return hit == nil or hit.Distance >= distance - near
end

-- Moves by `step`, sliding along anything solid. Returns the new centre.
function GuardianNav.move(self: GuardianNav, from: Vector3, step: Vector3): Vector3
	local at = from
	for _ = 1, 3 do
		local length = step.Magnitude
		if length < 0.001 then
			break
		end
		local unit = step / length
		local hit = workspace:Spherecast(at, self.radius, unit * (length + SKIN), self.cast)
		if not hit then
			at += step
			break
		end
		local travelled = math.max(0, hit.Distance - SKIN)
		at += unit * travelled
		local rest = step - unit * travelled
		step = rest - hit.Normal * math.min(0, rest:Dot(hit.Normal)) -- keep only the part along the surface
	end
	return Vector3.new(at.X, at.Y, math.max(at.Z, self.minZ))
end

local function key(self: GuardianNav, x: number, y: number, z: number): number
	return x + self.size.X * (y + self.size.Y * z)
end

local function position(x: number, y: number, z: number): Vector3
	return MIN + Vector3.new(x, y, z) * CELL
end

local function isFree(self: GuardianNav, x: number, y: number, z: number): boolean
	if x < 0 or y < 0 or z < 0 or x >= self.size.X or y >= self.size.Y or z >= self.size.Z then
		return false
	end
	local k = key(self, x, y, z)
	local known = self.free[k]
	if known == nil then
		known = #workspace:GetPartBoundsInRadius(position(x, y, z), self.radius, self.overlap) == 0
		self.free[k] = known
	end
	return known
end

local function nearestFree(self: GuardianNav, at: Vector3): (number?, number, number)
	local c = (at - MIN) / CELL
	local cx, cy, cz = math.round(c.X), math.round(c.Y), math.round(c.Z)
	local bestX: number?, bestY, bestZ, best = nil, 0, 0, math.huge
	for x = cx - 3, cx + 3 do
		for y = cy - 3, cy + 3 do
			for z = cz - 3, cz + 3 do
				local away = (position(x, y, z) - at).Magnitude
				if away < best and isFree(self, x, y, z) then
					bestX, bestY, bestZ, best = x, y, z, away
				end
			end
		end
	end
	return bestX, bestY, bestZ
end

local NEIGHBOURS: { { number } } = {}
for x = -1, 1 do
	for y = -1, 1 do
		for z = -1, 1 do
			if x ~= 0 or y ~= 0 or z ~= 0 then
				table.insert(NEIGHBOURS, { x, y, z, math.sqrt(x * x + y * y + z * z) })
			end
		end
	end
end

type Node = { x: number, y: number, z: number, g: number, f: number, from: Node?, closed: boolean }

local function push(heap: { Node }, node: Node)
	table.insert(heap, node)
	local i = #heap
	while i > 1 do
		local parent = i // 2
		if heap[parent].f <= node.f then
			break
		end
		heap[i], heap[parent] = heap[parent], node
		i = parent
	end
end

local function pop(heap: { Node }): Node
	local top = heap[1]
	local last = table.remove(heap) :: Node
	local count = #heap
	if count > 0 then
		local i = 1
		while true do
			local child = i * 2
			if child > count then
				break
			end
			if child < count and heap[child + 1].f < heap[child].f then
				child += 1
			end
			if heap[child].f >= last.f then
				break
			end
			heap[i] = heap[child]
			i = child
		end
		heap[i] = last
	end
	return top
end

-- Waypoints from one place to another, or nil if there is no way through.
function GuardianNav.findPath(self: GuardianNav, from: Vector3, to: Vector3): { Vector3 }?
	local sx, sy, sz = nearestFree(self, from)
	local tx, ty, tz = nearestFree(self, to)
	if not sx or not tx then
		return nil
	end
	local function guess(x: number, y: number, z: number): number
		return 1.3 * math.sqrt((x - tx) ^ 2 + (y - ty) ^ 2 + (z - tz) ^ 2) -- over 1 favours a quick answer to the shortest
	end
	local nodes: { [number]: Node } = {}
	local first: Node = { x = sx, y = sy, z = sz, g = 0, f = guess(sx, sy, sz), from = nil, closed = false }
	nodes[key(self, sx, sy, sz)] = first
	local heap = { first }
	local looked = 0
	while #heap > 0 and looked < LIMIT do
		local node = pop(heap)
		if node.closed then
			continue
		end
		node.closed = true
		looked += 1
		if node.x == tx and node.y == ty and node.z == tz then
			local path = {}
			local step: Node? = node
			while step do
				table.insert(path, 1, position(step.x, step.y, step.z))
				step = step.from
			end
			return path
		end
		for _, n in NEIGHBOURS do
			local x, y, z = node.x + n[1], node.y + n[2], node.z + n[3]
			if isFree(self, x, y, z) then
				local k = key(self, x, y, z)
				local g = node.g + n[4]
				local seen = nodes[k]
				if not seen or (not seen.closed and g < seen.g) then
					local new: Node = { x = x, y = y, z = z, g = g, f = g + guess(x, y, z), from = node, closed = false }
					nodes[k] = new
					push(heap, new)
				end
			end
		end
	end
	return nil
end

return GuardianNav
