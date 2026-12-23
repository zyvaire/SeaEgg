-- Run manually in Studio on the server. Never install as an automatic startup script.
-- One randomly named synthetic key, isolated from both DevStore and LiveStore.
return function()
	local run = game:GetService("RunService")
	assert(run:IsStudio() and run:IsServer(), "Studio server only")
	local folder = game.ServerScriptService.SeaEgg
	local config = require(folder.DataConfig)
	local name = "SeaEgg_QA_ExoticRoundTrip_v1"
	assert(name ~= config.LiveStore and name ~= config.DevStore)
	local key = game:GetService("HttpService"):GenerateGUID(false)
	local real = require(folder.StoreAdapters).real(name)
	local function create()
		return require(folder.ProfileStore).new({
			name = name,
			budget = real.budget,
			update = function(_, _, change)
				real.update(key, -1, change)
			end,
		}, {now = os.time, wait = task.wait, random = math.random})
	end
	local deadline = os.clock() + 75
	local function stop() return os.clock() >= deadline end
	local function check()
		local store = create()
		local first = store.session(1, "QA-A-" .. key)
		local loaded, why = store.load(first, stop, warn)
		assert(loaded, why)
		local data = loaded.data
		assert(#data.inventory.items == 0, "Expected an empty test profile")
		local function pet(id, species, mutation, x)
			return {kind="Creature", id=id, eggId="e"..id, owner=1, species=species, rarity="Mythical",
				size="Normal", mutation=mutation, level=1, income=200, weight=14, created=os.time(),
				placed=true, placement={x=x,z=60,yaw=0}}
		end
		data.inventory.items = {pet("tc","Tidecrown","Golden",-22),pet("lu","Lunara","Rainbow",22),pet("ri","Riftfang","Abyssal",0),pet("ve","Veilwing","Diamond",44)}
		data.index.found = {Tidecrown={Golden=true}, Lunara={Rainbow=true}, Riftfang={Abyssal=true}, Veilwing={Diamond=true}}
		data.economy.shells = 731
		assert(store.save(first, data, true, stop))
		local nextStore = create()
		local second = nextStore.session(1, "QA-B-" .. key)
		local back, reason = nextStore.load(second, stop, warn)
		assert(back, reason)
		local d = back.data
		local byId = {}
		for _, item in d.inventory.items do byId[item.id] = item end
		assert(#d.inventory.items == 4 and #d.recovery == 0)
		assert(byId.tc.species == "Tidecrown" and byId.lu.species == "Lunara")
		assert(byId.tc.mutation == "Golden" and byId.lu.mutation == "Rainbow")
		assert(byId.ri.species == "Riftfang" and byId.ri.mutation == "Abyssal" and byId.ri.placed and byId.ri.placement.x == 0)
		assert(d.index.found.Riftfang.Abyssal)
		assert(byId.ve.species == "Veilwing" and byId.ve.mutation == "Diamond" and byId.ve.placed and byId.ve.placement.x == 44)
		assert(d.index.found.Veilwing.Diamond)
		assert(byId.tc.placed and byId.lu.placed and byId.tc.placement.x == -22 and byId.lu.placement.x == 22)
		assert(d.index.found.Tidecrown.Golden and d.index.found.Lunara.Rainbow and d.economy.shells == 731)
		assert(nextStore.save(second, d, true, stop))
	end
	local ok, problem = pcall(check)
	local clean, issue = pcall(function()
		game:GetService("DataStoreService"):GetDataStore(name):RemoveAsync(key)
	end)
	if not clean then warn("QA cleanup failed",name,key,issue) end
	assert(ok, tostring(problem))
	assert(clean, "QA record cleanup failed")
	return "PASS • real Studio store, two sessions, four placed giants, index and Shells, test key removed"
end
