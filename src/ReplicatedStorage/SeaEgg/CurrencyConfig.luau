--!strict
-- Tuning for Shells: how close counts as collecting, and what counts as a large collection.
-- What each creature earns comes from CreatureConfig, SizeConfig and MutationConfig, never from here.
return table.freeze({
	-- Whole numbers stay exact in a double up to 2^53. A wallet stops here rather than lose single Shells. When the
	-- game needs more, EconomyService is the only place that stores a balance, so only it has to change.
	MaxBalance = 9_000_000_000_000_000,

	-- The collection space is an upright cylinder round the spot a creature was placed on, not round its swimming body.
	Margin = 10, -- studs beyond the creature's own radius: early enough that it is still in view ahead of the diver
	Below = 8, -- studs under the sand level still counted, for divers hugging the ground
	Above = 24, -- studs over the sand
	LeaveBy = 4, -- farther out than this again before the next visit counts
	CheckEvery = 0.1, -- seconds between the server's looks at where owners are

	-- Presentation only. A pile worth this many seconds of the creature's income gets the bigger show.
	LargeAfter = 90,
})
