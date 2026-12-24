-- Development only: two REAL Studio clients on one server, for large collections (Task 12K). Never part of the game.
-- Full reefs, moving, storing, other people's creatures, bad requests, leaving at awkward moments and coming back, also to a
-- different reef. Stealing and being caught are in tools/TestTwoPlayers.luau.
-- Put it in ServerStorage as the ModuleScript ZZ_TwoCollections and run require(ServerStorage.ZZ_TwoCollections:Clone())() in
-- EDIT. It takes about four minutes and returns one line per check. Remove it with tools/RemoveCrowdTest.luau before saving.
-- Locks: Studio's Edit mode only, the development place only, and Mock storage only.
local SERVER = [====[
local Test = game:GetService("StudioTestService")
local known, args = pcall(function()
	return Test:GetTestArgs()
end)
if not known or args ~= "SeaEggCollections" or not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("SeaEggStore") ~= "Mock" then
	return
end
local Players = game:GetService("Players")
local folder = game.ServerScriptService.SeaEgg
local shared = game.ReplicatedStorage.SeaEgg
local Data, Bag, Bases, Rolls, Shells, Creatures = require(folder.PlayerDataService), require(folder.InventoryService), require(folder.BaseService), require(folder.Rolls), require(folder.EconomyService), require(folder.CreatureService)
local Rules, Capacity = require(shared.PlacementRules), require(shared.ReefCapacity)
local MOST = Capacity.limit()
local biome
for name in require(shared.BiomeConfig).Biomes do
	biome = biome or name
end
local ask = Instance.new("RemoteFunction")
ask.Name = "ZZ_Ask"
ask.Parent = game.ReplicatedStorage

local out, failed = {}, 0
local function note(...)
	local words = table.pack(...)
	for i = 1, words.n do
		words[i] = tostring(words[i])
	end
	table.insert(out, table.concat(words, " "))
end
local function check(name, ok, ...)
	failed += if ok then 0 else 1
	note(if ok then "PASS " else "FAIL ", name, "|", ...)
end
local function tell(player, ...)
	return ask:InvokeClient(player, ...)
end
local function made(player, id, size, mutation, hatched)
	for name, value in { Egg = id, Size = size, Mutation = mutation or "Normal" } do
		workspace:SetAttribute("SeaEggForce" .. name, value)
	end
	local item = Rolls.egg(biome)
	item = if hatched then Rolls.hatch(item) else item
	item.owner = player.UserId
	Bag.add(player, item)
	for _, name in { "Egg", "Size", "Mutation" } do
		workspace:SetAttribute("SeaEggForce" .. name, nil)
	end
	return item.id
end
local function count(player)
	local n = { Egg = 0, Creature = 0, placed = 0, wrong = 0, all = 0 }
	for _, item in Bag.list(player) do
		n[item.kind] += 1
		n.all += 1
		n.placed += if item.placed then 1 else 0
		n.wrong += if item.owner ~= player.UserId then 1 else 0
	end
	return n
end
local function text(player)
	local n = count(player)
	return ("%s: %d eggs, %d creatures (%d placed), %d with a wrong owner"):format(player.Name, n.Egg, n.Creature, n.placed, n.wrong)
end
local function twice(...)
	local seen, n = {}, 0
	for _, player in { ... } do
		for _, item in Bag.list(player) do
			n += if seen[item.id] then 1 else 0
			seen[item.id] = true
		end
	end
	return n
end
local function origin(player)
	return Bases.getBase(player).model.Origin.CFrame
end
local function stand(player, x, z)
	player.Character:PivotTo(origin(player) * CFrame.new(x, 9, -z))
	task.wait(0.4)
end
-- Everything worth keeping about every creature, as text.
local function record(player)
	local list = {}
	for _, item in Bag.list(player) do
		local p = item.placement
		list[item.id] = if item.kind == "Creature" then ("%s %s %s %s %.4f %s %s"):format(item.species, item.rarity, item.mutation, item.size, item.weight, tostring(item.income), if p then ("%.3f %.3f %.2f lane %s"):format(p.x, p.z, p.yaw, tostring(p.lane)) else "bag") else "egg"
	end
	return list
end
local function same(before, after)
	local n, all = 0, 0
	for id, line in before do
		all += 1
		n += if after[id] == line then 1 else 0
	end
	return n, all
end
local function spotFor(player, id, random)
	local item = Bag.get(player, id)
	local ground = Rules.survey(Bases.getBase(player).model)
	local circles = Creatures.circles(player, id)
	for _ = 1, 3000 do
		local x, z, yaw = random:NextNumber(-45, 45), random:NextNumber(14, 110), math.floor(random:NextNumber(0, 360))
		local body = Rules.body("Creature", item.species, item.size, x, z, yaw)
		if Rules.clearance(ground, x, z, circles, body.dx, body.dz) > body.r + 0.01 then
			return x, z, yaw
		end
	end
	return nil
end
local function ready(player)
	local from = os.clock()
	while not (Data.isReady(player) and player.Character and Bases.getBase(player)) and os.clock() - from < 60 do
		task.wait(0.1)
	end
	task.wait(3)
end
local function gone(player)
	local name = player.UserId
	player:Kick("test")
	local from = os.clock()
	while Players:GetPlayerByUserId(name) and os.clock() - from < 10 do
		task.wait(0.1)
	end
	task.wait(2.5)
	return Data.adapter.records["User_" .. name]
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
	local from = os.clock()
	local back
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

local ok, problem = pcall(function()
	local from = os.clock()
	while #Players:GetPlayers() < 2 and os.clock() - from < 90 do
		task.wait(0.2)
	end
	local a, b = Players:GetPlayers()[1], Players:GetPlayers()[2]
	ready(a)
	ready(b)
	check("own reefs, mock store", Bases.getBase(a) ~= Bases.getBase(b) and Data.adapter.name == "Mock", Bases.getBase(a).model.Name, Bases.getBase(b).model.Name)
	local random = Random.new(12)

	-- both fill their reefs at the same time, by the game's own requests
	local eggs = { "SunstripeEgg", "AnemoneEgg", "CoralEgg", "ShellEgg", "StingEgg", "CrownEgg", "PrismEgg" }
	local looks = { "Normal", "Golden", "Normal", "Abyssal", "Silver", "Rainbow", "Diamond" }
	local sizes = { "Normal", "Small", "Large", "Normal", "Huge", "Small", "Titanic" }
	local refusedOnce = {}
	local function fill(player)
		for i = 1, MOST do
			local giant = i % 7 == 0
			local id = made(player, if giant then ({ "RiftfangEgg", "TidecrownEgg", "VeilwingEgg", "LunaraEgg" })[i // 7 % 4 + 1] else eggs[i % #eggs + 1], if giant then "Small" else sizes[i % #sizes + 1], looks[i % #looks + 1], true)
			for _ = 1, 4 do
				local x, z, yaw = spotFor(player, id, random)
				stand(player, x, z)
				local got = tell(player, "place", id, x, z, yaw)
				if got == "true" then
					break
				end
				refusedOnce[got] = (refusedOnce[got] or 0) + 1
			end
		end
	end
	local left = 2
	for _, player in { a, b } do
		task.spawn(function()
			fill(player)
			left -= 1
		end)
	end
	repeat
		task.wait(0.1)
	until left == 0
	local words = ""
	for why, n in refusedOnce do
		words ..= ` {why} x{n}`
	end
	check("two reefs filled at once", count(a).placed == MOST and count(b).placed == MOST, text(a), "|", text(b), "| refused on the way:", words)
	local extra = made(b, "SunstripeEgg", "Small", "Normal", true)
	local x, z = spotFor(b, extra, random)
	stand(b, x, z)
	local got = tell(b, "place", extra, x, z, 0)
	check("one more is refused and stays in the bag", got == "false Full" and Bag.get(b, extra) ~= nil and not Bag.get(b, extra).placed, got)
	task.wait(3)
	local da, db = tell(a, "creatures"), tell(b, "creatures")
	check("both see all of them", da == 2 * MOST and db == 2 * MOST, da, db)

	-- moving
	local first, second
	for _, item in Bag.list(a) do
		if item.placed and item.species ~= "Lunara" and not first then
			first = item
		elseif item.placed and item.placement.lane then
			second = item
		end
	end
	for _, item in { first, second } do
		local lane = item.placement.lane
		x, z = spotFor(a, item.id, random)
		stand(a, x, z)
		got = tell(a, "move", item.id, x, z, 123)
		task.wait(1)
		local seen = tell(b, "where", item.id)
		check(`moving a {item.species}`, got == "true" and math.abs(item.placement.x - x) < 0.01 and item.placement.yaw == 123 and item.placement.lane == lane and seen == ("%.1f %.1f 123"):format(x, z), got, "the other player sees it at", seen)
	end

	-- somebody else's
	local spot = first.placement
	b.Character:PivotTo(origin(a) * CFrame.new(spot.x, 9, -spot.z))
	task.wait(2.5)
	local held = Shells.balance(b)
	local t1 = tell(b, "move", first.id, 0, 60, 0)
	task.wait(0.3)
	local t2 = tell(b, "pick", first.id, true)
	task.wait(0.3)
	local t3 = tell(b, "place", first.id, 0, 60, 0)
	check("someone else's creature", t1 == "false" and t2 == "false" and t3 == "false" and first.placed and first.placement == spot and Shells.balance(b) == held, "move", t1, "store", t2, "place", t3, "Shells", held, "->", Shells.balance(b))
	stand(a, spot.x, spot.z)
	local mine = Shells.balance(a)
	stand(a, spot.x, spot.z + 40)
	stand(a, spot.x, spot.z)
	task.wait(1)
	check("collecting your own", Shells.balance(a) > 0 and Shells.balance(a) >= mine, mine, "->", Shells.balance(a))

	-- both at once, as fast as they can
	local kept = { count(a).all, count(b).all }
	left = 2
	for _, player in { a, b } do
		stand(player, 0, 62)
		task.spawn(function()
			note("     ", player.Name, tell(player, "spam", 6))
			left -= 1
		end)
	end
	repeat
		task.wait(0.1)
	until left == 0
	task.wait(0.5)
	check("fast repeated requests", count(a).all == kept[1] and count(b).all == kept[2] and twice(a, b) == 0 and count(a).wrong + count(b).wrong == 0 and count(a).placed <= MOST, text(a), "|", text(b))

	-- hatching into a full reef
	local before = count(a).all
	local pair = { made(a, "SunstripeEgg", "Small"), made(b, "RiftfangEgg", "Large") }
	left = 2
	for i, player in { a, b } do
		task.spawn(function()
			local hatched = "no room"
			for hx = -40, 40, 8 do
				for hz = 24, 104, 8 do
					if hatched ~= "true" then
						stand(player, hx, hz)
						hatched = tell(player, "place", pair[i], hx, hz, 0)
					end
				end
			end
			note("     ", player.Name, "hatch", hatched)
			left -= 1
		end)
	end
	repeat
		task.wait(0.1)
	until left == 0
	task.wait(9)
	check("hatching into a full reef keeps the creature", count(a).all == before + 1 and count(a).Egg == 0 and count(b).Egg == 0 and twice(a, b) == 0, text(a), "|", text(b))

	-- moved, and gone at once. Back in a different reef
	local last
	for _, item in Bag.list(b) do
		last = if item.placed then item else last
	end
	x, z = spotFor(b, last.id, random)
	stand(b, x, z)
	got = tell(b, "move", last.id, x, z, 77)
	local was, home = record(b), Bases.getBase(b)
	local saved = gone(b)
	check("their creatures leave with them", tell(a, "creatures") == count(a).placed, tell(a, "creatures"), "left")
	b = rejoin(saved, a, home)
	local n, all = same(was, record(b))
	check("moved, left at once, back in another reef", got == "true" and n == all and Bases.getBase(b) ~= home and count(b).placed == MOST and string.find(record(b)[last.id], "77.00", 1, true) ~= nil, n, "of", all, "identical", home.model.Name, "->", Bases.getBase(b).model.Name, text(b))
	task.wait(3)
	check("both see them again", tell(a, "creatures") == 2 * MOST and tell(b, "creatures") == 2 * MOST, tell(a, "creatures"), tell(b, "creatures"))

	-- gone while looking for a spot, with a placing request on its way
	local loose
	for _, item in Bag.list(b) do
		loose = if item.kind == "Creature" and not item.placed then item.id else loose
	end
	Bag.equip(b, loose)
	stand(b, 0, 60)
	tell(b, "lift")
	task.wait(1)
	was = record(b)
	saved = gone(b)
	b = rejoin(saved, a)
	n, all = same(was, record(b))
	check("left while moving a creature", n == all and count(b).placed == MOST, n, "of", all, "identical", text(b))

	-- gone in the middle of a hatch
	before = count(b).all
	local id = made(b, "VeilwingEgg", "Large")
	local began = "no room"
	for hx = -40, 40, 8 do
		for hz = 24, 104, 8 do
			if began ~= "true" then
				stand(b, hx, hz)
				began = tell(b, "place", id, hx, hz, 0)
			end
		end
	end
	task.wait(1.5)
	saved = gone(b)
	b = rejoin(saved, a)
	check("left during a hatch", began == "true" and count(b).Egg == 0 and count(b).all == before + 1 and count(b).wrong == 0, began, text(b))

	-- a save with 20 opened while the limit is six again, then with 20 allowed
	was = record(b)
	saved = gone(b)
	workspace:SetAttribute("SeaEggCapacity", 6)
	b = rejoin(saved, a)
	check("20 placed, limit back to six", count(b).placed == 6 and count(b).all == before + 1, text(b))
	workspace:SetAttribute("SeaEggCapacity", 20)
	saved = gone(b)
	b = rejoin(saved, a)
	check("and allowed again: six placed, all owned", count(b).placed == 6 and count(b).all == before + 1, text(b))
	check("nothing is in two bags at the end", twice(a, b) == 0 and count(a).wrong + count(b).wrong == 0)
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
note(failed, "FAILED")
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
local player = game.Players.LocalPlayer
local folder = player.PlayerScripts:WaitForChild("Collection")
local tags = game:GetService("CollectionService")
local function answer(...)
	local got = table.pack(...)
	return tostring(got[1]) .. (if got[2] ~= nil then " " .. tostring(got[2]) else "")
end
local does = {}
function does.place(id, x, z, yaw)
	return answer(remotes.PlaceItem:InvokeServer(id, x, z, yaw))
end
function does.move(id, x, z, yaw)
	return answer(remotes.MoveCreature:InvokeServer(id, x, z, yaw))
end
function does.pick(id, store)
	return answer(remotes.PickUpCreature:InvokeServer(id, store))
end
local function mine()
	local list = {}
	for _, part in tags:GetTagged("SeaEggCreature") do
		if part:GetAttribute("Owner") == player.UserId then
			table.insert(list, part)
		end
	end
	return list
end
-- What a click on the Move prompt does.
function does.lift()
	require(folder.Placement).move(mine()[1])
	return true
end
function does.where(id)
	for _, part in tags:GetTagged("SeaEggCreature") do
		if part:GetAttribute("ItemId") == id then
			return ("%.1f %.1f %d"):format(part:GetAttribute("X"), part:GetAttribute("Z"), part:GetAttribute("Yaw"))
		end
	end
	return "nowhere"
end
-- Moves, stores and places at random, several at the same moment, without waiting for answers.
function does.spam(seconds)
	local random, sent, yes, open, from = Random.new(player.UserId), 0, 0, 0, os.clock()
	local ids = {}
	for _, part in mine() do
		table.insert(ids, part:GetAttribute("ItemId"))
	end
	while os.clock() - from < seconds do
		for _ = 1, 3 do
			local id = ids[random:NextInteger(1, #ids)]
			local x, z, yaw = random:NextNumber(-45, 45), random:NextNumber(14, 110), random:NextNumber(0, 360)
			local what = random:NextInteger(1, 3)
			sent += 1
			open += 1
			task.spawn(function()
				local ok = if what == 1 then remotes.MoveCreature:InvokeServer(id, x, z, yaw) elseif what == 2 then remotes.PickUpCreature:InvokeServer(id, true) else remotes.PlaceItem:InvokeServer(id, x, z, yaw)
				yes += if ok then 1 else 0
				open -= 1
			end)
		end
		task.wait(0.03)
	end
	while open > 0 do
		task.wait()
	end
	-- and back to a full reef
	for _ = 1, 400 do
		local inside = {}
		for _, part in mine() do
			inside[part:GetAttribute("ItemId")] = true
		end
		local id
		for _, one in ids do
			id = if inside[one] then id else one
		end
		if not id then
			break
		end
		remotes.PlaceItem:InvokeServer(id, random:NextNumber(-45, 45), random:NextNumber(14, 110), random:NextNumber(0, 360))
		task.wait(0.17)
	end
	return ("%d requests, %d accepted, %d placed again"):format(sent, yes, #mine())
end
function does.creatures()
	return #tags:GetTagged("SeaEggCreature")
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
	local limit = workspace:GetAttribute("SeaEggCapacity")
	workspace:SetAttribute("SeaEggCapacity", 20) -- without buying the room first
	local server = Instance.new("Script")
	server.Name = "ZZ_TwoPlayers"
	server.Source = SERVER
	server.Parent = game.ServerScriptService
	local client = Instance.new("LocalScript")
	client.Name = "ZZ_TwoPlayersClient"
	client.Source = CLIENT
	client.Parent = game.StarterPlayer.StarterPlayerScripts
	local ok, result = pcall(function()
		return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "SeaEggCollections")
	end)
	server:Destroy()
	client:Destroy()
	workspace:SetAttribute("SeaEggStore", kept)
	workspace:SetAttribute("SeaEggCapacity", limit)
	return tostring(result), ok
end
