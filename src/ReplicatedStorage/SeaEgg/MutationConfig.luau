--!strict
-- Mutations, rolled once by the server when an egg hatches. Species, size and weight never change.
-- `body` tints a creature through the palette overlay in SeaEgg.Models.Mutations, which leaves the face alone.
export type Mutation = {
	id: string,
	chance: number, -- percent
	income: number,
	colour: Color3, -- labels, bursts and sparkles
	body: Color3?, -- nil keeps the creature's own colours
	cycle: boolean?, -- the client moves the body through the rainbow
	sparkles: number, -- particles per second on a living creature
	fanfare: number, -- 0 none, 1 small, 2 big, 3 biggest
}

local mutations: { Mutation } = {
	{ id = "Normal", chance = 80, income = 1, colour = Color3.fromRGB(255, 244, 222), sparkles = 0, fanfare = 0 },
	{ id = "Silver", chance = 10, income = 1.5, colour = Color3.fromRGB(206, 220, 234), body = Color3.fromRGB(188, 200, 216), sparkles = 1, fanfare = 1 },
	{ id = "Golden", chance = 6, income = 2.5, colour = Color3.fromRGB(255, 205, 70), body = Color3.fromRGB(255, 140, 0), sparkles = 1.6, fanfare = 1 },
	{ id = "Diamond", chance = 3, income = 5, colour = Color3.fromRGB(130, 236, 255), body = Color3.fromRGB(96, 214, 255), sparkles = 2.5, fanfare = 2 },
	{ id = "Rainbow", chance = 0.9, income = 10, colour = Color3.fromRGB(255, 150, 226), body = Color3.fromRGB(255, 128, 220), cycle = true, sparkles = 3, fanfare = 3 },
	{ id = "Abyssal", chance = 0.1, income = 25, colour = Color3.fromRGB(178, 108, 255), body = Color3.fromRGB(46, 20, 84), sparkles = 3, fanfare = 3 },
}

local byId: { [string]: Mutation } = {}
for _, mutation in mutations do
	byId[mutation.id] = mutation
end

return table.freeze({ List = mutations, ById = byId })
