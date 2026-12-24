--!strict
-- Where giant creatures swim. Each has one closed loop inside its owner's fence, sized so that its whole body fits, and a
-- berth: a layer of water and a starting place on the loop. Everything follows from the berth and the server's clock, so
-- every player sees the same thing and nothing is sent. The server and the placement preview use the same rules here.
-- Positions are in the space of a plot's Origin: x to the right on entering, y up, -z into the base.
local ExoticConfig = require(script.Parent.ExoticConfig)

export type Berth = number -- (layer - 1) * Phases + place, from 0
export type Path = (along: number) -> (CFrame, number) -- where that point of the route is, and its bend in radians a stud
export type Plan = {
	studs: number, side: number, -- room it needs to each side
	swing: number, -- how far to each side of the middle its route goes
	round: number, -- length of its loop; 0 when it hovers
	shape: { Vector3 }, -- x, z and heading at equal steps along a loop one stud long
	climb: number, middle: number, -- rise and fall; how far its middle is above the middle of a layer
	speed: number, -- studs a second
	chain: { number }, -- points along the body, for keeping apart
}
export type Swimmer = { species: string, size: string, berth: Berth }

local Route = {}
local TAU = 2 * math.pi
local STEPS = 180
local Water, Layers, Phases = ExoticConfig.Water, ExoticConfig.Layers, ExoticConfig.Phases
local MIDDLE = (Water.front + Water.back) / 2

-- A closed line whose bend swells and eases like a pendulum's, `long` times as long as it is wide.
local function shape(long: number): ({ Vector3 }, number, number)
	local best: { Vector3 }, wide, deep = {}, 1, 1
	local low, high = 0, 0.85
	for _ = 1, 14 do
		local bend = (low + high) / 2
		local points = {}
		local x, z, x0, x1, z0, z1 = 0, 0, 0, 0, 0, 0
		for i = 0, STEPS do
			local u = i / STEPS
			points[i] = Vector3.new(x, z, TAU * u - bend / 2 * math.sin(2 * TAU * u))
			x0, x1, z0, z1 = math.min(x0, x), math.max(x1, x), math.min(z0, z), math.max(z1, z)
			local m = (i + 0.5) / STEPS
			local heading = TAU * m - bend / 2 * math.sin(2 * TAU * m)
			x += math.sin(heading) / STEPS
			z += math.cos(heading) / STEPS
		end
		local across, along = Vector3.new((x0 + x1) / 2, (z0 + z1) / 2, 0), 0
		for i = 0, STEPS do
			points[i] -= across
		end
		wide, deep = x1 - x0, z1 - z0
		best = points
		along = deep / wide
		if along < long then
			low = bend
		else
			high = bend
		end
	end
	return best, wide, deep
end

local plans: { [string]: Plan } = {}
function Route.plan(species: string, size: string): Plan
	local key = species .. size
	local ready = plans[key]
	if ready then
		return ready
	end
	local kind = ExoticConfig.Kinds[species]
	local studs = kind.studs[size]
	local side = math.min(studs * kind.across, kind.most or math.huge)
	local bends = kind.bends or { side / studs, side / studs }
	local a, b = Water.side - studs * bends[1], (Water.back - Water.front) / 2 - studs * bends[2]
	local tall = Layers[1].high - Layers[1].low
	-- Keep smaller animals close to the seabed rather than at mid-height.
	local climb = math.clamp((tall - studs * (kind.up + kind.down)) / 2, 0, ExoticConfig.Climb)
	local plan: Plan = {
		studs = studs, side = side, swing = 0, round = 0, shape = {}, speed = 1, chain = { 0 },
		climb = climb,
		middle = studs * kind.down + climb - tall / 2,
	}
	if a >= ExoticConfig.HoverUnder then
		local points, wide, deep = shape(b / a)
		plan.shape = points
		plan.round = math.min(2 * a / wide, 2 * b / deep)
		plan.speed = plan.round / ExoticConfig.Lap
		plan.swing = a
	end
	if kind.body == "Long" then
		plan.chain = {}
		for i = 0, 6 do
			table.insert(plan.chain, studs * (-kind.ahead + side / studs + i / 6 * (kind.ahead + kind.behind - 2 * side / studs)))
		end
	end
	plans[key] = plan
	return plan
end

function Route.path(plan: Plan, berth: Berth): Path
	local layer = Layers[berth // Phases + 1]
	local hand = if berth < Phases then 1 else -1 -- the upper layer goes round the other way
	local height = (layer.low + layer.high) / 2 + plan.middle
	if plan.round == 0 then
		-- No room to swim round: it keeps its place, facing the gate, drifting and looking about. `along` is seconds.
		local studs = plan.studs
		local slow = math.sqrt(30 / studs)
		return function(t)
			local s = 0.16 * slow
			local yaw = 0.3 * (0.75 * math.sin(t * s * 2) + 0.25 * math.sin(t * s * 4.6 + 1))
			local bend = 0.3 * s * (1.5 * math.cos(t * s * 2) + 1.15 * math.cos(t * s * 4.6 + 1))
			local rise = math.min(plan.climb, 0.05 * studs) * math.sin(t * s * 0.9)
			return CFrame.new(0.015 * studs * math.sin(t * s * 1.3), height + rise, -MIDDLE + 0.04 * studs * math.sin(t * s * 1.7 + 2)) * CFrame.Angles(0, math.pi + yaw, 0), bend * 2.5
		end
	end
	local round, points = plan.round, plan.shape
	local lift = math.atan(plan.climb * TAU / round)
	return function(along)
		local u = (along / round) % 1
		local k = u * STEPS
		local i = math.min(math.floor(k), STEPS - 1)
		local from, to = points[i], points[i + 1]
		local now = from:Lerp(to, k - i)
		local wave = TAU * u + 0.6
		return CFrame.new(now.X * round * hand, height + plan.climb * math.sin(wave), -MIDDLE - now.Y * round)
			* CFrame.Angles(0, -now.Z * hand, 0)
			* CFrame.Angles(lift * math.cos(wave), 0, 0),
			-(to.Z - from.Z) * STEPS / round * hand
	end
end

-- How far along its path it is at this moment of the server's clock.
function Route.along(plan: Plan, berth: Berth, t: number): number
	if plan.round == 0 then
		return t
	end
	return (t / ExoticConfig.Lap + berth % Phases / Phases) % 1 * plan.round
end

------------------------------------------------------------------ keeping apart
-- The least water between two bodies in one layer during a whole lap, as they are both swept round.
local function between(a: Plan, atA: Path, berthA: Berth, b: Plan, atB: Path, berthB: Berth): number
	local least = math.huge
	local when = if a.round == 0 and b.round == 0 then 1 else 24
	for k = 0, when - 1 do
		local t = k / 24 * ExoticConfig.Lap
		local sa, sb = Route.along(a, berthA, t), Route.along(b, berthB, t)
		local there = {}
		for i, behind in b.chain do
			there[i] = atB(sb - behind).Position
		end
		for _, behind in a.chain do
			local p = atA(sa - behind).Position
			for _, q in there do
				local gap = math.sqrt((p.X - q.X) ^ 2 + (p.Z - q.Z) ^ 2)
				least = math.min(least, gap)
			end
		end
	end
	return least - a.side - b.side
end

-- The same for two berths, remembered. Two that both swim round keep their distance on the lap, so only that counts.
local known: { [Plan]: { [Plan]: { [number]: number } } } = {}
local function room(a: Plan, berthA: Berth, b: Plan, berthB: Berth): number
	if berthA // Phases ~= berthB // Phases then
		return math.huge -- different layers
	end
	local pairOf = known[a] or {}
	known[a] = pairOf
	local gaps = pairOf[b] or {}
	pairOf[b] = gaps
	local key = if a.round > 0 and b.round > 0 then (berthB - berthA) % Phases else Phases + berthA * 100 + berthB
	local gap = gaps[key]
	if not gap then
		gap = between(a, Route.path(a, berthA), berthA, b, Route.path(b, berthB), berthB)
		gaps[key] = gap
	end
	return gap
end

-- Whether a berth is a real one for this giant and keeps it clear of `others`.
function Route.fits(species: string, size: string, berth: unknown, others: { Swimmer }): boolean
	if type(berth) ~= "number" or berth % 1 ~= 0 or berth < 0 or berth >= #Layers * Phases then
		return false
	end
	local plan = Route.plan(species, size)
	if plan.round == 0 and berth % Phases ~= 0 then
		return false
	end
	for _, other in others do
		if room(plan, berth, Route.plan(other.species, other.size), other.berth) <= ExoticConfig.Gap then
			return false
		end
	end
	return true
end

-- The best free berth among `others`, or nil when there is no open water left for one this big.
-- The lower reef first; the upper only when no safe place is left there.
function Route.find(species: string, size: string, others: { Swimmer }): Berth?
	local plan = Route.plan(species, size)
	for layer = 0, #Layers - 1 do
		local best: Berth?, most = nil, ExoticConfig.Gap
		local empty = true
		for _, other in others do
			empty = empty and other.berth // Phases ~= layer
		end
		if empty then
			return layer * Phases
		end
		for phase = 0, if plan.round == 0 then 0 else Phases - 1 do
			local berth = layer * Phases + phase
			local least = math.huge
			for _, other in others do
				least = math.min(least, room(plan, berth, Route.plan(other.species, other.size), other.berth))
				if least < most then
					break
				end
			end
			if least > most then
				best, most = berth, least
			end
		end
		if best then
			return best
		end
	end
	return nil
end

export type Guest = { id: string, species: string, size: string, lane: number? }

-- Berths for all of `rest` beside those already `taken`, or nil when there is no such arrangement. Looks through every
-- one that could differ, always settling the giant with the fewest choices left.
local LOOKS = 3000 -- a full reef takes tens; this only keeps a join from ever waiting long
local function arrange(rest: { Guest }, taken: { Swimmer }): { [string]: Berth }?
	local given: { [string]: Berth } = {}
	local looks = 0
	local function settle(left: { Guest }): boolean
		if #left == 0 then
			return true
		end
		local pick, options: { Berth } = 0, {}
		for i, one in left do
			local open = {}
			for layer = 0, #Layers - 1 do
				local empty = true
				for _, other in taken do
					empty = empty and other.berth // Phases ~= layer
				end
				for phase = 0, if empty then 0 else Phases - 1 do -- alone in a layer, every place is the same
					local berth = layer * Phases + phase
					if Route.fits(one.species, one.size, berth, taken) then
						table.insert(open, berth)
					end
				end
			end
			if #open == 0 then
				return false
			elseif pick == 0 or #open < #options then
				pick, options = i, open
			end
		end
		local one = left[pick]
		local after = table.clone(left)
		table.remove(after, pick)
		for _, berth in options do
			looks += 1
			if looks > LOOKS then
				return false
			end
			given[one.id] = berth
			table.insert(taken, { species = one.species, size = one.size, berth = berth })
			if settle(after) then
				return true
			end
			table.remove(taken)
		end
		given[one.id] = nil
		return false
	end
	return if settle(rest) then given else nil
end

-- Berths for everyone in a reef at once. Whoever has a lane from last time keeps it. The others, from saves made before
-- lanes were kept or whose lane no longer fits, are given one beside them; if that cannot be done, all move over. An entry
-- stays nil only when no arrangement at all holds everyone.
function Route.assign(list: { Guest }): { [string]: Berth }
	local given: { [string]: Berth }, taken: { Swimmer }, rest: { Guest } = {}, {}, {}
	for _, one in list do
		if one.lane and Route.fits(one.species, one.size, one.lane, taken) then
			given[one.id] = one.lane
			table.insert(taken, { species = one.species, size = one.size, berth = one.lane })
		else
			table.insert(rest, one)
		end
	end
	if #rest == 0 then
		return given
	end
	table.sort(rest, function(a, b)
		local x, y = Route.plan(a.species, a.size).studs, Route.plan(b.species, b.size).studs
		return if x == y then a.id < b.id else x > y
	end)
	-- The usual way first, one by one and the biggest first: it leaves the most water between them.
	local kept, held = table.clone(given), table.clone(taken)
	local missing = false
	for _, one in rest do
		local berth = Route.find(one.species, one.size, taken)
		if berth then
			given[one.id] = berth
			table.insert(taken, { species = one.species, size = one.size, berth = berth })
		else
			missing = true
		end
	end
	if not missing then
		return given
	end
	local beside = arrange(rest, held)
	if beside then
		for id, berth in beside do
			kept[id] = berth
		end
		return kept
	end
	return arrange(list, {}) or given
end

return Route
