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

-- Two columns leave an 18-stud swim path from the gate, and a 13-stud path across to the clam and trainer.
-- Add entries here to give bases more creatures.
local creatures: { Spot } = {}
for _, depth in { 22, 54, 86 } do
	for _, x in { -34, 34 } do
		table.insert(creatures, { at = Vector3.new(x, 0, depth), yaw = if x < 0 then 210 else 150, reach = 20 })
	end
end

return table.freeze({
	Stations = stations,
	Creatures = creatures,
	CreatureRadius = 16, -- free space around each creature position
	Marker = Vector3.new(0, 32, 60), -- the owner's floating marker
})
