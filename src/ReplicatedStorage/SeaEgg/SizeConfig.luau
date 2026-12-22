--!strict
-- Size categories, rolled once when a wild egg appears. The creature keeps the egg's size and weight.
export type Size = {
	id: string,
	chance: number, -- percent
	scale: number, -- how large the egg and the creature look
	income: number,
	penalty: number, -- share of swim speed lost while carrying the egg
	weightFrom: number, -- times the species' weight; the ranges never overlap
	weightTo: number,
	carryHeight: number, -- studs. Milder than `scale`, so a carried egg never blocks the view
}

local sizes: { Size } = {
	{ id = "Small", chance = 25, scale = 0.8, income = 0.8, penalty = 0.05, weightFrom = 0.6, weightTo = 0.85, carryHeight = 2.1 },
	{ id = "Normal", chance = 50, scale = 1, income = 1, penalty = 0.15, weightFrom = 0.9, weightTo = 1.2, carryHeight = 2.5 },
	{ id = "Large", chance = 18, scale = 1.3, income = 1.5, penalty = 0.2, weightFrom = 1.5, weightTo = 2.1, carryHeight = 2.9 },
	{ id = "Huge", chance = 6, scale = 1.7, income = 3, penalty = 0.25, weightFrom = 3.5, weightTo = 4.8, carryHeight = 3.4 },
	{ id = "Titanic", chance = 1, scale = 2.3, income = 6, penalty = 0.3, weightFrom = 9, weightTo = 12, carryHeight = 4 },
}

local byId: { [string]: Size } = {}
for _, size in sizes do
	byId[size.id] = size
end

return table.freeze({ List = sizes, ById = byId })
