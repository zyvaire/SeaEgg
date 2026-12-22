--!strict
-- Where things go inside every base. BuildSanctuary turns this into attachments named
-- <Station>Anchor and CreatureAnchor<n> on each plot's Origin. Rebuild the sanctuary after editing.
-- Studs from the gate centre on the sand: x to the right when entering, y up, z into the base.
-- Yaw is in degrees: 0 faces into the base, 180 faces the gate.
export type Spot = { at: Vector3, yaw: number, reach: number }

-- reach = how close, measured flat, a player must be to use the station.
local stations: { [string]: Spot } = {
	Gate = { at = Vector3.new(0, 0, 0), yaw = 180, reach = 12 },
	Sign = { at = Vector3.new(-14.6, 0, -1.5), yaw = 180, reach = 12 },
	Upgrade = { at = Vector3.new(-25, 0, -4.6), yaw = 180, reach = 10 },
	Delivery = { at = Vector3.new(0, 0, 10), yaw = 0, reach = 12 }, -- just inside the gate, on the way home
	Income = { at = Vector3.new(13, 0, 10), yaw = 180, reach = 8 },
	Spawn = { at = Vector3.new(0, 6, 26), yaw = 0, reach = 12 },
	Incubator = { at = Vector3.new(-37, 0, 124), yaw = 180, reach = 18 },
	Trainer = { at = Vector3.new(34, 0, 126), yaw = 180, reach = 18 },
}

-- Six spaced positions for the space preview (BasePreview). Real creatures go anywhere PlacementRules allows.
local creatures: { Spot } = {}
for _, depth in { 22, 54, 86 } do
	for _, x in { -34, 34 } do
		table.insert(creatures, { at = Vector3.new(x, 0, depth), yaw = if x < 0 then 210 else 150, reach = 20 })
	end
end

return table.freeze({
	Stations = stations,
	Creatures = creatures,
	-- Placing eggs and creatures. Area is the sand inside the fence; Blocked keeps stations and paths clear.
	Area = { x0 = -54, x1 = 54, z0 = 2, z1 = 141 },
	Blocked = {
		{ x0 = -9, x1 = 9, z0 = 0, z1 = 15 }, -- the gate
		{ x0 = -4, x1 = 4, z0 = 22, z1 = 30 }, -- where the owner appears
		{ x0 = 9, x1 = 17, z0 = 6, z1 = 14 }, -- the income pad to come
		{ x0 = -50, x1 = -26, z0 = 112, z1 = 137 }, -- clam
		{ x0 = 20, x1 = 47, z0 = 117, z1 = 136 }, -- current trainer
	},
	Marker = Vector3.new(0, 32, 60), -- the owner's floating marker
})
