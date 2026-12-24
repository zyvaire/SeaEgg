--!strict
-- Where eggs and creatures may go inside a base. The preview and the server both use this, so a green ring
-- means the server will agree. Positions are x to the right of the gate and z into the base.
local Layout = require(script.Parent.BaseLayout)

export type Rect = { x0: number, x1: number, z0: number, z1: number }
export type Circle = { x: number, z: number, r: number }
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

-- Free space round a point, and what limits it: Edge, Station, Plant or Creature. Negative when inside something.
function PlacementRules.clearance(ground: Ground, x: number, z: number, others: { Circle }): (number, string)
	local area = Layout.Area
	local free, why = math.min(x - area.x0, area.x1 - x, z - area.z0, area.z1 - z), "Edge"
	local function limit(space: number, reason: string)
		if space < free then
			free, why = space, reason
		end
	end
	for _, r in ground.rects do
		local dx = math.max(r.x0 - x, 0, x - r.x1)
		local dz = math.max(r.z0 - z, 0, z - r.z1)
		limit(math.sqrt(dx * dx + dz * dz), "Station")
	end
	for _, c in ground.plants do
		limit(math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.r, "Plant")
	end
	for _, c in others do
		limit(math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.r, "Creature")
	end
	return free, why
end

PlacementRules.Reasons = {
	Edge = "Too close to the edge of your reef",
	Station = "Something else goes there",
	Plant = "That spot is full of coral",
	Creature = "Too close to another creature",
	Outside = "Go to your own reef first",
	Far = "Swim closer to that spot",
	Water = "No open water left for one this big. Pick up another giant first",
	Full = "Your reef is full. Pick up a creature first",
}

return PlacementRules
