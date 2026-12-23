-- Fills random reefs one creature at a time, as a player would, then brings each back from its saved text through the
-- real ProfileSchema.read and PlacementService.settle. Three ways: as saved now, as saved before lanes were kept, and
-- with damaged lanes. Works on a copy of the services and touches no data store. Needs the sanctuary; Edit or a server.
-- Returns one line for each way, and one that is "PASS" only when nothing was lost, doubled, moved or sent to the bag.
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

return function(reefs: number?, seed: number?): string
	local count = reefs or 1000
	local both = Instance.new("Folder")
	both.Name = "ZZ_Layouts"
	local copy = ServerScriptService.SeaEgg:Clone()
	for _, child in copy:GetChildren() do
		if child:IsA("Script") then
			child:Destroy()
		end
	end
	copy.Parent = both
	both.Parent = ServerScriptService
	local shared = game.ReplicatedStorage.SeaEgg
	local Config = require(shared.ExoticConfig)
	local Items = require(shared.Items)
	local Reef = require(shared.ReefConfig)
	local Route = require(shared.ExoticRoute)
	local Rules = require(shared.PlacementRules)
	local Sizes = require(shared.SizeConfig)
	local Placement = require(copy.PlacementService)
	local Schema = require(copy.ProfileSchema)
	local model = workspace.SeaEggSanctuary.Plots.Plot01
	table.insert(require(copy.BaseService).getBases(), { index = 1, model = model })
	local ground = Rules.survey(model)
	local random = Random.new(seed or 11)
	local small = { "SunnyPuff", "Clownfish", "SeaTurtle", "Stingray", "CrystalPuffer" }
	local mutations = { "Normal", "Silver", "Golden", "Diamond", "Rainbow", "Abyssal" }

	local function fill(which: number): { any }
		local items, circles, swimmers = {}, {}, {}
		for tries = 1, 60 do
			if #items >= Reef.ActiveCreatures then
				break
			end
			local species = if random:NextNumber() < 0.75 then ({ "Tidecrown", "Lunara", "Riftfang", "Veilwing" })[random:NextInteger(1, 4)] else small[random:NextInteger(1, #small)]
			local size = Sizes.List[random:NextInteger(1, if random:NextNumber() < 0.5 then 3 else 5)].id
			local item: any = {
				kind = "Creature", id = `r{which}-{tries}-{random:NextInteger(1, 1e6)}`, species = species, eggId = "e", rarity = "Mythical",
				mutation = mutations[random:NextInteger(1, #mutations)], size = size, weight = random:NextNumber(5, 9000), level = 1,
				income = 1, owner = 1, created = 1_700_000_000, placed = true,
			}
			local x, z, radius = random:NextNumber(-50, 50), random:NextNumber(4, 138), Items.radius(item)
			if Rules.clearance(ground, x, z, circles) >= radius then
				local lane = if Config.Kinds[species] then Route.find(species, size, swimmers) else nil
				if lane or not Config.Kinds[species] then
					item.placement = { x = x, z = z, yaw = random:NextNumber(0, 360), lane = lane }
					table.insert(circles, { x = x, z = z, r = radius })
					table.insert(items, item)
					if lane then
						table.insert(swimmers, { species = species, size = size, berth = lane })
					end
				end
			end
		end
		return items
	end

	local ways = {
		{ name = "Saved with lanes", change = function(_: any) end, exact = true },
		{ name = "Older saves without lanes", change = function(spot: any)
			spot.lane = nil
		end },
		{ name = "Damaged lanes", change = function(spot: any)
			spot.lane = ({ -1, 0.5, 999, "x", 3, 14 } :: { any })[random:NextInteger(1, 6)]
		end },
	}
	local results = {}
	for i in ways do
		results[i] = { bag = 0, lost = 0, doubled = 0, moved = 0, touching = 0, slowest = 0, giants = 0, full = 0 }
	end
	for n = 1, count do
		local saved = fill(n)
		for i, way in ways do
			local r = results[i]
			local fresh = Schema.fresh(1_800_000_000)
			fresh.inventory.items = Schema.copy(saved)
			for _, item in fresh.inventory.items do
				way.change(item.placement)
			end
			local data = Schema.read(HttpService:JSONDecode(HttpService:JSONEncode(fresh)), 1, 1_800_000_100)
			local began = os.clock()
			Placement.settle(nil, data.inventory.items)
			r.slowest = math.max(r.slowest, os.clock() - began)
			local back, swimmers = {}, {}
			for _, item in data.inventory.items do
				r.doubled += if back[item.id] then 1 else 0
				back[item.id] = item
			end
			r.full += if #saved == Reef.ActiveCreatures then 1 else 0
			for _, before in saved do
				local after = back[before.id]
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
			end
		end
		if n % 5 == 0 then
			task.wait()
		end
	end
	both:Destroy()
	local lines, good = {}, true
	for i, way in ways do
		local r = results[i]
		good = good and r.bag + r.lost + r.doubled + r.moved + r.touching == 0
		table.insert(lines, `{way.name}: {count} reefs, {r.full} full, {r.giants} giants. To the bag {r.bag}, lost {r.lost}, doubled {r.doubled}, moved {r.moved}, touching {r.touching}. Slowest {math.round(r.slowest * 1e4) / 10} ms`)
	end
	table.insert(lines, if good then "PASS" else "FAIL")
	return table.concat(lines, "\n")
end
