-- Automated checks of saving, locking and offline earnings with MOCK storage and a clock the test controls. Run in Edit
-- mode from the command bar or Studio MCP; it works on a copy of the modules and touches no data store and no live
-- value. Returns one line per check.
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

return function()
	local copy = ServerScriptService.SeaEgg:Clone()
	for _, child in copy:GetChildren() do
		if child:IsA("Script") then
			child:Destroy() -- only the modules
		end
	end
	copy.Name = "ZZ_DataTest"
	copy.Parent = ServerScriptService
	local Config = require(copy.DataConfig)
	local Offline = require(copy.OfflineEarnings)
	local Schema = require(copy.ProfileSchema)
	local Store = require(copy.ProfileStore)
	local Adapters = require(copy.StoreAdapters)
	local Items = require(game.ReplicatedStorage.SeaEgg.Items)

	local lines, failed = {}, 0
	local function check(name, ok, detail)
		failed += if ok then 0 else 1
		table.insert(lines, `{if ok then "PASS" else "FAIL"}  {name}{if detail then "  (" .. tostring(detail) .. ")" else ""}`)
	end
	local function same(a, b)
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for k, v in a do
			if not same(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end
	local function setup()
		local mock = Adapters.mock()
		local clock = { t = 1_800_000_000, waits = {} }
		clock.now = function()
			return clock.t
		end
		clock.wait = function(s)
			table.insert(clock.waits, s)
			clock.t += s
			if clock.onWait then
				clock.onWait()
			end
		end
		clock.random = function()
			return 0.5
		end
		return Store.new(mock, clock), mock, clock
	end
	local function never()
		return false
	end
	local function quiet() end
	local function creature(id, placed, x)
		local item = { kind = "Creature", id = id, species = "SunnyPuff", eggId = "e" .. id, rarity = "Common", mutation = "Golden", size = "Huge",
			weight = 123.456789012345, level = 3, income = 1, owner = 1, created = 1_700_000_000, placed = placed }
		if placed then
			item.placement = { x = x or 0, z = 70.123456789, yaw = 33.25 }
		end
		return item
	end
	local function egg(id)
		return { kind = "Egg", id = id, egg = "SunstripeEgg", species = "SunnyPuff", biome = "CoralReef", rarity = "Common", size = "Small",
			weight = 0.1 + 0.2, owner = 1, created = 1_700_000_000 }
	end
	local function record(mock)
		return HttpService:JSONDecode(mock.records["User_1"])
	end

	-- New player, existing player, exact values
	local store, mock, clock = setup()
	local a = store.session(1, "A")
	local got = store.load(a, never, quiet)
	check("new player gets defaults and is marked new", got.new and got.data.economy.shells == 0 and #got.data.inventory.items == 0 and got.data.joined == 1_800_000_000 and not got.award)
	got.data.economy.shells = 12_345
	got.data.inventory.items = { creature("c1", true), egg("g1"), creature("c2", false) }
	got.data.income.earned = { c1 = 77.7, c2 = 0.25 }
	got.data.trainers = { swim = 4 } -- a section from some later version
	local before = Schema.copy(got.data)
	check("save and release", store.save(a, got.data, true, never) and record(mock).lock == nil)
	local b = store.session(1, "B")
	local back = store.load(b, never, quiet)
	local want = Schema.copy(before.inventory.items)
	for _, item in want do
		if item.kind == "Creature" then
			item.income = Items.income(item.species, item.size, item.mutation)
		end
	end
	check("items, sizes, mutations, weights, spots and order come back identical", same(back.data.inventory.items, want))
	check("balance and uncollected earnings come back identical", back.data.economy.shells == 12_345 and same(back.data.income.earned, before.income.earned))
	check("saved income is ignored and worked out from config", back.data.inventory.items[1].income ~= 1, back.data.inventory.items[1].income)
	check("unknown sections are kept", back.data.trainers and back.data.trainers.swim == 4)
	check("first visit date is kept", back.data.joined == 1_800_000_000)

	-- Offline earnings
	check("100/s for 1 hour at 25% is 90,000", Offline.between(100, 0, 3600).amount == 90_000)
	check("capped at 8 hours", Offline.between(100, 0, 90_000).amount == 100 * 8 * 3600 * 0.25 and Offline.between(100, 0, 90_000).away == 90_000)
	check("a clock running backwards earns nothing", Offline.between(100, 1000, 10).amount == 0)
	store.save(b, back.data, true, never)
	local rate = want[1].income
	clock.t += 3600
	local c = store.session(1, "C")
	local paid = store.load(c, never, quiet)
	check("only the placed creature earns, the bagged one does not", math.abs(paid.award.amount - rate * 3600 * 0.25) < 1e-6, paid.award.amount)
	check("award is stored with the claim, in one write", math.abs(record(mock).data.economy.owed - paid.award.amount) < 1e-6 and record(mock).data.accounted == clock.t)
	-- The server dies here without saving. The next one waits for the claim to run out.
	clock.t += Config.LockExpiry + 1
	local total = 0
	for i = 1, 20 do
		local s = store.session(1, "R" .. i)
		local again = store.load(s, never, quiet)
		total = again.data.economy.owed
		store.save(s, again.data, true, never)
		clock.t += 0.5
	end
	local elapsed = 3600 + Config.LockExpiry + 1 + 19 * 0.5
	check("20 quick rejoins pay for the time once", math.abs(total - rate * 0.25 * elapsed) < 0.01, total)
	check("20 loads leave 3 items", #record(mock).data.inventory.items == 3)

	-- Failures while loading
	store, mock, clock = setup()
	mock.records["User_1"] = HttpService:JSONEncode({ data = before })
	local stored = mock.records["User_1"]
	mock.before = function()
		error("502 pretend outage")
	end
	local states = {}
	local r, why = store.load(store.session(1, "A"), never, function(s)
		table.insert(states, s)
	end)
	check("failed load gives up with no profile and changes nothing", r == nil and why == "Failed" and mock.records["User_1"] == stored)
	check("load is tried a limited number of times", mock.requests == Config.LoadTries and #states == Config.LoadTries - 1, mock.requests)
	local rising = true
	for i = 2, #clock.waits do
		rising = rising and clock.waits[i] >= clock.waits[i - 1]
	end
	check("waits grow and stay bounded", rising and clock.waits[#clock.waits] <= Config.LongestDelay * 2, table.concat(clock.waits, ", "))
	check("a save without a claim is refused", not store.save(store.session(1, "X"), Schema.fresh(clock.t), false, never) and mock.records["User_1"] == stored)
	mock.before = nil
	local ok2, lost = store.save(store.session(1, "X"), Schema.fresh(clock.t), false, never)
	check("a blank profile cannot replace a full one", not ok2 and lost == "Lost" and mock.records["User_1"] == stored)
	-- The first write arrives but is reported as failed.
	local broke = false
	mock.after = function()
		if not broke then
			broke = true
			error("timed out after writing")
		end
	end
	clock.t = before.accounted + 3600
	local s1 = store.session(1, "A")
	local l1 = store.load(s1, never, quiet)
	check("a load that arrived but reported failure pays once", math.abs(l1.data.economy.owed - rate * 3600 * 0.25) < 1e-6 and l1.award ~= nil)

	-- Failures while saving
	local fails = 3
	mock.after = nil
	mock.before = function()
		if fails > 0 then
			fails -= 1
			error("503 pretend throttling")
		end
	end
	l1.data.economy.shells = 999
	check("save works after three failures", store.save(s1, l1.data, false, never) and record(mock).data.economy.shells == 999)
	broke = false
	mock.before = nil
	mock.after = function()
		if not broke then
			broke = true
			error("timed out after releasing")
		end
	end
	check("a final save that arrived but reported failure counts as saved", store.save(s1, l1.data, true, never) and record(mock).lock == nil)
	mock.after = nil
	local bad = Schema.copy(l1.data)
	bad.economy.shells = 0 / 0
	check("a broken number is never written", not store.save(s1, bad, false, never) and record(mock).data.economy.shells == 999)

	-- Two servers
	store, mock, clock = setup()
	local one, two = store.session(1, "one"), store.session(1, "two")
	local first = store.load(one, never, quiet)
	local second, reason = store.load(two, never, quiet)
	check("a second server is kept out while the first is alive", second == nil and reason == "Locked", clock.t - 1_800_000_000 .. " s waited")
	first.data.economy.shells = 50
	store.save(one, first.data, false, never)
	local released = false
	clock.onWait = function()
		if not released then
			released = true
			first.data.economy.shells = 60
			store.save(one, first.data, true, never)
		end
	end
	second = store.load(two, never, quiet)
	check("it gets in once the first lets go, with the newest data", second and second.data.economy.shells == 60)
	clock.onWait = nil
	first.data.economy.shells = 1
	local late, lateWhy = store.save(one, first.data, false, never)
	check("the old server can no longer write", not late and lateWhy == "Lost" and record(mock).data.economy.shells == 60)
	clock.t += Config.LockExpiry + 1
	local three = store.load(store.session(1, "three"), never, quiet)
	local dead, deadWhy = store.save(two, second.data, false, never)
	check("a crashed server's claim runs out, and it cannot write afterwards", three ~= nil and not dead and deadWhy == "Lost")

	-- Leaving while loading
	store, mock, clock = setup()
	mock.records["User_1"] = HttpService:JSONEncode({ data = before })
	local gone = false
	mock.before = function()
		error("slow")
	end
	clock.onWait = function()
		gone = true
	end
	local none, cancelled = store.load(store.session(1, "A"), function()
		return gone
	end, quiet)
	check("leaving while loading stops the tries", none == nil and cancelled == "Cancelled" and mock.requests == 1)

	-- Damaged and older records
	local function readWith(change)
		local data = Schema.copy(before)
		change(data)
		return Schema.read(data, 1, 1_800_000_100)
	end
	local d = readWith(function(p)
		p.inventory.items[1].species = "RemovedFish"
	end)
	check("a creature missing from config is kept aside, not deleted", #d.inventory.items == 2 and #d.recovery == 1 and d.recovery[1].item.weight == 123.456789012345)
	check("its uncollected Shells are kept", d.income.earned.c1 == 77.7)
	d.recovery[1].item.species = "SunnyPuff"
	local healed = Schema.read(d, 1, 1_800_000_200)
	check("it comes back when the config knows it again", #healed.inventory.items == 3 and #healed.recovery == 0)
	d = readWith(function(p)
		table.insert(p.inventory.items, creature("c1", true, 20))
	end)
	local again = Schema.read(d, 1, 1_800_000_200)
	check("a duplicate id appears once and the copy is kept aside", #d.inventory.items == 3 and #d.recovery == 1 and #again.inventory.items == 3 and #again.recovery == 1)
	d = readWith(function(p)
		p.inventory.items[1].placement = { x = "?" }
	end)
	check("a creature with a broken spot is safe in the bag", d.inventory.items[1].placed == false and d.inventory.items[1].placement == nil)
	local n, corrupt = Schema.read({ schema = 1, economy = "x" }, 1, 0)
	check("a record without its shape is refused, not replaced", n == nil and corrupt == "Corrupt")
	local w, newer = readWith(function(p)
		p.schema = 99
	end)
	check("a record from a newer version is refused", w == nil and newer == "Newer")
	Schema.Version = 3
	Schema.Migrations[1] = function(p)
		p.speed = { level = 1 }
		return p
	end
	Schema.Migrations[2] = function(p)
		p.speed.level += 1
		return p
	end
	local moved = readWith(quiet)
	check("older versions move up one step at a time", moved and moved.schema == 3 and moved.speed.level == 2 and #moved.inventory.items == 3)
	Schema.Migrations[2] = function()
		error("bug")
	end
	local brokenStep, brokenWhy = readWith(quiet)
	check("a failing upgrade leaves the record alone", brokenStep == nil and brokenWhy == "Corrupt")

	-- Placement checks use the real reef
	local Placement = require(copy.PlacementService)
	local BaseService = require(copy.BaseService)
	table.insert(BaseService.getBases(), { index = 1, model = workspace.SeaEggSanctuary.Plots.Plot01 })
	local list = { creature("p1", true, 0), creature("p2", true, 0.5), creature("p3", true, 5000) }
	Placement.settle(nil, list)
	check("overlapping and out-of-reef creatures go to the bag, none are lost", #list == 3 and list[1].placed and not list[2].placed and not list[3].placed)

	Schema.Version, Schema.Migrations = 1, {}

	-- Exotics and the collection index
	local Route = require(game.ReplicatedStorage.SeaEgg.ExoticRoute)
	local function giant(id, species, size, mutation, x, z)
		local item = creature(id, true, x)
		item.species, item.size, item.mutation, item.rarity = species, size, mutation, "Mythical"
		item.placement.z = z
		return item
	end
	d = readWith(quiet)
	check("a profile from before the index loads whole and gets an empty one", #d.inventory.items == 3 and next(d.index.found) == nil and #d.recovery == 0)
	store, mock, clock = setup()
	s1 = store.session(1, "A")
	l1 = store.load(s1, never, quiet)
	local exoticEgg = egg("x3")
	exoticEgg.egg, exoticEgg.species, exoticEgg.rarity = "VeilwingEgg", "Veilwing", "Mythical"
	l1.data.inventory.items = { giant("x1", "Tidecrown", "Huge", "Abyssal", 0, 60), giant("x2", "Lunara", "Normal", "Rainbow", 30, 100), giant("x4", "Riftfang", "Titanic", "Diamond", 0, 80), giant("x5", "Veilwing", "Huge", "Silver", -30, 100), exoticEgg }
	l1.data.index.found = { Tidecrown = { Abyssal = true }, Lunara = { Rainbow = true, Normal = true }, Veilwing = { Silver = true }, SomeLaterFish = { Golden = true } }
	local kept = Schema.copy(l1.data)
	check("exotics and the index are saved", store.save(s1, l1.data, true, never))
	back = store.load(store.session(1, "B"), never, quiet)
	want = Schema.copy(kept.inventory.items)
	want[1].income, want[2].income = Items.income("Tidecrown", "Huge", "Abyssal"), Items.income("Lunara", "Normal", "Rainbow")
	want[3].income, want[4].income = Items.income("Riftfang", "Titanic", "Diamond"), Items.income("Veilwing", "Huge", "Silver")
	check("exotic ids, sizes, mutations, spots and an unhatched exotic egg come back identical", same(back.data.inventory.items, want), #back.data.recovery .. " set aside")
	check("the index comes back identical, with one the game does not know yet", same(back.data.index.found, kept.index.found))
	d = readWith(function(p)
		p.index = { version = 1, found = { Lunara = "broken", Tidecrown = { Golden = true } } }
	end)
	check("a broken page of the index is dropped, the rest and every item stay", d.index.found.Lunara == nil and d.index.found.Tidecrown.Golden and #d.inventory.items == 3)
	list = {}
	for i = 1, 12 do
		list[i] = giant("big" .. i, ({ "Tidecrown", "Lunara", "Riftfang", "Veilwing" })[i % 4 + 1], if i > 8 then "Huge" else "Normal", "Normal", (i % 4 - 1.5) * 24, 30 + (i // 4) * 26)
	end
	Placement.settle(nil, list)
	local stay = {}
	for _, item in list do
		if item.placed then
			table.insert(stay, item)
		end
	end
	local berths, used, apart = Route.assign(stay), {}, true
	for _, item in stay do
		local berth = berths[item.id]
		apart = apart and berth ~= nil and not used[berth]
		used[berth or -1] = true
	end
	check("giants that find no open water go to the bag, none are lost, and no two share a berth", #list == 12 and #stay >= 2 and #stay < 12 and apart, #stay .. " of 12 swim")

	-- Lanes: a giant comes back to the very path it swam
	list = { giant("l1", "Tidecrown", "Large", "Normal", -20, 50), giant("l2", "Lunara", "Normal", "Normal", 20, 50), giant("l3", "Tidecrown", "Small", "Normal", 0, 100) }
	Placement.settle(nil, list)
	local fine = list[1].placed and list[2].placed and list[3].placed
	check("giants from a save without lanes are all given one", fine and list[1].placement.lane and list[2].placement.lane and list[3].placement.lane)
	-- As if bought in another order: the smallest was put down first and has the pick of the lanes.
	local order = { list[3], list[2], list[1] }
	for _, item in order do
		item.placement.lane = nil
	end
	for i, item in order do
		local others = {}
		for j = 1, i - 1 do
			others[j] = { species = order[j].species, size = order[j].size, berth = order[j].placement.lane }
		end
		item.placement.lane = Route.find(item.species, item.size, others)
	end
	store, mock, clock = setup()
	s1 = store.session(1, "A")
	l1 = store.load(s1, never, quiet)
	l1.data.inventory.items = list
	local left = Schema.copy(list)
	store.save(s1, l1.data, true, never)
	back = store.load(store.session(1, "B"), never, quiet)
	Placement.settle(nil, back.data.inventory.items)
	fine = #back.data.inventory.items == 3
	for i, item in back.data.inventory.items do
		fine = fine and item.placed and same(item.placement, left[i].placement)
	end
	check("lanes, spots and turns come back identical after a visit", fine)
	back.data.inventory.items[1].placement.lane = "x"
	back.data.inventory.items[2].placement.lane = -4.5
	back.data.inventory.items[3].placement.lane = 999
	local mended = Schema.read(back.data, 1, clock.t)
	Placement.settle(nil, mended.inventory.items)
	fine = #mended.inventory.items == 3 and #mended.recovery == 0
	used = {}
	for _, item in mended.inventory.items do
		fine = fine and item.placed and item.placement.lane ~= nil and not used[item.placement.lane]
		used[item.placement and item.placement.lane or -1] = true
	end
	check("damaged lanes are mended and every giant stays in the reef", fine)

	-- The hotbar: the same slots after a visit, empty ones included
	local Count = require(game.ReplicatedStorage.SeaEgg.ReefConfig).HotbarSlots
	local function row(slots)
		return table.concat(slots, ",")
	end
	store, mock, clock = setup()
	s1 = store.session(1, "A")
	l1 = store.load(s1, never, quiet)
	l1.data.inventory.items = { creature("h1", false), egg("h2"), creature("h3", false), creature("h4", true), egg("h5") }
	l1.data.inventory.hotbar = { "h5", "", "h1", "", "", "h2" }
	store.save(s1, l1.data, true, never)
	back = store.load(store.session(1, "B"), never, quiet)
	check("the hotbar comes back slot for slot, gaps included", row(back.data.inventory.hotbar) == "h5,,h1,,,h2", row(back.data.inventory.hotbar))
	d = readWith(function(p)
		p.inventory.hotbar = nil
	end)
	check("a save from before the hotbar was kept loads whole, with free slots", #d.inventory.items == 3 and #d.inventory.hotbar == Count and row(d.inventory.hotbar) == string.rep(",", Count - 1))
	d = readWith(function(p)
		p.inventory.hotbar = { "c1", "c1", 7, "gone", "g1", { "c2" }, "c2" }
	end)
	check("a damaged hotbar keeps only owned items, each once, and costs no item", #d.inventory.items == 3 and row(d.inventory.hotbar) == "c1,,,,g1,", row(d.inventory.hotbar))
	d = readWith(function(p)
		p.inventory.hotbar = "broken"
	end)
	check("a hotbar that is not a list is replaced by free slots", #d.inventory.items == 3 and #d.inventory.hotbar == Count)

	copy:Destroy()
	table.insert(lines, 1, `{#lines - failed} of {#lines} passed`)
	return table.concat(lines, "\n")
end
