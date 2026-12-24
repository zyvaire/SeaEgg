-- Development only: plays the whole game with two REAL Studio clients on one server and says what happened. Never part of it.
-- Put it in ServerStorage as the ModuleScript ZZ_TwoPlayerTest and run require(ServerStorage.ZZ_TwoPlayerTest:Clone())() in
-- EDIT. It takes about eight minutes, opens two client windows, and returns one line per check. Its two scripts are removed
-- again when it ends. Remove the module with tools/RemoveCrowdTest.luau before saving.
-- Locks: Studio's Edit mode only, the development place only, and Mock storage only.
local SERVER = [====[
local Test = game:GetService("StudioTestService")
local known, args = pcall(function()
	return Test:GetTestArgs()
end)
if not known or args ~= "SeaEggTwoPlayers" or not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("SeaEggStore") ~= "Mock" then
	return
end
local Players = game:GetService("Players")
local folder = game.ServerScriptService.SeaEgg
local shared = game.ReplicatedStorage.SeaEgg
local Data, Bag, Bases, Rolls, Shells, Creatures = require(folder.PlayerDataService), require(folder.InventoryService), require(folder.BaseService), require(folder.Rolls), require(folder.EconomyService), require(folder.CreatureService)
local Income = require(folder.CreatureIncomeService)
local Biomes = require(shared.BiomeConfig)
local biome
for name in Biomes.Biomes do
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
local function both(a, b)
	local left = 2
	local x, y
	task.spawn(function()
		x = a()
		left -= 1
	end)
	task.spawn(function()
		y = b()
		left -= 1
	end)
	local from = os.clock()
	while left > 0 and os.clock() - from < 30 do
		task.wait()
	end
	return x, y
end

local function egg(player, id, size)
	workspace:SetAttribute("SeaEggForceEgg", id)
	workspace:SetAttribute("SeaEggForceSize", size)
	workspace:SetAttribute("SeaEggForceMutation", "Normal")
	local made = Rolls.egg(biome)
	made.owner = player.UserId
	Bag.add(player, made)
	for _, name in { "Egg", "Size", "Mutation" } do
		workspace:SetAttribute("SeaEggForce" .. name, nil)
	end
	return made.id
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
	return ("%s: %d eggs, %d creatures (%d placed), %d with a wrong owner, %d Shells"):format(player.Name, n.Egg, n.Creature, n.placed, n.wrong, Shells.balance(player))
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
-- Shells in the wallet and in every pile, and how fast they grow.
local function worth(player)
	local sum = Shells.balance(player)
	for _, item in Bag.list(player) do
		sum += if item.kind == "Creature" then Income.earned(player, item.id) else 0
	end
	return math.floor(sum), Income.totalRate(player), workspace:GetServerTimeNow()
end
local function empty(player)
	for _, item in table.clone(Bag.list(player)) do
		Creatures.hide(item.id)
		Bag.take(player, item.id)
	end
end
local function origin(player)
	return Bases.getBase(player).model.Origin.CFrame
end
local function stand(player, at, x, z)
	player.Character:PivotTo(CFrame.lookAt((at * CFrame.new(x, 8, -(z - 13))).Position, (at * CFrame.new(x, 8, -z)).Position))
	task.wait(0.8)
end
local function newest(player, kind)
	local id
	for _, item in Bag.list(player) do
		id = if item.kind == kind and not item.placed then item.id else id
	end
	return id
end
-- Enabled prompts at the Ember nest, so eggs that can be stolen now.
local function free()
	local list = {}
	for _, prompt in workspace:GetDescendants() do
		if prompt:IsA("ProximityPrompt") and prompt.ActionText == "Steal Egg" and math.abs(prompt.Parent.Position.Z - 671) < 9 and prompt.Parent.Position.X > 0 then
			table.insert(list, prompt)
		end
	end
	return list
end
local function awaitNest()
	local from = os.clock()
	while os.clock() - from < 45 do
		for _, prompt in free() do
			if prompt.Enabled then
				return prompt
			end
		end
		task.wait(0.3)
	end
	return nil
end
local function ready(player)
	local from = os.clock()
	while not (Data.isReady(player) and player.Character and Bases.getBase(player)) and os.clock() - from < 60 do
		task.wait(0.1)
	end
	task.wait(4)
end
local function gone(player)
	local name = player.UserId
	player:Kick("test")
	local from = os.clock()
	while Players:GetPlayerByUserId(name) and os.clock() - from < 10 do
		task.wait(0.1)
	end
	task.wait(3)
	return Data.adapter.records["User_" .. name], name
end
-- Test clients never come back under the same id, so the next one to join is handed the record of the one who left. It goes
-- through the real load, and out through the real save.
local function rejoin(record, before)
	Data.adapter.before = function(key)
		if not Data.adapter.records[key] then
			Data.adapter.records[key] = record
		end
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
	task.wait(4)
	local A, B = origin(a), origin(b)
	check("own reefs", Bases.getBase(a) ~= Bases.getBase(b), Bases.getBase(a).model.Name, Bases.getBase(b).model.Name)
	check("store", Data.adapter.name == "Mock", Data.adapter.name)
	local clean = tell(a, "things")

	-- one egg, two thieves
	local prompt = awaitNest()
	for i, player in { a, b } do
		player.Character:PivotTo(CFrame.lookAt(prompt.Parent.Position + Vector3.new(i * 4 - 6, 4, -5), prompt.Parent.Position))
	end
	task.wait(1.5)
	local sa, sb = both(function()
		return tell(a, "steal", prompt)
	end, function()
		return tell(b, "steal", prompt)
	end)
	local thief = if a:GetAttribute("CarriedEgg") then a else b
	local other = if thief == a then b else a
	check("two steal one egg", (a:GetAttribute("CarriedEgg") ~= nil) ~= (b:GetAttribute("CarriedEgg") ~= nil), "first:", sa, "second:", sb)
	other.Character:PivotTo(origin(other) * CFrame.new(0, 8, -60))
	tell(thief, "home")
	check("successful escape", count(thief).Egg == 1 and count(other).all == 0 and not thief:GetAttribute("CarriedEgg"), text(thief), "|", text(other))

	-- caught
	prompt = awaitNest()
	local speed = thief:GetAttribute("SwimSpeedMultiplier")
	thief.Character:PivotTo(CFrame.lookAt(prompt.Parent.Position + Vector3.new(0, 4, -5), prompt.Parent.Position))
	task.wait(1.5)
	local took = tell(thief, "steal", prompt)
	from = os.clock()
	while thief:GetAttribute("CarriedEgg") and os.clock() - from < 25 do
		task.wait(0.1)
	end
	task.wait(4)
	local root = thief.Character.HumanoidRootPart
	check("failed escape", string.find(took, "carrying") and count(thief).Egg == 1 and root.Position.Z < 508 and not root.Anchored, took, "caught, now at z", math.floor(root.Position.Z), "anchored", root.Anchored, text(thief))
	check("free to swim after being caught", tell(thief, "swims") and thief:GetAttribute("SwimSpeedMultiplier") == speed, thief:GetAttribute("SwimSpeedMultiplier"), "was", speed)

	-- two hatch at once, one of them in the other's sight
	local ia, ib = newest(thief, "Egg"), egg(other, "LunaraEgg", "Large")
	a, b = thief, other
	A, B = origin(a), origin(b)
	stand(a, A, 0, 55)
	check("placing someone else's egg", tell(b, "place", ia, 0, 55):sub(1, 5) == "false" and count(a).Egg == 1, "refused")
	stand(b, B, 0, 55)
	local pa, pb = both(function()
		return tell(a, "place", ia, 0, 55)
	end, function()
		return tell(b, "place", ib, 0, 55)
	end)
	task.wait(12)
	check("two hatch at once", count(a).Egg == 0 and count(a).Creature == 1 and count(b).Egg == 0 and count(b).Creature == 1, pa, "/", pb, "|", text(a), "|", text(b))

	-- large and titanic
	local big, huge = egg(a, "RiftfangEgg", "Large"), egg(a, "TidecrownEgg", "Titanic")
	stand(a, A, 0, 90)
	local p1 = tell(a, "place", big, 0, 90)
	task.wait(12)
	stand(a, A, 0, 55)
	local p2 = tell(a, "place", huge, 0, 55)
	task.wait(12)
	check("large and titanic eggs", count(a).Egg == 0 and count(a).Creature == 3, p1, "/", p2, text(a))

	-- creatures into both reefs
	local spots = { { 0, 55 }, { -30, 105 }, { 30, 105 }, { -32, 60 }, { 32, 60 }, { 0, 125 }, { 0, 90 } }
	local function settle(player, at)
		for _, item in table.clone(Bag.list(player)) do
			if item.kind == "Creature" and not item.placed then
				for _, spot in spots do
					stand(player, at, spot[1], spot[2])
					if tell(player, "place", item.id, spot[1], spot[2]):sub(1, 4) == "true" then
						break
					end
				end
			end
		end
	end
	settle(a, A)
	settle(b, B)
	task.wait(2)
	check("creatures living in two reefs", count(a).placed == 3 and count(b).placed == 1, text(a), "|", text(b))
	local da, db = tell(a, "creatures"), tell(b, "creatures")
	check("both see all of them", da == 4 and db == 4, da, db)

	-- someone else's creature
	local first
	for _, item in Bag.list(a) do
		first = first or item
	end
	local hers = Shells.balance(b)
	b.Character:PivotTo(A * CFrame.new(first.placement.x, 8, -first.placement.z))
	task.wait(3)
	local picked = tell(b, "pick", first.id)
	check("someone else's creature", picked:sub(1, 5) == "false" and Shells.balance(b) == hers and first.placed, "pick up:", picked, "Shells", hers, "->", Shells.balance(b))
	b.Character:PivotTo(B * CFrame.new(0, 8, -20))
	local mine = Shells.balance(a)
	a.Character:PivotTo(A * CFrame.new(first.placement.x, 8, -first.placement.z))
	task.wait(3)
	local after = Shells.balance(a)
	check("collecting your own", after > mine, mine, "->", after)
	task.wait(0.5)

	-- up and down again
	local spot = first.placement
	stand(a, A, spot.x, spot.z)
	local up = tell(a, "pick", first.id)
	task.wait(0.8)
	local lifted = count(a).placed == 2
	local down = tell(a, "place", first.id, spot.x, spot.z)
	check("pick up and put back", lifted and count(a).placed == 3 and count(a).Creature == 3, up, "/", down, text(a))

	-- full reef, full bag
	for _ = 1, 4 do
		local id = egg(b, "SunstripeEgg", "Small")
		stand(b, B, 0, 55)
		tell(b, "place", id, -30, 60 + count(b).all * 6)
		task.wait(0.4)
	end
	task.wait(10)
	for _ = 1, 8 do
		egg(b, "SunstripeEgg", "Small")
	end
	for _, item in table.clone(Bag.list(b)) do
		if item.kind == "Egg" then
			for x = -36, 36, 12 do
				stand(b, B, x, 40)
				if tell(b, "place", item.id, x, 40):sub(1, 4) == "true" then
					break
				end
			end
			task.wait(7)
		end
	end
	local grid = {}
	for z = 25, 140, 14 do
		for x = -42, 42, 14 do
			table.insert(grid, { x, z })
		end
	end
	local last
	for _, item in table.clone(Bag.list(b)) do
		if item.kind == "Creature" and not item.placed then
			for _, at in grid do
				if (at[2] + at[1]) % 3 ~= 1 then
					b.Character:PivotTo((B * CFrame.new(at[1], 8, -(at[2] - 6))))
					task.wait(0.3)
					last = tell(b, "place", item.id, at[1], at[2])
					if last:sub(1, 4) == "true" or last == "false Full" then
						break
					end
				end
			end
		end
	end
	check("full reef", count(b).placed == 6 and last == "false Full", last, text(b))
	while Bag.hasRoom(b) do
		egg(b, "SunstripeEgg", "Small")
	end
	local full = count(b).all
	prompt = awaitNest()
	b.Character:PivotTo(CFrame.lookAt(prompt.Parent.Position + Vector3.new(0, 4, -5), prompt.Parent.Position))
	task.wait(1.5)
	local refused = tell(b, "steal", prompt)
	check("full bag", refused == "carrying nil" and count(b).all == full, refused, text(b))
	for _, item in table.clone(Bag.list(b)) do
		if item.kind == "Egg" then
			Bag.take(b, item.id)
		end
	end
	check("nothing is in two bags", twice(a, b) == 0 and count(a).wrong + count(b).wrong == 0, twice(a, b))

	-- leaving with an egg in hand
	prompt = awaitNest()
	b.Character:PivotTo(CFrame.lookAt(prompt.Parent.Position + Vector3.new(0, 4, -5), prompt.Parent.Position))
	task.wait(1.2)
	local eggs = #free()
	took = tell(b, "steal", prompt)
	local had, rich = count(b), Shells.balance(b)
	local ids = {}
	for _, item in Bag.list(b) do
		if item.placed then
			ids[item.id] = item.placement.x .. " " .. item.placement.z
		end
	end
	local owned, rate, at = worth(b)
	local record = gone(b)
	task.wait(12)
	check("leaving while carrying", string.find(took, "carrying") and #free() == eggs, took, "eggs in the nest", eggs, "->", #free())
	da = tell(a, "creatures")
	check("their creatures go too", da == 3, da, "left")
	b = rejoin(record, a)
	B = origin(b)
	local same = 0
	for _, item in Bag.list(b) do
		same += if ids[item.id] and item.placed and ids[item.id] == item.placement.x .. " " .. item.placement.z then 1 else 0
	end
	check("rejoin after placing", same == 6 and count(b).all == had.all, same, "of 6 in the same spots", text(b))
	local owns, _, later = worth(b)
	local most = owned + rate * (later - at) + 5
	check("rejoin after collecting", Shells.balance(b) >= rich and owns >= owned and owns <= most, "wallet", rich, "->", Shells.balance(b), "| wallet and piles", owned, "->", owns, "| at most", math.floor(most), "at", rate, "a second")
	da = tell(a, "creatures")
	check("both see them again", da == 9 and tell(b, "creatures") == 9, da)

	-- leaving in the middle of a hatch
	empty(b)
	task.wait(1)
	local before = count(b).all
	local id = egg(b, "VeilwingEgg", "Large")
	stand(b, B, 0, 55)
	a.Character:PivotTo(B * CFrame.new(24, 8, -30))
	local began
	task.spawn(function()
		began = tell(b, "place", id, 0, 55)
	end)
	task.wait(2.2)
	record = gone(b)
	b = rejoin(record, a)
	check("leaving during a hatch", began == "true" and count(b).Egg == 0 and count(b).all == before + 1 and count(b).wrong == 0, began, text(b))
	check("nothing is in two bags at the end", twice(a, b) == 0 and count(a).wrong + count(b).wrong == 0, text(a), "|", text(b))
	a.Character:PivotTo(A * CFrame.new(0, 8, -20))
	empty(a)
	empty(b)
	task.wait(9)
	local now = tell(a, "things")
	check("no effects left behind", now == clean, if now == clean then "the world is as it was" else "before: " .. clean .. " after: " .. now)
	check("everyone can swim", tell(a, "swims") and tell(b, "swims"))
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
local V = Vector3.new
local function answer(...)
	local got = table.pack(...)
	return tostring(got[1]) .. (if got[2] ~= nil then " " .. tostring(got[2]) else "")
end
local does = {}
function does.place(id, x, z)
	return answer(remotes.PlaceItem:InvokeServer(id, x, z, 0))
end
function does.pick(id)
	return answer(remotes.PickUpCreature:InvokeServer(id))
end
function does.steal(prompt)
	if not prompt.Enabled then
		return "prompt off"
	end
	prompt:InputHoldBegin()
	task.wait(0.9)
	prompt:InputHoldEnd()
	task.wait(0.4)
	return "carrying " .. tostring(player:GetAttribute("CarriedEgg"))
end
function does.home()
	local root = player.Character.HumanoidRootPart
	local from = os.clock()
	for _, point in { V(50, 82, 630), V(12, 82, 560), V(8, 80, 500) } do
		while (root.Position - point).Magnitude > 2 and os.clock() - from < 25 do
			local dt = task.wait()
			local d = point - root.Position
			root.CFrame = CFrame.lookAt(root.Position + d.Unit * math.min(d.Magnitude, 24 * dt), point + d)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	task.wait(1.5)
	return true
end
-- Pushes the diver with the game's own mover and sees whether they get anywhere.
function does.swims()
	local character = player.Character
	local root = character.HumanoidRootPart
	local mover = root:FindFirstChildWhichIsA("LinearVelocity", true) or character:FindFirstChildWhichIsA("LinearVelocity", true)
	return not root.Anchored and mover ~= nil and mover.Enabled
end
function does.creatures()
	local folder = player.PlayerScripts.Collection
	local n = 0
	for _, amount in require(folder.CreatureView).census() do
		n += amount
	end
	for level, amount in require(folder.Exotics.ExoticView).census() do
		n += if type(level) == "number" then amount else 0
	end
	return n
end
-- What is in the world besides divers and creatures, to compare before and after.
function does.things()
	local names = {}
	for _, thing in workspace:GetChildren() do
		local name = thing.Name
		if not game.Players:GetPlayerFromCharacter(thing) and not thing:IsA("Camera") and not thing:IsA("Terrain") then
			local inside = if string.find(name, "Hatch") or string.find(name, "Effect") then #thing:GetChildren() else ""
			names[#names + 1] = name .. inside
		end
	end
	table.sort(names)
	return table.concat(names, ",")
end
function does.errors()
	local list = {}
	for _, message in game:GetService("LogService"):GetLogHistory() do
		if message.messageType == Enum.MessageType.MessageError or message.messageType == Enum.MessageType.MessageWarning then
			list[#list + 1] = string.sub(message.message, 1, 200)
		end
	end
	return #list .. " errors or warnings\n" .. table.concat(list, "\n")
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
	workspace:SetAttribute("SeaEggCapacity", 6) -- its reefs are counted for the limit every player has now
	local server = Instance.new("Script")
	server.Name = "ZZ_TwoPlayers"
	server.Source = SERVER
	server.Parent = game.ServerScriptService
	local client = Instance.new("LocalScript")
	client.Name = "ZZ_TwoPlayersClient"
	client.Source = CLIENT
	client.Parent = game.StarterPlayer.StarterPlayerScripts
	local ok, result = pcall(function()
		return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "SeaEggTwoPlayers")
	end)
	server:Destroy()
	client:Destroy()
	workspace:SetAttribute("SeaEggStore", kept)
	workspace:SetAttribute("SeaEggCapacity", limit)
	return tostring(result), ok
end
