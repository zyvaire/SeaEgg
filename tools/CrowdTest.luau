-- Development only: fills reefs with real creature art to measure how much the game can carry. Never part of the game.
-- Put it in ServerStorage as the ModuleScript ZZ_CrowdTest and run require(ServerStorage.ZZ_CrowdTest:Clone())() in EDIT. Start
-- Play, measure, stop, then run tools/RemoveCrowdTest.luau: it has to say 0 before the place is saved.
-- Locks that keep it out of a live server: it is not saved in the place, it only installs in Studio's Edit mode in the
-- development place, both scripts stop at once outside Studio, and nothing starts unless the Workspace attribute SeaEggStore is
-- "Mock", so real records are never loaded or written.
-- The player's own reef is filled through the real inventory. The other seven are SIMULATED: the server shows creatures there
-- with a made-up owner, which draws exactly like a neighbour's but is not a second player's network traffic or input.
local SERVER = [====[
if not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("SeaEggStore") ~= "Mock" then
	script:Destroy()
	return
end
local folder = game.ServerScriptService:WaitForChild("SeaEgg")
local shared = game.ReplicatedStorage.SeaEgg
local Rolls, Bag, Creatures, Bases = require(folder.Rolls), require(folder.InventoryService), require(folder.CreatureService), require(folder.BaseService)
local Items, Rules, Route = require(shared.Items), require(shared.PlacementRules), require(shared.ExoticRoute)
local Eggs, Biomes = require(shared.EggConfig), require(shared.BiomeConfig)
local biome
for name in Biomes.Biomes do
	biome = biome or name
end
local eggOf = {}
for id, kind in Eggs.Eggs do
	eggOf[kind.species] = id
end

local function force(egg, size, mutation)
	workspace:SetAttribute("SeaEggForceEgg", egg)
	workspace:SetAttribute("SeaEggForceSize", size)
	workspace:SetAttribute("SeaEggForceMutation", mutation)
end
local function egg(owner, id, size, mutation)
	force(id, size, mutation)
	local made = Rolls.egg(biome)
	made.owner = owner
	force(nil, nil, nil)
	return made
end
local function creature(owner, species, size, mutation)
	force(eggOf[species], size, mutation)
	local made = Rolls.hatch(Rolls.egg(biome))
	made.owner = owner
	force(nil, nil, nil)
	return made
end

-- What lives in one reef, in order. The spread of sizes is close to SizeConfig's; coloured ones are far more common than in
-- play, because they cost more to draw.
local REEF = { "SunnyPuff", "Clownfish", "SeaTurtle", "Butterflyfish", "Stingray", "RoyalPuffer", "Clownfish", "CrystalPuffer" }
local GIANT = { "Veilwing", "Tidecrown", "Lunara", "Riftfang" }
local SIZE = { "Normal", "Small", "Normal", "Large", "Normal", "Huge", "Normal", "Small", "Large", "Titanic" }
local COLOUR = { "Normal", "Normal", "Golden", "Normal", "Silver", "Normal", "Diamond", "Rainbow", "Normal", "Abyssal" }

local ours = {}
local api = {}
function api.clear(player)
	for _, item in table.clone(Bag.list(player)) do
		Creatures.hide(item.id)
		Bag.take(player, item.id)
	end
	for _, id in ours do
		Creatures.hide(id)
	end
	table.clear(ours)
	return true
end
-- plots: how many reefs, the player's first. each: creatures in each. giants: how many of those may be giants. big: only these
-- sizes for giants. fish: only these sizes for the others.
function api.fill(player, plots, each, giants, big, fish)
	api.clear(player)
	local mine = Bases.getBase(player)
	local list = { mine }
	for _, base in Bases.getBases() do
		if base ~= mine and not base.owner and #list < plots then
			table.insert(list, base)
		end
	end
	local placed, giantsPlaced, short = 0, 0, 0
	for p, base in list do
		local owner = if base == mine then player.UserId else -5000 - base.index
		local random = Random.new(100 + p)
		local ground, circles, swimmers = Rules.survey(base.model), {}, {}
		for i = 1, each do
			local wanted = i <= giants
			local species = if wanted then GIANT[(i + p) % #GIANT + 1] else REEF[(i + p) % #REEF + 1]
			local size = if wanted and big then big[(i + p) % #big + 1] elseif wanted then SIZE[(i * 3 + p) % 4 + 1] elseif fish then fish[(i + p) % #fish + 1] else SIZE[(i * 7 + p) % #SIZE + 1]
			local colour = COLOUR[(i * 3 + p * 2) % #COLOUR + 1]
			local lane = if wanted then Route.find(species, size, swimmers) else nil
			if wanted and not lane then
				size = "Small"
				lane = Route.find(species, size, swimmers)
				if not lane then
					species = REEF[(i + p) % #REEF + 1]
				end
			end
			local item = creature(owner, species, size, colour)
			local done = false
			for _ = 1, 400 do
				local x, z = random:NextNumber(-50, 50), random:NextNumber(5, 138)
				local yaw = random:NextNumber(0, 360)
				local body = Rules.body("Creature", species, size, x, z, yaw)
				if Rules.clearance(ground, x, z, circles, body.dx, body.dz) >= body.r then
					table.insert(circles, body)
					local spot = { x = x, z = z, yaw = yaw, lane = lane }
					if lane then
						table.insert(swimmers, { species = species, size = size, berth = lane })
						giantsPlaced += 1
					end
					if base == mine then
						Bag.add(player, item)
						Bag.setPlacement(player, item.id, spot)
					else
						item.placed, item.placement = true, spot
						table.insert(ours, item.id)
					end
					Creatures.show(base, item)
					done = true
					break
				end
			end
			placed += if done then 1 else 0
			short += if done then 0 else 1
		end
	end
	return ("%d reefs, %d creatures, %d of them giants, %d found no room"):format(#list, placed, giantsPlaced, short)
end
function api.egg(player, id, size, mutation)
	local made = egg(player.UserId, id, size, mutation)
	Bag.add(player, made)
	return made.id
end
-- A creature in the bag, and in the player's hands.
function api.give(player, species, size, mutation)
	local made = creature(player.UserId, species, size, mutation)
	Bag.add(player, made)
	Bag.equip(player, made.id)
	return made.id
end
function api.hold(player, id)
	return Bag.equip(player, id)
end
function api.list(player)
	return Bag.list(player)
end
function api.to(player, at)
	player.Character:PivotTo(at)
	return true
end
function api.force(_, id, size)
	force(id, size, nil)
	return true
end
function api.reset(player)
	player:LoadCharacterAsync()
	return true
end
local call = Instance.new("RemoteFunction")
call.Name = "ZZ_CrowdCall"
call.OnServerInvoke = function(player, what, ...)
	return api[what](player, ...)
end
call.Parent = game.ReplicatedStorage
]====]

local VIEW = [====[
if not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("SeaEggStore") ~= "Mock" then
	return
end
local Run, Stats, Storage = game:GetService("RunService"), game:GetService("Stats"), game:GetService("ReplicatedStorage")
local player = game.Players.LocalPlayer
local call = Storage:WaitForChild("ZZ_CrowdCall")
local Level = require(Storage.SeaEgg.GraphicsLevel)
local V = Vector3.new
local T = {}

------------------------------------------------------------------ measuring
local rec
Run.Heartbeat:Connect(function(dt)
	local r = rec
	if not r then
		return
	end
	table.insert(r.dt, dt * 1000)
	r.cpu += Stats.RenderCPUFrameTime * 1000
	r.gpu += Stats.RenderGPUFrameTime * 1000
	r.beat += Stats.HeartbeatTime * 1000
	r.physics += Stats.PhysicsStepTime * 1000
	r.draw += Stats.SceneDrawcallCount
	r.tri += Stats.SceneTriangleCount
	r.drawMost = math.max(r.drawMost, Stats.SceneDrawcallCount)
	r.triMost = math.max(r.triMost, Stats.SceneTriangleCount)
	r.shade += Stats.ShadowsTriangleCount
	r.got += Stats.DataReceiveKbps
	r.sent += Stats.DataSendKbps
end)
function T.start()
	rec = { dt = {}, cpu = 0, gpu = 0, beat = 0, physics = 0, draw = 0, tri = 0, drawMost = 0, triMost = 0, shade = 0, got = 0, sent = 0 }
end
function T.stop()
	local r = rec
	rec = nil
	local n = #r.dt
	local sum = 0
	for _, v in r.dt do
		sum += v
	end
	table.sort(r.dt)
	return Level.current() .. (" cpu %.2f gpu %.2f beat %.2f phys %.2f | fps %.1f p50 %.1f p95 %.1f p99 %.1f worst %.1f | tri %dk max %dk draw %d max %d shadow %dk | net in %.1f out %.1f"):format(
		r.cpu / n, r.gpu / n, r.beat / n, r.physics / n, 1000 * n / sum, r.dt[math.ceil(n / 2)], r.dt[math.ceil(n * 0.95)], r.dt[math.ceil(n * 0.99)], r.dt[n],
		r.tri / n / 1000, r.triMost / 1000, r.draw / n, r.drawMost, r.shade / n / 1000, r.got / n, r.sent / n)
end
-- What is alive now: moving effects, animations, memory.
function T.census()
	local emitters, live, rate, beams, tracks, animators = 0, 0, 0, 0, 0, 0
	for _, d in workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			emitters += 1
			if d.Enabled then
				live += 1
				rate += d.Rate
			end
		elseif d:IsA("Beam") or d:IsA("Trail") then
			beams += if d.Enabled then 1 else 0
		elseif d:IsA("Animator") then
			animators += 1
			tracks += #d:GetPlayingAnimationTracks()
		end
	end
	return ("emitters %d, on %d, %.0f particles/s | beams %d | animators %d, tracks %d\n"):format(emitters, live, rate, beams, animators, tracks) .. T.memory()
end
function T.memory()
	local out = { ("total %.0f"):format(Stats:GetTotalMemoryUsageMb()), ("instances %d"):format(Stats.InstanceCount), ("moving %d"):format(Stats.MovingPrimitivesCount) }
	for _, tag in Enum.DeveloperMemoryTag:GetEnumItems() do
		local mb = Stats:GetMemoryUsageMbForTag(tag)
		if mb >= 2 then
			table.insert(out, ("%s %.1f"):format(tag.Name, mb))
		end
	end
	return table.concat(out, ", ")
end

------------------------------------------------------------------ cameras
local camera = workspace.CurrentCamera
local held
function T.free()
	if held then
		held:Disconnect()
		held = nil
	end
	camera.CameraType = Enum.CameraType.Custom
end
-- Camera where a player's would be: behind a diver who is there.
function T.hold(eye, look, stand)
	T.free()
	call:InvokeServer("to", CFrame.lookAt(stand or eye - (look - eye).Unit * 40, V(look.X, (stand or eye).Y, look.Z)))
	held = Run.PreRender:Connect(function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = CFrame.lookAt(eye, look)
	end)
end
local function behind(s, l, back)
	local d = (l - s).Unit
	return s - d * back + V(0, 5.5, 0), s + d * 12 + V(0, 3, 0)
end
T.views = {
	home = { behind(V(118, 72, 70), V(20, 84, 400), 17) },
	lane = { behind(V(0, 72, 150), V(0, 80, 524), 17) },
	all = { V(-96, 118, 20), V(-52, 84, 150) },
	lookHome = { V(0, 84, 505), V(0, 76, 200) },
	plot = { V(84, 88, 60), V(130, 64, 124) },
	heart = { behind(V(-96, 74, 214), V(-258, 112, 270), 17) },
	out = { V(-1.2, 81, 541), V(0, 87, 631) },
	back = { behind(V(10, 78, 680), V(0, 78, 600), 17) },
	back2 = { behind(V(-10, 80, 735), V(0, 80, 624), 17) },
	back3 = { behind(V(0, 80, 600), V(0, 80, 440), 17) },
	far = { behind(V(0, 80, 850), V(0, 80, 600), 17) },
	ember = { behind(V(52, 67, 668), V(66, 64, 684), 17) },
	moon = { behind(V(62, 67, 786), V(78, 64, 800), 17) },
	puffer = { behind(V(-49, 67, 712), V(-65, 63, 725), 17) },
	surface = { V(20, 70, 690), V(4, 150, 730) },
	giants = { V(20, 84, 80), V(74, 100, 96) },
	sand = { behind(V(8, 72, 240), V(-6, 62, 290), 17) },
}
T.stands = {
	home = V(118, 72, 70), lane = V(0, 72, 150), back = V(10, 78, 680), back2 = V(-10, 80, 735), back3 = V(0, 80, 600), far = V(0, 80, 850),
	ember = V(52, 67, 668), moon = V(62, 67, 786), puffer = V(-49, 67, 712), heart = V(-96, 74, 214), sand = V(8, 72, 240),
}
function T.at(name)
	local v = T.views[name]
	T.hold(v[1], v[2], T.stands[name])
	return name
end
-- Which graphics level the game uses; nil: whatever the player's own setting gives.
function T.graphics(name)
	player:SetAttribute("SeaEggGraphics", name)
	task.wait(4)
	return Level.current()
end
-- Shows one view after another, for a recording to cut pictures from.
function T.reel(list, seconds)
	for _, name in list do
		T.at(name)
		task.wait(seconds)
	end
	T.free()
	return #list
end
function T.look(list, wait, seconds)
	local out = {}
	for _, name in list do
		T.at(name)
		task.wait(wait or 2.5)
		T.start()
		task.wait(seconds or 2.5)
		table.insert(out, name .. " | " .. T.stop())
	end
	T.free()
	return table.concat(out, "\n")
end
-- Swims the diver along points with the usual camera behind.
function T.go(way, speed, settle)
	T.free()
	local root = player.Character.HumanoidRootPart
	local dir = (way[2] - way[1]).Unit
	local want = dir
	call:InvokeServer("to", CFrame.lookAlong(way[1], dir))
	task.wait(0.3)
	held = Run.PreRender:Connect(function(dt)
		local q = root.Position
		dir = dir:Lerp(want, math.min(1, dt * 2.6))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = CFrame.lookAt(q - dir * 17 + Vector3.yAxis * 5.5, q + dir * 12 + Vector3.yAxis * 3)
	end)
	task.wait(settle or 2)
	T.start()
	local i, from = 2, os.clock()
	while i <= #way and os.clock() - from < 30 do
		local dt = Run.PreSimulation:Wait()
		local d = way[i] - root.Position
		if d.Magnitude < 4 then
			i += 1
		else
			want = V(d.X, d.Y * 0.3, d.Z).Unit
			root.AssemblyLinearVelocity = Vector3.zero
			player.Character:PivotTo(CFrame.lookAlong(root.Position + d.Unit * math.min(d.Magnitude, speed * dt), want))
		end
	end
	local text = (if i <= #way then ("STUCK at %.0f, not a valid run "):format(root.Position.Z) else "") .. T.stop()
	T.free()
	return text
end
function T.turn(at, seconds)
	T.free()
	call:InvokeServer("to", CFrame.new(at))
	local from = os.clock()
	held = Run.PreRender:Connect(function()
		local a = (os.clock() - from) / seconds * math.pi * 2
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = CFrame.lookAlong(at + V(0, 6, 0), V(math.sin(a), -0.06, math.cos(a)))
	end)
	task.wait(2.5)
	from = os.clock()
	T.start()
	task.wait(seconds)
	local text = T.stop()
	T.free()
	return text
end
function T.origin()
	for _, plot in workspace.SeaEggSanctuary.Plots:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot.Origin.CFrame
		end
	end
	return nil
end
-- From the farthest nest, past the big tree, through both gates and into the lane.
function T.home(speed)
	return T.go({ V(46, 80, 802), V(26, 80, 735), V(0, 80, 660), V(0, 80, 520), V(0, 78, 330) }, speed or 36)
end
-- One crowd, everything a player does in it. About a minute.
function T.tour(speed)
	speed = speed or 36
	local out = {}
	table.insert(out, "stand " .. T.look({ "lane" }, 3, 4))
	table.insert(out, "turn | " .. T.turn(V(0, 74, 262), 8))
	table.insert(out, "walk | " .. T.go({ V(0, 74, 60), V(0, 74, 200), V(20, 76, 300), V(0, 76, 440) }, speed))
	table.insert(out, "away | " .. T.go({ V(0, 78, 450), V(0, 80, 640), V(0, 80, 760) }, speed))
	table.insert(out, "return | " .. T.home(speed))
	local o = T.origin()
	table.insert(out, "own reef | " .. T.go({ (o * CFrame.new(0, 12, 40)).Position, (o * CFrame.new(0, 12, -20)).Position, (o * CFrame.new(20, 10, -90)).Position }, speed))
	return table.concat(out, "\n")
end
-- Places an egg from the bag; the game's own camera runs the show.
function T.hatch(egg, size, mutation, x, z)
	T.free()
	local o = T.origin()
	local id = call:InvokeServer("egg", egg, size, mutation)
	call:InvokeServer("to", CFrame.lookAt((o * CFrame.new(x * 0.7, 8, -(z + (if z < 55 then 14 else -14)))).Position, (o * CFrame.new(x, 8, -z)).Position))
	task.wait(1)
	T.start()
	local ok, why = Storage.SeaEgg.Remotes.PlaceItem:InvokeServer(id, x, z, 0)
	task.wait(9.5)
	return ("hatch %s %s %s %s | "):format(egg, size, tostring(ok), tostring(why)) .. T.stop()
end

------------------------------------------------------------------ placing. Spots are measured as the game does, from the gate of the player's reef
local function world(x, z, y)
	return (T.origin() * CFrame.new(x, y or 0, -z)).Position
end
-- The diver there, looking at another spot, with the game's own camera. `down`: how steeply it looks.
function T.stand(x, z, tx, tz, height, down)
	T.free()
	local from, to = world(x, z, height or 8), world(tx, tz, height or 8)
	call:InvokeServer("to", CFrame.lookAt(from, to))
	task.wait(0.4)
	local way = CFrame.lookAt(from, to) * CFrame.Angles(-math.rad(down or 22), 0, 0)
	for _ = 1, 3 do
		camera.CFrame = CFrame.lookAlong(from - way.LookVector * 15, way.LookVector)
		task.wait()
	end
	return true
end
function T.camera(x, z, y, tx, tz, ty)
	T.free()
	local eye, look = world(x, z, y), world(tx, tz, ty)
	held = Run.PreRender:Connect(function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = CFrame.lookAt(eye, look)
	end)
	return true
end
-- Where a spot on the sand is on the screen.
function T.screen(x, z, y)
	local p = camera:WorldToViewportPoint(world(x, z, y))
	return math.round(p.X), math.round(p.Y), p.Z > 0
end
-- The game's own requests, sent straight to the server.
function T.ask(name, ...)
	return Storage.SeaEgg.Remotes[name]:InvokeServer(...)
end
-- Scenario J: moves random creatures of the player's own to random spots as fast as the server allows.
function T.shuffle(seconds)
	local mine = {}
	for _, item in call:InvokeServer("list") do
		if item.placed then
			table.insert(mine, item.id)
		end
	end
	local moved, refused, from, random = 0, 0, os.clock(), Random.new(3)
	T.start()
	while os.clock() - from < seconds do
		local ok = T.ask("MoveCreature", mine[random:NextInteger(1, #mine)], random:NextNumber(-45, 45), random:NextNumber(20, 110), random:NextNumber(0, 360))
		moved += if ok then 1 else 0
		refused += if ok then 0 else 1
		task.wait(0.16)
	end
	return ("%d moved, %d refused | "):format(moved, refused) .. T.stop()
end
function T.call(...)
	return call:InvokeServer(...)
end
function T.log()
	local out = {}
	for _, m in game:GetService("LogService"):GetLogHistory() do
		if (m.messageType == Enum.MessageType.MessageError or m.messageType == Enum.MessageType.MessageWarning) and #out < 15 then
			table.insert(out, m.message)
		end
	end
	return #out .. " errors or warnings\n" .. table.concat(out, "\n")
end
local run = Instance.new("BindableFunction")
run.Name = "ZZ_Crowd"
run.OnInvoke = function(name, ...)
	return T[name](...)
end
run.Parent = Storage
]====]

return function()
	assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning(), "Edit mode in Studio only")
	assert(game.PlaceId == 94619572429072, "Only in the SeaEggDev place")
	for class, spec in { Script = { "ZZ_Crowd", SERVER, game.ServerScriptService }, LocalScript = { "ZZ_CrowdView", VIEW, game.StarterPlayer.StarterPlayerScripts } } do
		local old = spec[3]:FindFirstChild(spec[1])
		if old then
			old:Destroy()
		end
		local new = Instance.new(class)
		new.Name, new.Source = spec[1], spec[2]
		new.Parent = spec[3]
	end
	workspace:SetAttribute("SeaEggStore", "Mock")
	local simulator = game:GetService("StudioDeviceSimulatorService")
	simulator:SetDeviceAsync("hd_1080")
	simulator:SetSimulatorControlAsync("Performance", "graphics-play-quality", "10")
	return "Crowd test in place. Remove it before saving."
end
