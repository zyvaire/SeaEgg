--!strict
-- Limits and timings for owning, placing and hatching. Distances are studs, times are seconds.
return table.freeze({
	InventorySlots = 40, -- eggs and creatures carried; placed creatures do not count
	HotbarSlots = 6,
	ActiveCreatures = 6, -- creatures living in one base. ReefCapacity holds the larger number on trial

	PlaceReach = 70, -- from the diver to the spot
	PickUpReach = 16,
	ReachSlack = 6, -- allowed on top for network delay
	ActionGap = 0.15, -- fastest a player can place or pick up

	HatchTime = 0.9, -- egg touches the sand to creature in the hotbar
	-- A hatch at least this unlikely (species x size x mutation) is announced to the server.
	AnnounceChance = 0.002,
})
