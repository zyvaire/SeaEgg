-- Fills random reefs one creature at a time, as a player would, then brings each back from its saved text through the
-- real ProfileSchema.read and PlacementService.settle, at 6, 10, 15, 20 and 30 creatures. Also: reefs laid out by the round
-- footprints used before Task 12K, saves from before lanes were kept, damaged saves, and a limit that was lowered again.
-- Works on a copy of the services and touches no data store. Needs the sanctuary; Edit or a server.
-- Returns one line for each way, and one that is "PASS" only when nothing was lost, doubled, moved, touching, or sent to the
-- bag without a reason.
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

return function(reefs: number?, seed: number?): string
	local count = reefs or 100
	local both = Instance.new("Folder")
	both.Name = "ZZ_Layouts"
	local copy = ServerScriptService.SeaEgg:Clone()
	for _, child in copy:GetChildren() do
		if child:IsA("Script") then
			child:Destroy()
		end
	end
	copy.Parent = both
	-- Its own copy of the shared modules too, so Edit never tests an older version it still remembers.
	local shared = game.ReplicatedStorage.SeaEgg
	both.Parent = ServerScriptService
	local Config = require(shared.ExoticConfig)
	local Items = require(shared.Items)
	local Route = require(shared.ExoticRoute)
	local Rules = require(shared.PlacementRules)
	local Sizes = require(shared.SizeConfig)
	local Placement = require(copy.PlacementService)
	local Schema = require(copy.ProfileSchema)
	local model = workspace.SeaEggSanctuary.Plots.Plot01
	table.insert(require(copy.BaseService).getBases(), { index = 1, model = model })
	local ground = Rules.survey(model)
	local random = Random.new(seed or 11)
	local small = { "SunnyPuff", "Clownfish", "SeaTurtle", "Stingray", "CrystalPuffer", "Butterflyfish", "RoyalPuffer" }
	local mutations = { "Normal", "Silver", "Golden", "Diamond", "Rainbow", "Abyssal" }

	-- `round`: by the old rule, a circle as wide as the creature's reach.
	local function fill(which: number, most: number, giants: number, round: boolean): { any }
		local items, bodies, swimmers = {}, {}, {}
		for tries = 1, most * 12 do
			if #items >= most then
				break
			end
			local species = if random:NextNumber() < giants then ({ "Tidecrown", "Lunara", "Riftfang", "Veilwing" })[random:NextInteger(1, 4)] else small[random:NextInteger(1, #small)]
			local size = Sizes.List[random:NextInteger(1, if random:NextNumber() < 0.6 then 3 else 5)].id
			local item: any = {
				kind = "Creature", id = `r{which}-{tries}-{random:NextInteger(1, 1e6)}`, species = species, eggId = "e", rarity = "Mythical",
				mutation = mutations[random:NextInteger(1, #mutations)], size = size, weight = random:NextNumber(5, 9000), level = 1,
				income = 1, owner = 1, created = 1_700_000_000, placed = true,
			}
			local x, z, yaw = random:NextNumber(-50, 50), random:NextNumber(4, 138), random:NextNumber(0, 360)
			local body = if round then { x = x, z = z, r = Items.radius(item) } else Rules.body("Creature", species, size, x, z, yaw)
			if Rules.clearance(ground, x, z, bodies, body.dx, body.dz) >= body.r then
				local lane = if Config.Kinds[species] then Route.find(species, size, swimmers) else nil
				if lane or not Config.Kinds[species] then
					item.placement = { x = x, z = z, yaw = yaw, lane = lane }
					table.insert(bodies, body)
					table.insert(items, item)
					if lane then
						table.insert(swimmers, { species = species, size = size, berth = lane })
					end
				end
			end
		end
		return items
	end

	local function keep() end
	local function noLane(item: any)
		item.placement.lane = nil
	end
	local function badLane(item: any)
		item.placement.lane = ({ -1, 0.5, 999, "x", 3, 14 } :: { any })[random:NextInteger(1, 6)]
	end
	-- A third of the spots become nonsense. Those creatures have to come back in the bag, the others where they were.
	local function badSpot(item: any)
		if random:NextNumber() < 0.34 then
			item.broken = true
			item.placement = ({ "gone", { x = "a", z = 3, yaw = 0 }, { x = 5000, z = 40, yaw = 0 }, { z = 40 }, { x = 0, z = -30, yaw = 90 }, { x = 32, z = 126, yaw = 0 } } :: { any })[random:NextInteger(1, 6)]
		end
	end
	local ways: { any } = {
		{ name = "6, laid out before 12K", most = 6, giants = 0.5, round = true, change = keep, exact = true },
		{ name = "6, saved without lanes", most = 6, giants = 0.75, change = noLane },
		{ name = "6, damaged lanes", most = 6, giants = 0.75, change = badLane },
		{ name = "6", most = 6, giants = 0.5, change = keep, exact = true },
		{ name = "10", most = 10, giants = 0.3, change = keep, exact = true },
		{ name = "15", most = 15, giants = 0.2, change = keep, exact = true },
		{ name = "20", most = 20, giants = 0.2, change = keep, exact = true },
		{ name = "20, mostly giants", most = 20, giants = 0.6, change = keep, exact = true },
		{ name = "20, broken spots", most = 20, giants = 0, change = badSpot, exact = true },
		{ name = "20, limit back to 6", most = 20, giants = 0, change = keep, exact = true, limit = 6 },
		{ name = "30", most = 30, giants = 0.15, change = keep, exact = true },
	}
	local asked = workspace:GetAttribute("SeaEggCapacity")
	local lines, good = {}, true
	for _, way in ways do
		local r = { full = 0, creatures = 0, giants = 0, bag = 0, expected = 0, lost = 0, doubled = 0, moved = 0, touching = 0, slowest = 0 }
		workspace:SetAttribute("SeaEggCapacity", way.limit or way.most)
		for n = 1, count do
			local saved = fill(n, way.most, way.giants, way.round)
			r.full += if #saved == way.most then 1 else 0
			local fresh = Schema.fresh(1_800_000_000)
			fresh.inventory.items = Schema.copy(saved)
			local broken = {}
			for _, item in fresh.inventory.items do
				way.change(item)
				broken[item.id], item.broken = item.broken, nil
			end
			local data = Schema.read(HttpService:JSONDecode(HttpService:JSONEncode(fresh)), 1, 1_800_000_100)
			local began = os.clock()
			Placement.settle(nil, data.inventory.items)
			r.slowest = math.max(r.slowest, os.clock() - began)
			local back, swimmers, wanted = {}, {}, 0
			for _, item in data.inventory.items do
				r.doubled += if back[item.id] then 1 else 0
				back[item.id] = item
			end
			for _, before in saved do
				local after = back[before.id]
				local away = broken[before.id] or (way.limit and wanted >= way.limit)
				wanted += if away then 0 else 1
				r.creatures += 1
				if not after then
					r.lost += 1
				elseif not after.placed then
					r.bag += 1
				else
					local a, b = before.placement, after.placement
					local same = a.x == b.x and a.z == b.z and a.yaw == b.yaw and before.size == after.size and before.mutation == after.mutation and before.weight == after.weight
					r.moved += if same and (not way.exact or a.lane == b.lane) then 0 else 1
					if Config.Kinds[before.species] then
						r.giants += 1
						r.touching += if Route.fits(before.species, before.size, b.lane, swimmers) then 0 else 1
						table.insert(swimmers, { species = before.species, size = before.size, berth = b.lane })
					end
				end
				r.expected += if away then 1 else 0
			end
			if n % 3 == 0 then
				task.wait()
			end
		end
		good = good and math.abs(r.bag - r.expected) + r.lost + r.doubled + r.moved + r.touching == 0
		table.insert(lines, `{way.name}: {count} reefs, {r.full} full, {r.creatures} creatures, {r.giants} giants. To the bag {r.bag}, expected {r.expected}. Lost {r.lost}, doubled {r.doubled}, moved {r.moved}, touching {r.touching}. Slowest {math.round(r.slowest * 1e4) / 10} ms`)
	end
	workspace:SetAttribute("SeaEggCapacity", asked)
	both:Destroy()
	table.insert(lines, if good then "PASS" else "FAIL")
	return table.concat(lines, "\n")
end
