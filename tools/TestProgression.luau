-- Development only: two REAL Studio clients on one server, for upgrades and for keeping progress (Task 12L). Never part of the
-- game. Buying, refusing, doubled and simultaneous requests, leaving at awkward moments, and coming back to another reef.
-- Every return goes through the game's own export, ProfileStore, JSON record, ProfileSchema and import. Only the place where the
-- record lies is a stand-in (StoreAdapters.mock): this is NOT a test of the live DataStore service.
-- Put it in ServerStorage as the ModuleScript ZZ_Progression and run require(ServerStorage.ZZ_Progression:Clone())() in EDIT. It
-- takes about four minutes and returns one line per check. Remove it with tools/RemoveCrowdTest.luau before saving.
-- Locks: Studio's Edit mode only, the development place only, and Mock storage only.
local SERVER = [====[
local Test = game:GetService("StudioTestService")
local known, args = pcall(function()
	return Test:GetTestArgs()
end)
if not known or args ~= "SeaEggProgression" or not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("SeaEggStore") ~= "Mock" then
	return
end
local Players, Http = game:GetService("Players"), game:GetService("HttpService")
local folder = game.ServerScriptService.SeaEgg
local shared = game.ReplicatedStorage.SeaEgg
local Data, Bag, Bases, Rolls, Shells, Creatures = require(folder.PlayerDataService), require(folder.InventoryService), require(folder.BaseService), require(folder.Rolls), require(folder.EconomyService), require(folder.CreatureService)
local Upgrades, Income = require(folder.UpgradeService), require(folder.CreatureIncomeService)
local Rules, Config, Guide = require(shared.PlacementRules), require(shared.UpgradeConfig), require(shared.GuideConfig)
local biome
for name in require(shared.BiomeConfig).Biomes do
	biome = biome or name
end
local ask = Instance.new("RemoteFunction")
ask.Name = "ZZ_Ask"
ask.Parent = game.ReplicatedStorage

local out, failed, passed = {}, 0, 0
local function note(...)
	local words = table.pack(...)
	for i = 1, words.n do
		words[i] = tostring(words[i])
	end
	table.insert(out, table.concat(words, " "))
end
local function check(name, ok, ...)
	failed += if ok then 0 else 1
	passed += if ok then 1 else 0
	note(if ok then "PASS " else "FAIL ", name, "|", ...)
end
local function tell(player, ...)
	return ask:InvokeClient(player, ...)
end
local function made(player, id, size, mutation)
	for name, value in { Egg = id, Size = size, Mutation = mutation or "Normal" } do
		workspace:SetAttribute("SeaEggForce" .. name, value)
	end
	local item = Rolls.hatch(Rolls.egg(biome))
	item.owner = player.UserId
	Bag.add(player, item)
	for _, name in { "Egg", "Size", "Mutation" } do
		workspace:SetAttribute("SeaEggForce" .. name, nil)
	end
	return item.id
end
local function placed(player)
	local n, all = 0, 0
	for _, item in Bag.list(player) do
		all += 1
		n += if item.placed then 1 else 0
	end
	return n, all
end
local function origin(player)
	return Bases.getBase(player).model.Origin.CFrame
end
local function stand(player, x, z)
	player.Character:PivotTo(origin(player) * CFrame.new(x, 9, -z))
	task.wait(0.4)
end
local AT = { Capacity = { -25, -4.6 }, Swim = { 24, 126 }, Strength = { 24, 126 } }
local function to(player, id)
	stand(player, AT[id][1], AT[id][2])
end
local function buy(player, id, level)
	task.wait(0.3)
	return tell(player, "buy", id, level)
end
local function levels(player)
	local list = Upgrades.levels(player)
	return ("%d %d %d"):format(list.Capacity or 0, list.Swim or 0, list.Strength or 0)
end
local function pay(player, id, level) -- exactly what the next one costs
	Shells.add(player, Config.price(id, level) - math.min(Shells.balance(player), Config.price(id, level)))
end
-- Everything worth keeping, as text, without what is still being earned.
local function record(player)
	local list = {}
	for _, item in Bag.list(player) do
		local p = item.placement
		list[item.id] = if item.kind == "Creature" then ("%s %s %s %s %.4f %s %s"):format(item.species, item.rarity, item.mutation, item.size, item.weight, tostring(item.income), if p then ("%.3f %.3f %.2f"):format(p.x, p.z, p.yaw) else "bag") else "egg"
	end
	return list
end
local function same(before, after)
	local n, all, more = 0, 0, 0
	for id, line in before do
		all += 1
		n += if after[id] == line then 1 else 0
	end
	for id in after do
		more += if before[id] then 0 else 1
	end
	return n == all and more == 0, ("%d of %d identical"):format(n, all)
end
local random = Random.new(12)
local function put(player, id)
	local item = Bag.get(player, id)
	local ground = Rules.survey(Bases.getBase(player).model)
	local got, tries = "no room", 0
	for _ = 1, 3000 do
		local x, z = random:NextNumber(-45, 45), random:NextNumber(20, 110)
		local body = Rules.body("Creature", item.species, item.size, x, z, 0)
		if Rules.clearance(ground, x, z, Creatures.circles(player, id), body.dx, body.dz) > body.r + 0.01 then
			stand(player, x, z)
			got = tell(player, "place", id, x, z, 0)
			tries += 1
			if got == "true" or got == "false Full" or tries > 6 then
				return got
			end
		end
	end
	return got
end
local function ready(player)
	local from = os.clock()
	while not (Data.isReady(player) and player.Character and Bases.getBase(player)) and os.clock() - from < 60 do
		task.wait(0.1)
	end
	task.wait(2.5)
end
local function gone(player)
	local id = player.UserId
	if player.Parent then
		player:Kick("test")
	end
	local from = os.clock()
	while Players:GetPlayerByUserId(id) and os.clock() - from < 10 do
		task.wait(0.1)
	end
	task.wait(2)
	return Data.adapter.records["User_" .. id]
end
-- Test clients never come back under the same id, so the next one to join is handed the record of the one who left. It goes
-- through the real load, and out through the real save. `taken`: a base that is somebody else's by then.
local function rejoin(saved, before, taken)
	Data.adapter.before = function(key)
		if not Data.adapter.records[key] then
			Data.adapter.records[key] = saved
		end
	end
	if taken then
		taken.owner = before
	end
	Test:AddPlayers(1)
	local from, back = os.clock(), nil
	while not back and os.clock() - from < 60 do
		task.wait(0.2)
		for _, player in Players:GetPlayers() do
			back = if player ~= before then player else back
		end
	end
	ready(back)
	if taken then
		taken.owner = nil
	end
	Data.adapter.before = nil
	return back
end
local function data(saved)
	local r = Http:JSONDecode(saved)
	return r.data or r
end
local function edit(saved, change)
	local r = Http:JSONDecode(saved)
	change(r.data or r)
	return Http:JSONEncode(r)
end

local ok, problem = pcall(function()
	local from = os.clock()
	while #Players:GetPlayers() < 2 and os.clock() - from < 90 do
		task.wait(0.2)
	end
	local a, b = Players:GetPlayers()[1], Players:GetPlayers()[2]
	ready(a)
	ready(b)
	check("own reefs, mock store, upgrades on", Bases.getBase(a) ~= Bases.getBase(b) and Data.adapter.name == "Mock" and Config.on(), Bases.getBase(a).model.Name, Bases.getBase(b).model.Name)
	check("a new player starts at the bottom with the first step", levels(a) == "0 0 0" and Bag.export(a) ~= nil and a:GetAttribute("GuideStep") == 1 and Shells.balance(a) == 0)

	-- refusals
	to(a, "Swim")
	local price = Config.price("Swim", 0)
	Shells.add(a, price - 1)
	local got = buy(a, "Swim", 0)
	check("one Shell short", got == "false Short 1" and Shells.balance(a) == price - 1 and levels(a) == "0 0 0", got)
	Shells.add(a, 1)
	stand(a, 0, 60)
	got = buy(a, "Swim", 0)
	check("too far from the station", got == "false Far" and Shells.balance(a) == price, got)
	a.Character:PivotTo(origin(b) * CFrame.new(24, 9, -126))
	task.wait(0.4)
	got = buy(a, "Swim", 0)
	check("at somebody else's station", got == "false Far" and Shells.balance(a) == price and levels(b) == "0 0 0", got)
	to(a, "Swim")
	local odd = ""
	for _, try in { { "Swim", 1 }, { "Swim", -1 }, { "Swim", 0 / 0 }, { "Swim", "0" }, { "Swim", nil }, { "Nothing", 0 }, { nil, 0 }, { { "Swim" }, 0 }, { "Swim", math.huge } } do
		odd ..= buy(a, try[1], try[2]) .. ", "
	end
	check("nonsense requests change nothing", Shells.balance(a) == price and levels(a) == "0 0 0" and not odd:find("true"), odd)
	Shells.add(a, 100000)
	got = buy(a, "Strength", 0)
	check("not unlocked yet", got == "false Locked" and levels(a) == "0 0 0", got)
	a:SetAttribute("CarriedEgg", "Test Egg")
	got = buy(a, "Swim", 0)
	a:SetAttribute("CarriedEgg", nil)
	check("not with an egg in the hands", got == "false Hands" and levels(a) == "0 0 0", got)

	-- buying
	local held = Shells.balance(a)
	task.wait(0.4)
	got = tell(a, "rush", "Swim", 0, 12)
	check("twelve requests at once buy one level", levels(a) == "0 1 0" and Shells.balance(a) == held - price, got, "paid", held - Shells.balance(a))
	check("the level works at once", a:GetAttribute("SwimSpeedMultiplier") == 1.02 and a:GetAttribute("UpgradeSwim") == 1 and b:GetAttribute("SwimSpeedMultiplier") == nil, a:GetAttribute("SwimSpeedMultiplier"))
	held = Shells.balance(a)
	task.wait(0.4)
	got = tell(a, "rush", "Swim", 1, 12, 0.3)
	check("the same request again and again buys one more", levels(a) == "0 2 0" and Shells.balance(a) == held - Config.price("Swim", 1), got)

	-- both at the same moment
	to(b, "Capacity")
	to(a, "Capacity")
	Shells.add(b, 5000)
	held = { Shells.balance(a), Shells.balance(b) }
	local left, said = 2, {}
	for i, player in { a, b } do
		task.spawn(function()
			said[i] = tell(player, "buy", "Capacity", 0)
			left -= 1
		end)
	end
	repeat
		task.wait()
	until left == 0
	local room = Config.price("Capacity", 0)
	check("both buy room at the same moment", said[1] == "true 1" and said[2] == "true 1" and Shells.balance(a) == held[1] - room and Shells.balance(b) == held[2] - room and levels(b) == "1 0 0", said[1], said[2])
	check("levels and speed stay apart", a:GetAttribute("UpgradeSwim") == 2 and b:GetAttribute("UpgradeSwim") == 0, levels(a), "|", levels(b))

	-- eight creatures now, not nine
	local eggs = { "SunstripeEgg", "AnemoneEgg", "CoralEgg", "ShellEgg" }
	local ids = {}
	for i = 1, 9 do
		ids[i] = made(b, eggs[i % 4 + 1], if i == 3 then "Large" else "Small", ({ "Normal", "Golden", "Rainbow" })[i % 3 + 1])
	end
	local answers = ""
	for i = 1, 9 do
		answers ..= put(b, ids[i]) .. ", "
	end
	local n, all = placed(b)
	check("level 2 holds eight and refuses the ninth", n == 8 and all == 9 and answers:find("false Full", 1, true) ~= nil, n, "placed of", all, answers)

	-- bought and gone in the same moment, back in another reef
	Shells.add(b, Config.price("Capacity", 1) + 123)
	to(b, "Capacity")
	task.wait(1)
	held = Shells.balance(b)
	got = tell(b, "buy", "Capacity", 1)
	local was, home, balance, spent = record(b), Bases.getBase(b), Shells.balance(b), Upgrades.export(b).spent
	local saved = gone(b)
	local kept = data(saved)
	local waited = 0
	for _, amount in kept.income.earned do
		waited += amount
	end
	check("bought and left at once: level and Shells are saved together", got == "true 2" and kept.upgrades.levels.Capacity == 2 and kept.economy.shells == balance and balance == held - Config.price("Capacity", 1), got, "Shells", kept.economy.shells, "level", kept.upgrades.levels.Capacity)
	b = rejoin(saved, a, home)
	local fine, words = same(was, record(b))
	check("back in another reef: every creature the same", fine and Bases.getBase(b) ~= home, words, home.model.Name, "->", Bases.getBase(b).model.Name)
	-- The diver appears near some creatures and collects from those at once, so only the sum can be compared.
	check("levels, money and room are back", levels(b) == "2 0 0" and Shells.balance(b) >= balance and Upgrades.export(b).spent == spent and Bag.export(b) and b:GetAttribute("UpgradeCapacity") == 2, levels(b), Shells.balance(b))
	local waitsNow = Shells.balance(b) - balance
	for _, item in Bag.list(b) do
		waitsNow += Income.earned(b, item.id) or 0
	end
	check("what was waiting to be collected is still there", waited > 0 and waitsNow >= waited - 0.01, ("%.1f saved, %.1f there now"):format(waited, waitsNow))

	-- leaving while the request is on its way: either everything or nothing
	for i = 1, 3 do
		to(b, "Swim")
		pay(b, "Swim", i - 1)
		task.wait(0.3)
		local before, paid = Shells.balance(b), Upgrades.export(b).spent
		tell(b, "fire", "Swim", i - 1)
		if i == 2 then
			task.wait() -- one just before the request is handled, one at the same time, one after
		elseif i == 3 then
			task.wait(0.1)
		end
		saved = gone(b)
		kept = data(saved)
		local level = kept.upgrades.levels.Swim or 0
		local bought = level == i
		check(`left during a purchase ({i})`, kept.economy.shells + (kept.upgrades.spent - paid) >= before and kept.economy.shells >= 0 and (if bought then kept.upgrades.spent == paid + Config.price("Swim", i - 1) else kept.upgrades.spent == paid), if bought then "bought" else "not bought", "Shells", before, "->", kept.economy.shells)
		if not bought then -- so that the next one starts from level i
			saved = edit(saved, function(d)
				d.upgrades.levels.Swim = i
			end)
		end
		b = rejoin(saved, a)
	end

	-- again and again
	was = record(b)
	local text = levels(b)
	balance = Shells.balance(b)
	local good = true
	for _ = 1, 3 do
		b = rejoin(gone(b), a)
		fine, words = same(was, record(b))
		good = good and fine and levels(b) == text and Shells.balance(b) >= balance
		balance = Shells.balance(b)
	end
	check("three more visits change nothing", good, words, levels(b), Shells.balance(b))

	-- less room than creatures: a level taken away
	saved = edit(gone(b), function(d)
		d.upgrades.levels.Capacity = 0
	end)
	b = rejoin(saved, a)
	n, all = placed(b)
	check("less room: six placed, the others in the bag, none lost", n == 6 and all == 9, n, "placed of", all)
	saved = edit(gone(b), function(d)
		d.upgrades.levels.Capacity = 2
	end)
	b = rejoin(saved, a)
	for _, id in ids do
		if not Bag.get(b, id).placed then
			put(b, id)
		end
	end
	n, all = placed(b)
	check("more room again: they can be put back", n == 9 and all == 9, n, "placed of", all)

	-- a profile from before there were upgrades
	saved = edit(gone(b), function(d)
		d.upgrades, d.guide = nil, nil
		for i, item in d.inventory.items do
			if i > 6 then
				item.placed, item.placement = false, nil
			end
		end
	end)
	balance = data(saved).economy.shells
	b = rejoin(saved, a)
	check("an older profile starts at the lowest levels and keeps the rest", levels(b) == "0 0 0" and Shells.balance(b) >= balance and select(2, placed(b)) == 9 and placed(b) == 6 and b:GetAttribute("GuideStep") == nil, levels(b), Shells.balance(b))

	-- damaged levels
	saved = edit(gone(b), function(d)
		d.upgrades = { version = 1, levels = { Capacity = 99, Swim = -4, Strength = "many", Later = 2 }, spent = "x" }
	end)
	b = rejoin(saved, a)
	check("damaged levels cannot give anything beyond the highest", b:GetAttribute("UpgradeCapacity") == 5 and b:GetAttribute("UpgradeSwim") == 0 and b:GetAttribute("UpgradeStrength") == 0 and b:GetAttribute("SwimSpeedMultiplier") == nil and Upgrades.export(b).levels.Later == 2)
	to(b, "Capacity")
	Shells.add(b, 1e7)
	held = Shells.balance(b)
	got = buy(b, "Capacity", 5)
	check("nothing is charged at the highest level", got == "false Max" and Shells.balance(b) == held, got)

	-- twenty living there
	for i = 1, 11 do
		ids[#ids + 1] = made(b, eggs[i % 4 + 1], "Small", "Normal")
	end
	for _, id in ids do
		if not Bag.get(b, id).placed then
			put(b, id)
		end
	end
	n, all = placed(b)
	check("twenty placed at the highest level", n == 20 and all == 20, n, "of", all)
	was, home = record(b), Bases.getBase(b)
	b = rejoin(gone(b), a, home)
	fine, words = same(was, record(b))
	check("a profile with twenty comes back whole, in another reef", fine and placed(b) == 20 and Bases.getBase(b) ~= home, words, placed(b), "placed")
	check("the other player was never touched", levels(a) == "1 2 0" and Shells.balance(a) >= 0 and select(2, placed(a)) == 0, levels(a), Shells.balance(a))

	-- switched off
	workspace:SetAttribute("SeaEggUpgrades", false)
	got = buy(b, "Capacity", 5)
	check("switched off, nothing can be bought", got == "false Closed", got)
	b = rejoin(gone(b), a)
	check("switched off, levels do nothing but stay saved", b:GetAttribute("UpgradeCapacity") == nil and Upgrades.export(b).levels.Capacity == 99 and select(2, placed(b)) == 20)
	workspace:SetAttribute("SeaEggUpgrades", nil)
	check("the steps cannot be ended by asking", Guide.Done == 9 and a:GetAttribute("GuideStep") == 1)
	note("FIRST CLIENT", tell(a, "errors"))
	note("LAST CLIENT", tell(b, "errors"))
end)
if not ok then
	check("the test itself", false, problem)
end
local messages = {}
for _, message in game:GetService("LogService"):GetLogHistory() do
	if message.messageType == Enum.MessageType.MessageError or message.messageType == Enum.MessageType.MessageWarning then
		table.insert(messages, string.sub(message.message, 1, 200))
	end
end
note("SERVER", #messages, "errors or warnings", table.concat(messages, "\n"))
note(passed, "PASSED,", failed, "FAILED")
Test:EndTest(table.concat(out, "\n"))
]====]
local CLIENT = [====[
if not game:GetService("RunService"):IsStudio() then
	return
end
local ask = game.ReplicatedStorage:WaitForChild("ZZ_Ask", 20)
if not ask then
	return
end
local remotes = game.ReplicatedStorage.SeaEgg.Remotes
local function answer(...)
	local got = table.pack(...)
	local text = tostring(got[1])
	for i = 2, got.n do
		text ..= if got[i] ~= nil then " " .. tostring(got[i]) else ""
	end
	return text
end
local does = {}
function does.place(id, x, z, yaw)
	return answer(remotes.PlaceItem:InvokeServer(id, x, z, yaw))
end
function does.buy(id, level)
	return answer(remotes.BuyUpgrade:InvokeServer(id, level))
end
function does.fire(id, level) -- and do not wait for the answer
	task.spawn(function()
		remotes.BuyUpgrade:InvokeServer(id, level)
	end)
	return true
end
function does.rush(id, level, times, gap)
	local yes, open, words = 0, times, {}
	for _ = 1, times do
		task.spawn(function()
			local ok, why = remotes.BuyUpgrade:InvokeServer(id, level)
			yes += if ok then 1 else 0
			words[tostring(why)] = (words[tostring(why)] or 0) + 1
			open -= 1
		end)
		if gap then
			task.wait(gap)
		end
	end
	while open > 0 do
		task.wait()
	end
	local text = yes .. " accepted:"
	for why, n in words do
		text ..= ` {why} x{n}`
	end
	return text
end
function does.errors()
	local list, pictures = {}, 0
	for _, message in game:GetService("LogService"):GetLogHistory() do
		if message.messageType == Enum.MessageType.MessageError or message.messageType == Enum.MessageType.MessageWarning then
			if string.find(message.message, "No asset content representation", 1, true) then
				pictures += 1
			else
				list[#list + 1] = string.sub(message.message, 1, 200)
			end
		end
	end
	return #list .. " errors or warnings, and " .. pictures .. " notes about pictures\n" .. table.concat(list, "\n")
end
ask.OnClientInvoke = function(what, ...)
	return does[what](...)
end
]====]
return function()
	assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning(), "Edit mode only")
	assert(game.PlaceId == 94619572429072, "the development place only")
	local kept = workspace:GetAttribute("SeaEggStore")
	workspace:SetAttribute("SeaEggStore", "Mock")
	for _, switch in { "SeaEggCapacity", "SeaEggUpgrades", "SeaEggPriceScale" } do
		workspace:SetAttribute(switch, nil) -- the real rules
	end
	local server = Instance.new("Script")
	server.Name = "ZZ_TwoPlayers"
	server.Source = SERVER
	server.Parent = game.ServerScriptService
	local client = Instance.new("LocalScript")
	client.Name = "ZZ_TwoPlayersClient"
	client.Source = CLIENT
	client.Parent = game.StarterPlayer.StarterPlayerScripts
	local ok, result = pcall(function()
		return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "SeaEggProgression")
	end)
	server:Destroy()
	client:Destroy()
	workspace:SetAttribute("SeaEggStore", kept)
	return tostring(result), ok
end
