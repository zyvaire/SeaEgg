--!strict
-- The shape of an egg, and where on it a given body holds it. Pure maths: no state of the game is changed.
-- Spaces: "torso" is the UpperTorso's, with +Y toward the head and -Z out of the chest.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemModels = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("ItemModels"))
local ArmSolve = require(script.Parent:WaitForChild("ArmSolve"))

-- Distance from the middle to the shell, from the tip down to the base, per stud of height. One list for each bearing
-- around the egg, since the shells are ribbed.
type Profile = { { number } }
export type Grip = {
	centre: Vector3, -- the egg's middle, torso space
	palm: Vector3, -- from the middle toward the right palm; the left one mirrors it
	cost: number,
}
export type Body = { right: ArmSolve.Arm, torso: Vector3, head: Vector3, skull: number, key: string }

local EggMotion = {}
local STEPS = 24
local SIDES = 24
local profiles: { [string]: Profile } = {}
local grips: { [string]: Grip } = {}

function EggMotion.ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Seconds from the hands to the sand and at rest there. Heavier eggs are put down more slowly. Never over 0.42, so
-- that the hatch keeps its place in the server's 0.9 s.
function EggMotion.duration(distance: number, height: number, near: boolean): number
	if near then
		return math.min(0.42, 0.37 + (height - 2.1) * 0.03)
	end
	return math.clamp(0.28 + distance * 0.009 + (height - 2.1) * 0.03, 0.22, 0.42)
end

-- Measured from the real mesh once per kind, so palms meet the shell that is drawn.
local function profileOf(kind: string): Profile
	local known = profiles[kind]
	if known then
		return known
	end
	local egg = ItemModels.egg(kind, "Normal")
	local body = egg.PrimaryPart :: BasePart
	local height, wide = body.Size.Y, (body.Size.X + body.Size.Z) / 4
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { body }
	local mesh = body:IsA("MeshPart")
	if mesh then
		body.CFrame = CFrame.new(0, 4000, 0)
		body.CanQuery = true
		egg.Parent = workspace
	end
	local list: Profile = {}
	for side = 1, SIDES do
		local bearing = (side - 1) / SIDES * math.pi * 2
		list[side] = {}
		for i = 0, STEPS do
			local angle = i / STEPS * math.pi
			local flat = math.sin(angle)
			local way = Vector3.new(flat * math.cos(bearing), math.cos(angle), flat * math.sin(bearing))
			local hit = if mesh then workspace:Raycast(body.Position + way * height, -way * height, params) else nil
			local round = 1 / math.sqrt((flat / wide) ^ 2 + (way.Y / (height / 2)) ^ 2)
			list[side][i + 1] = (if hit then (hit.Position - body.Position).Magnitude else round) / height
		end
	end
	egg:Destroy()
	profiles[kind] = list
	return list
end

local function along(profile: { number }, angle: number): (number, number)
	local x = math.clamp(angle / math.pi * STEPS, 0, STEPS - 0.001)
	local i = math.floor(x)
	local from, to = profile[i + 1], profile[i + 2]
	-- A wide slope: the mesh is faceted, and a hand rests across several facets.
	local before, after = profile[math.max(1, i)], profile[math.min(STEPS + 1, i + 3)]
	local span = (math.min(STEPS + 1, i + 3) - math.max(1, i)) * math.pi / STEPS
	return from + (to - from) * (x - i), (after - before) / span
end

-- `toward` is any direction from the middle, in the egg's own space.
local function radius(kind: string, toward: Vector3, angle: number): (number, number)
	local shape = profileOf(kind)
	local at = (math.atan2(toward.Z, toward.X) / (math.pi * 2) % 1) * SIDES
	local i = math.floor(at)
	local from, slopeFrom = along(shape[i % SIDES + 1], angle)
	local to, slopeTo = along(shape[(i + 1) % SIDES + 1], angle)
	return from + (to - from) * (at - i), slopeFrom + (slopeTo - slopeFrom) * (at - i)
end

-- The point where a line from the middle of the egg leaves the shell, and the way out of the shell there.
function EggMotion.surface(kind: string, egg: CFrame, height: number, way: Vector3): (Vector3, Vector3)
	local d = egg:VectorToObjectSpace(way.Unit)
	local angle = math.acos(math.clamp(d.Y, -1, 1))
	local flat = Vector3.new(d.X, 0, d.Z)
	local side = if flat.Magnitude > 1e-4 then flat.Unit else Vector3.xAxis
	local r, slope = radius(kind, d, angle)
	local down = side * math.cos(angle) - Vector3.yAxis * math.sin(angle)
	return egg:PointToWorldSpace(d * r * height), egg:VectorToWorldSpace((d * r - down * slope).Unit)
end

-- How far a point is outside the shell; negative inside.
function EggMotion.outside(kind: string, egg: CFrame, height: number, point: Vector3): number
	local p = egg:PointToObjectSpace(point)
	local size = p.Magnitude
	if size < 1e-3 then
		return -height / 2
	end
	return size - radius(kind, p, math.acos(math.clamp(p.Y / size, -1, 1))) * height
end

local function way(low: number, back: number): Vector3
	return Vector3.new(math.cos(low) * math.cos(back), -math.sin(low), math.cos(low) * math.sin(back))
end

-- Finds the most comfortable hold: both palms on the shell, bent elbows, straight wrists, and nothing pressed into
-- the chest, chin or arms. `turn` is the egg's rotation in torso space; `floor` keeps the diver off the sand.
function EggMotion.fit(body: Body, kind: string, height: number, turn: CFrame, name: string, floor: boolean): Grip
	local key = `{body.key}|{kind}|{name}|{math.floor(height * 20 + 0.5)}`
	local known = grips[key]
	if known then
		return known
	end
	local arm = body.right
	local torso = body.torso
	local wide = height * 0.39
	local up = turn:VectorToWorldSpace(Vector3.yAxis) -- the way to the surface, when the egg stands upright
	local solid: { Vector3 } = {}
	for x = 0, 1 do
		for y = -1, 2 do
			table.insert(solid, Vector3.new(x * torso.X * 0.45, y / 2 * torso.Y / 2, -torso.Z / 2))
		end
		table.insert(solid, Vector3.new(x * torso.X * 0.45, torso.Y / 2, 0))
	end
	local function cost(v: { number }): number
		local egg = CFrame.new(0, v[1], v[2]) * turn
		local low, back = math.clamp(v[3], 0, 1.4), math.clamp(v[4], -1.2, 1.2)
		local aim = way(low, back)
		local point, normal = EggMotion.surface(kind, egg, height, aim)
		local pose = ArmSolve.solve(arm, point, normal)
		local stretch = (pose.wristAt - arm.a.Position).Magnitude / arm.reach
		local total = 60 * pose.short ^ 2 + 40 * math.max(0, stretch - 0.9) ^ 2 + 1.5 * (stretch - 0.76) ^ 2
		total += 0.25 * pose.bend ^ 2 + 4 * math.max(0, pose.bend - 0.75) ^ 2
		for _, spot in solid do
			total += 40 * math.max(0, 0.07 - EggMotion.outside(kind, egg, height, spot)) ^ 2
		end
		total += 40 * math.max(0, body.skull + 0.25 - EggMotion.outside(kind, egg, height, body.head)) ^ 2
		for i = 0, 3 do
			local along = pose.elbowAt:Lerp(pose.wristAt, i / 4)
			total += 9 * math.max(0, arm.thick - EggMotion.outside(kind, egg, height, along)) ^ 2
		end
		total += 9 * math.max(0, arm.thick - EggMotion.outside(kind, egg, height, arm.a.Position:Lerp(pose.elbowAt, 0.6))) ^ 2
		total += 5 * math.max(0, torso.X / 2 + arm.thick * 0.8 - pose.elbowAt.X) ^ 2
		-- Hands stay apart, below the widest part.
		total += 8 * math.max(0, arm.thick * 1.05 - point.X) ^ 2 + 0.2 * (low - 0.55) ^ 2 + 0.12 * (back + 0.1) ^ 2
		total += 0.03 * (v[1] ^ 2 + v[2] ^ 2)
		if not floor then
			total += 1.2 * (v[1] - 1.7 - height * 0.25) ^ 2 -- ahead of the head, where it shows past the diver's back
		end
		if floor then
			-- The chest and the elbows stay above the sand the egg stands on.
			local ground = egg.Position - up * height / 2
			total += 12 * math.max(0, 1 - (-ground):Dot(up)) ^ 2 + 12 * math.max(0, 0.45 - (pose.elbowAt - ground):Dot(up)) ^ 2
			total += 12 * math.max(0, 0.45 - (pose.wristAt - ground):Dot(up)) ^ 2
		end
		return total
	end
	local best, bestCost: number = {}, math.huge
	for _, first in { { 1.5, -wide - 0.5, 0.5, 0 }, { 1.4 + wide, -0.8, 0.8, 0.2 }, { 0.9 + wide, -wide, 0.9, 0.6 } } do
		local v = table.clone(first)
		local now = cost(v)
		local step = 0.3
		while step > 0.006 do
			local better = false
			for i = 1, 4 do
				for _, sign in { 1, -1 } do
					local old = v[i]
					v[i] = old + sign * step
					local try = cost(v)
					if try < now - 1e-6 then
						now, better = try, true
						break
					end
					v[i] = old
				end
			end
			if not better then
				step /= 2
			end
		end
		if now < bestCost then
			best, bestCost = v, now
		end
	end
	local grip: Grip = {
		centre = Vector3.new(0, best[1], best[2]),
		palm = way(math.clamp(best[3], 0, 1.4), math.clamp(best[4], -1.2, 1.2)),
		cost = bestCost,
	}
	grips[key] = grip
	return grip
end

return EggMotion
