-- Development only: plays the economy thousands of times on paper, with the game's own tables, to choose upgrade prices.
-- THESE ARE NOT REAL PLAYERS. Every habit in PLAYERS is an assumption; see Docs/Economy/Balance-Simulation.md.
-- Run in EDIT from the command bar or Studio MCP: put it in ServerStorage as a ModuleScript and call the function it returns.
-- options.seeds: runs of each player. options.sell: pretend a full bag can be emptied, which the game cannot do yet.
-- options.nothing: nobody buys anything. The same options always give the same answer. It touches no data store.
local shared = game.ReplicatedStorage.SeaEgg
local Items, Eggs, Sizes, Mutations, Biomes = require(shared.Items), require(shared.EggConfig), require(shared.SizeConfig), require(shared.MutationConfig), require(shared.BiomeConfig)
local Swim, Reef, Upgrades = require(shared.SwimConfig), require(shared.ReefConfig), require(shared.UpgradeConfig)
local Creatures = require(shared.CreatureConfig)
local Data = require(game.ServerScriptService.SeaEgg.DataConfig)

-- Studs, measured along the route in the place. `free` is swum with empty hands or a safe egg, `loaded` with the guardian behind.
local HOME = 330 -- from the middle of an average reef to the safe line, for the four rows of reefs
local NESTS = {
	{ eggs = 3, free = 180, risk = 1 }, -- Ember Lion
	{ eggs = 5, free = 240, risk = 1.25 }, -- King Puffer
	{ eggs = 3, free = 310, risk = 1.7 }, -- Moon Manta
}

-- pace: share of full speed really kept. idle: seconds looking round between trips. fail: chance to lose the egg on the easiest
-- nest at first; it falls to `skilled` over the first 20 trips. nests: how far in they dare to go. choose: how many of the
-- eggs lying there they compare. play and rest: seconds in the game and away. gather: share of the reef they swim past.
local PLAYERS = {
	{ name = "Beginner", pace = 0.7, idle = 60, fail = 0.45, skilled = 0.25, nests = 1, choose = 1, play = 1800, rest = 86400, gather = 0.7, luck = 0 },
	{ name = "Casual collector", pace = 0.8, idle = 45, fail = 0.35, skilled = 0.18, nests = 2, choose = 2, play = 2700, rest = 82800, gather = 0.85, luck = 0 },
	{ name = "Efficient collector", pace = 0.95, idle = 15, fail = 0.25, skilled = 0.08, nests = 2, choose = 5, play = 7200, rest = 79200, gather = 1, luck = 0 },
	{ name = "Highly active collector", pace = 1, idle = 8, fail = 0.2, skilled = 0.06, nests = 3, choose = 5, play = 14400, rest = 72000, gather = 1, luck = 0 },
	{ name = "Lucky player", pace = 0.8, idle = 45, fail = 0.35, skilled = 0.18, nests = 2, choose = 2, play = 2700, rest = 82800, gather = 0.85, luck = 1 },
	{ name = "Unlucky player", pace = 0.8, idle = 45, fail = 0.35, skilled = 0.18, nests = 2, choose = 2, play = 2700, rest = 82800, gather = 0.85, luck = -1 },
	{ name = "Returning player", pace = 0.8, idle = 45, fail = 0.35, skilled = 0.18, nests = 2, choose = 2, play = 1200, rest = 259200, gather = 0.85, luck = 0 },
}
local MARKS = { 300, 900, 1800, 3600, 10800, 36000, 90000, 180000 } -- seconds of PLAY, not of days
local STEAL, HATCH, PLACE, BUY = 4, 6, 5, 8 -- seconds each takes: finding and holding, watching, putting down, visiting a station

local spawns, spawnTotal = {}, 0
for _, spawn in Biomes.Biomes.CoralReef.spawns do -- only what can really be found; the exotics are in no table
	if Eggs.Eggs[spawn.egg].finished then
		table.insert(spawns, { chance = spawn.chance, species = Eggs.Eggs[spawn.egg].species })
		spawnTotal += spawn.chance
	end
end
local function pick(random, list, total)
	local at = random:NextNumber() * total
	for _, entry in list do
		at -= entry.chance
		if at < 0 then
			return entry
		end
	end
	return list[#list]
end

local function run(who, seed, options)
	local random = Random.new(seed)
	-- A lucky player rolls everything twice and keeps the better one, an unlucky one the worse.
	local function roll(list, total, worth)
		local one = pick(random, list, total)
		if who.luck ~= 0 then
			local two = pick(random, list, total)
			if (worth(two) - worth(one)) * who.luck > 0 then
				one = two
			end
		end
		return one
	end
	local function egg()
		local s = roll(spawns, spawnTotal, function(e)
			return Creatures.Species[e.species].income
		end)
		local size = roll(Sizes.List, 100, function(e)
			return e.income
		end)
		return { species = s.species, size = size.id, worth = Creatures.Species[s.species].income * size.income }
	end
	local nests = {}
	for i = 1, who.nests do
		nests[i] = { places = {}, spec = NESTS[i] }
		for j = 1, NESTS[i].eggs do
			nests[i].places[j] = { egg = egg(), at = 0 }
		end
	end
	local levels = {}
	local owned = {} -- incomes, best first; the first `capacity` of them are placed
	local coloured, titanic = {}, {}
	local wallet, waiting, earned, spent, away = 0, 0, 0, 0, 0
	local fromColour, fromTitanic, fromAway = 0, 0, 0
	local clock, sessionLeft, trips, hatched = 0, who.play, 0, 0
	local buys, firstBuy, firstRoom, fullAt = {}, nil, nil, nil
	local marks, nextMark, refreshAt = {}, 1, Eggs.RefreshTime

	local function capacity()
		return if options.nothing then Reef.ActiveCreatures else Upgrades.capacity(levels)
	end
	local function rate()
		local total, colour, titan = 0, 0, 0
		for i = 1, math.min(#owned, capacity()) do
			total += owned[i].income
			colour += owned[i].income - owned[i].plain
			titan += if owned[i].size == "Titanic" then owned[i].income else 0
		end
		return total, colour, titan
	end
	local function record()
		while nextMark <= #MARKS and clock >= MARKS[nextMark] do
			local all = rate()
			local placed = math.min(#owned, capacity())
			table.insert(marks, {
				earned = earned, spent = spent, wallet = wallet, rate = all, average = if placed > 0 then all / placed else 0, placed = placed, owned = #owned, room = Upgrades.level("Capacity", levels) + 1,
				swim = Upgrades.level("Swim", levels), strength = Upgrades.level("Strength", levels), buys = #buys, gap = if #buys > 1 then (buys[#buys] - buys[1]) / (#buys - 1) else 0,
				away = if earned > 0 then fromAway / earned else 0, colour = if earned > 0 then fromColour / earned else 0, titanic = if earned > 0 then fromTitanic / earned else 0,
			})
			nextMark += 1
		end
	end
	local function pass(seconds)
		local all, colour, titan = rate()
		clock += seconds
		sessionLeft -= seconds
		waiting += all * seconds
		fromColour += colour * seconds
		fromTitanic += titan * seconds
	end
	local function gain(amount)
		wallet += amount
		earned += amount
	end
	local function shop()
		if options.nothing then
			return
		end
		while true do
			local best, price = nil, math.huge
			for id in Upgrades.Upgrades do
				local level = Upgrades.level(id, levels)
				local cost = Upgrades.price(id, level)
				-- Nobody buys room for creatures they do not have.
				local useful = id ~= "Capacity" or #owned >= capacity() - 1
				if cost and cost < price and useful and not Upgrades.lacking(id, levels, 7) then
					best, price = id, cost
				end
			end
			if not best or wallet < price then
				return
			end
			wallet -= price
			spent += price
			levels[best] = Upgrades.level(best, levels) + 1
			pass(BUY)
			table.insert(buys, clock)
			firstBuy = firstBuy or clock
			firstRoom = firstRoom or if best == "Capacity" then clock else nil
		end
	end

	while nextMark <= #MARKS do
		local full = #owned - math.min(#owned, capacity()) >= Reef.InventorySlots
		if full then
			fullAt = fullAt or clock
			if options.sell then
				for _ = 1, 20 do
					table.remove(owned)
				end
				full = false
			end
		end
		trips += 1
		if full then -- the game refuses another egg: all that is left is to collect
			pass(120)
		else
			local skill = math.min(1, trips / 20)
			local speed = Swim.Speed * who.pace * Upgrades.swim(levels)
			-- The best egg they notice in one of the nests they dare to visit.
			local nest = nests[random:NextInteger(1, #nests)]
			local best
			local seen = 0
			for _, place in nest.places do
				if place.at <= clock and place.egg == nil then
					place.egg = egg()
				end
				if place.egg and seen < who.choose then
					seen += 1
					best = if not best or place.egg.worth > best.egg.worth then place else best
				end
			end
			if best then
				local got = best.egg
				local danger = (who.fail + (who.skilled - who.fail) * skill) * nest.spec.risk * (0.7 + 2 * Sizes.ById[got.size].penalty)
				pass((HOME + nest.spec.free) / speed + STEAL)
				if random:NextNumber() < danger then -- caught about halfway, and back home at once
					pass(nest.spec.free / 2 / (Swim.Speed * who.pace) + 4)
				else
					local loaded = Swim.Speed * who.pace * Upgrades.carry(levels, got.size, Sizes.ById[got.size].penalty)
					pass(nest.spec.free / loaded + HOME / speed + HATCH + PLACE)
					best.egg, best.at = nil, clock + Eggs.RespawnTime
					local mutation = roll(Mutations.List, 100, function(e)
						return e.income
					end)
					hatched += 1
					table.insert(owned, { income = Items.income(got.species, got.size, mutation.id), plain = Items.income(got.species, got.size, "Normal"), size = got.size })
					table.sort(owned, function(a, b)
						return a.income > b.income
					end)
				end
			else
				pass(20) -- an empty nest
			end
			pass(who.idle * (0.5 + random:NextNumber()))
		end
		if clock >= refreshAt then
			refreshAt = clock + Eggs.RefreshTime
			for _, nest in nests do
				for _, place in nest.places do
					place.egg = egg()
				end
			end
		end
		pass(3 + 0.6 * math.min(#owned, capacity())) -- the round past the creatures
		local taken = math.floor(waiting * who.gather)
		waiting -= taken
		gain(taken)
		shop()
		record()
		if sessionLeft <= 0 then
			sessionLeft = who.play
			away += who.rest
			local paid = rate() * math.min(who.rest, Data.Offline.Longest) * Data.Offline.Share
			fromAway += paid
			gain(math.floor(paid))
		end
	end
	return marks, { first = firstBuy, room = firstRoom, full = fullAt, second = buys[2], fifth = buys[5], tenth = buys[10], last = buys[20] }
end

return function(options)
	options = options or {}
	local seeds = options.seeds or 200
	local out = {}
	for _, who in PLAYERS do
		local all, times = {}, {}
		for seed = 1, seeds do
			local marks, when = run(who, seed * 7919, options)
			all[seed], times[seed] = marks, when
			if seed % 10 == 0 then
				task.wait()
			end
		end
		local function middle(read, share)
			local list = {}
			for seed = 1, seeds do
				list[seed] = read(seed) or math.huge
			end
			table.sort(list)
			return list[math.clamp(math.ceil(seeds * share), 1, seeds)]
		end
		local result = { name = who.name, marks = {}, times = {} }
		for i, at in MARKS do
			local row = { at = at }
			for key in all[1][1] do
				local function read(seed)
					return all[seed][i][key]
				end
				row[key] = { middle(read, 0.5), middle(read, 0.1), middle(read, 0.9) }
			end
			result.marks[i] = row
		end
		for _, key in { "first", "second", "fifth", "tenth", "last", "room", "full" } do
			local function read(seed)
				return times[seed][key]
			end
			result.times[key] = { middle(read, 0.5), middle(read, 0.1), middle(read, 0.9) }
		end
		table.insert(out, result)
	end
	return out
end
