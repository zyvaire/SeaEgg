--!strict
-- How much of each creature is drawn from how far. Only this client's picture: what a creature is, earns and belongs to never
-- depends on it. CreatureView and ExoticView ask here.
--   1 Near      everything
--   2 Medium    moves every other frame, half the sparkles, no bubbles
--   3 Far       moves every fourth frame, no particles, no shadow
--   4 Very far  not drawn and not moved
-- The simpler shapes Roblox makes by itself do not exist for these models: each costs all its triangles at any distance. So
-- a crowd is kept in hand by number: past `safe` studs only the `fish` and `giants` that look largest from here are drawn, and
-- the others fade away. Nothing within `safe` is ever left out.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local GraphicsLevel = require(shared:WaitForChild("GraphicsLevel"))

export type Level = {
	near: number, medium: number, -- studs up to which a creature is Near, and Medium
	safe: number,
	sizes: number, -- a reef creature is Very far at this many times its own length
	giantSizes: number, -- the same for a giant
	horizon: number, -- nothing is drawn past this many studs. From there the trees of the route hide home anyway
	fish: number, giants: number, -- most in sight past `safe`
}

local LEVELS: { [string]: Level } = {
	Low = { near = 70, medium = 120, safe = 80, sizes = 34, giantSizes = 9, horizon = 270, fish = 14, giants = 5 },
	Medium = { near = 95, medium = 170, safe = 110, sizes = 46, giantSizes = 11, horizon = 290, fish = 24, giants = 7 },
	High = { near = 110, medium = 200, safe = 130, sizes = 72, giantSizes = 12, horizon = 480, fish = 36, giants = 9 },
	Ultra = { near = 150, medium = 280, safe = 180, sizes = 110, giantSizes = 18, horizon = 900, fish = 90, giants = 18 },
}
local SLACK = 1.08 -- a creature goes this much later than it comes, so nothing flickers at an edge
local DISTANT = 250 -- studs; of the giants in sight past this only half as many are drawn: they are small there, but cost the same
local LEAST = 300 -- a giant is a landmark: its size alone never makes it Very far before this many studs
local OWN = 0.6 -- the player's own count as this much closer when there are too many

local CreatureDetail = {}

function CreatureDetail.level(): Level
	return LEVELS[GraphicsLevel.current()]
end

-- Near, Medium or Far for something `away` studs from the camera that was `was` before.
function CreatureDetail.stage(level: Level, away: number, was: number): number
	if away < level.near * (if was == 1 then SLACK else 1) then
		return 1
	end
	return if away < level.medium * (if was <= 2 then SLACK else 1) then 2 else 3
end

export type Candidate = { away: number, long: number, giant: boolean, own: boolean, inView: boolean, drawn: boolean, rank: number }

-- Sets `drawn` for every one of `list`. Those out of sight cost nothing, so only distance counts for them; that way whatever the
-- camera turns to is there already.
function CreatureDetail.choose(level: Level, list: { Candidate })
	table.sort(list, function(a, b)
		return a.rank < b.rank
	end)
	local fish, giants, distant = level.fish, level.giants, level.giants // 2
	for _, one in list do
		local slack = if one.drawn then SLACK else 1
		local limit = if one.giant then math.max(LEAST, one.long * level.giantSizes) else math.max(level.safe, one.long * level.sizes)
		local drawn = one.away < math.min(limit, level.horizon) * slack
		if drawn and one.inView and one.away > level.safe * slack then
			if one.giant then
				local small = one.away > DISTANT * slack
				drawn = giants > 0 and (not small or distant > 0)
				if drawn then
					giants -= 1
					distant -= if small then 1 else 0
				end
			else
				drawn, fish = fish > 0, fish - 1
			end
		end
		one.drawn = drawn
	end
end

-- The smaller, the sooner it is chosen: the largest on the screen first. One already there keeps its place unless another is clearly
-- larger.
function CreatureDetail.rank(one: Candidate)
	one.rank = one.away / one.long * (if one.own then OWN else 1) / (if one.drawn then SLACK else 1)
end

-- Whether a ball at `at` can be in the picture, with some room to spare.
function CreatureDetail.inView(view: CFrame, edge: number, at: Vector3, radius: number): boolean
	local offset = view:PointToObjectSpace(at)
	local reach = radius + 8
	return offset.Z < reach and math.abs(offset.X) - reach * 1.5 < math.max(0, -offset.Z) * edge * 1.15
end

return CreatureDetail
