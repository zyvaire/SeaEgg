-- Measuring tool, never part of the game. Paste the whole file into execute_luau on the CLIENT during Play.
-- It measures, puts everything back and returns the numbers as text. Nothing is saved or sent to the server: things are
-- hidden with LocalTransparencyModifier, Terrain is never touched, and the undo list runs even after an error.
-- Keep the Studio window on screen. A minimised window freezes the counters; the tool says so when that happens.
--   "views"   the ten cameras: frame, GPU, triangles, draw calls, Roblox's own split by pass, and which solid models cost most. 45 s
--   "terrain" the ten cameras with everything except Terrain hidden, so what is left is Terrain and sky. 20 s
--   "cost"    one camera, hiding one group at a time: what each group really costs there. 45 s
local MODE = "views"
local AT = 10 -- the camera for "cost"
local LEVEL: string? = nil -- "Level01" or "Automatic", for this run only. nil keeps the current level
local STAND: Vector3? = Vector3.new(30, 72, 720) -- the diver waits here, so the reef is streamed in. nil leaves the diver alone

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local player = assert(game:GetService("Players").LocalPlayer, "Run this on the client, during Play")

local V = Vector3.new
local CAMERAS = {
	{ V(0, 82, 520), V(0, 78, 640) }, { V(0, 80, 600), V(60, 66, 670) }, { V(25, 76, 655), V(67, 68, 665) }, { V(30, 84, 700), V(-52, 66, 722) },
	{ V(0, 90, 720), V(79, 66, 790) }, { V(40, 78, 770), V(79, 68, 792) }, { V(100, 110, 720), V(40, 60, 660) }, { V(0, 150, 560), V(20, 60, 700) },
	{ V(-60, 90, 640), V(70, 66, 700) }, { V(0, 86, 810), V(0, 70, 640) },
}

local out: { string } = {}
local function say(text: string, ...: any)
	table.insert(out, string.format(text, ...))
end
local undo: { () -> () } = {}
local camera = workspace.CurrentCamera
local view = camera.CFrame

------------------------------------------------------------------ reading the counters
local function sample(seconds: number)
	local s = { n = 0, sum = 0, worst = 0, slow = 0, gpu = 0, tri = 0, draw = 0, shadeTri = 0, shadeDraw = 0 }
	local from = os.clock()
	repeat
		local dt = RunService.RenderStepped:Wait()
		s.n += 1
		s.sum += dt
		s.worst = math.max(s.worst, dt)
		s.slow += if dt > 0.02 then 1 else 0
		s.gpu += Stats.RenderGPUFrameTime
		s.tri += Stats.SceneTriangleCount
		s.draw += Stats.SceneDrawcallCount
		s.shadeTri += Stats.ShadowsTriangleCount
		s.shadeDraw += Stats.ShadowsDrawcallCount
	until os.clock() - from >= seconds
	for _, key in { "sum", "gpu", "tri", "draw", "shadeTri", "shadeDraw" } do
		(s :: any)[key] /= s.n
	end
	return s
end

-- Roblox's split of the frame (opaque, terrain, grass, shadows and so on). Its field names are not documented, so this
-- accepts any nesting: a name, a number with "tri" in its key, a number with "draw" in its key.
local shownRaw = false
local function passes(): string
	local ok, result = pcall(function()
		return (game:GetService("SceneAnalysisService" :: any) :: any):GetTriangleCompositionAsync()
	end)
	if not ok then
		return "no split: " .. tostring(result)
	end
	if not shownRaw then
		shownRaw = true
		local good, raw = pcall(HttpService.JSONEncode, HttpService, result)
		say("raw split, once: %s", if good then string.sub(raw, 1, 900) else typeof(result))
	end
	local found: { string } = {}
	local function walk(node: any, label: string, depth: number)
		if type(node) ~= "table" or depth > 5 then
			return
		end
		local name, tris, draws = label, nil :: number?, nil :: number?
		for key, value in node do
			local k = string.lower(tostring(key))
			if type(value) == "string" and (k == "name" or k == "label" or k == "category") then
				name = value
			elseif type(value) == "number" and string.find(k, "tri") then
				tris = value
			elseif type(value) == "number" and string.find(k, "draw") then
				draws = value
			end
		end
		if (tris and tris > 0) or (draws and draws > 0) then
			table.insert(found, string.format("%s %.0fk/%.0f", name, (tris or 0) / 1000, draws or 0))
		end
		for key, value in node do
			walk(value, if type(key) == "string" and string.lower(key) ~= "children" then key else name, depth + 1)
		end
	end
	walk(result, "all", 0)
	return table.concat(found, ", ")
end

------------------------------------------------------------------ hiding, on this client only
local hidden: { [Instance]: any } = {}
-- Guardians write this value too while they are hidden. If they did, theirs is the one to put back.
local function hide(list: { Instance })
	for _, thing: any in list do
		if thing:IsA("BasePart") then
			local now = thing.LocalTransparencyModifier
			if hidden[thing] == nil or now ~= 1 then
				hidden[thing] = now
			end
			thing.LocalTransparencyModifier = 1
		elseif hidden[thing] == nil or thing.Enabled then
			hidden[thing] = thing.Enabled
			thing.Enabled = false
			if thing:IsA("ParticleEmitter") then
				thing:Clear() -- otherwise the old ones float on; they come back by themselves
			end
		end
	end
end
local function show()
	for thing: any, was in hidden do
		if thing:IsA("BasePart") then
			if thing.LocalTransparencyModifier == 1 then
				thing.LocalTransparencyModifier = was
			end
		elseif not thing.Enabled then
			thing.Enabled = was
		end
	end
	table.clear(hidden)
end

-- `all` also takes what is not drawn now but may be a moment later: ReefDetail swaps shapes as the camera moves.
local function visible(roots: { Instance }, only: ((Instance) -> boolean)?, all: boolean?): { Instance }
	local list = {}
	local function take(thing: any)
		local good = false
		if thing:IsA("BasePart") then
			good = not thing:IsA("Terrain") and (all or (thing.Transparency < 1 and thing.LocalTransparencyModifier < 1))
		elseif thing:IsA("Beam") or thing:IsA("ParticleEmitter") or thing:IsA("Trail") then
			good = all or thing.Enabled
		end
		if good and (not only or only(thing)) then
			table.insert(list, thing)
		end
	end
	for _, root in roots do
		take(root)
		for _, thing in root:GetDescendants() do
			take(thing)
		end
	end
	return list
end

------------------------------------------------------------------ which solid models fill the view
-- Full-detail counts of unions inside the picture. Beyond 250 studs Roblox may draw them simpler than this.
local kinds: { [string]: { parts: number, tris: number } } = {}
local function countKinds()
	local tanV = math.tan(math.rad(camera.FieldOfView / 2))
	local tanH = tanV * camera.ViewportSize.X / camera.ViewportSize.Y
	local wideV, wideH = math.sqrt(1 + tanV * tanV), math.sqrt(1 + tanH * tanH)
	for _, part: any in workspace:GetDescendants() do
		if part:IsA("PartOperation") and part.Transparency < 1 and part.LocalTransparencyModifier < 1 then
			local at, r = view:PointToObjectSpace(part.Position), part.Size.Magnitude / 2
			if -at.Z > -r and math.abs(at.X) < -at.Z * tanH + r * wideH and math.abs(at.Y) < -at.Z * tanV + r * wideV then
				local name = if string.find(part.Name, "^Section%d") then "Kelp section" else part.Name
				local k = kinds[name] or { parts = 0, tris = 0 }
				k.parts += 1
				k.tris += part.TriangleCount
				kinds[name] = k
			end
		end
	end
end

------------------------------------------------------------------ the three modes
local modes = {}

function modes.views()
	local total = { ms = 0, worst = 0, slow = 0, gpu = 0, tri = 0, draw = 0, shade = 0 }
	local most, least = 0, math.huge
	for i, c in CAMERAS do
		view = CFrame.lookAt(c[1], c[2])
		task.wait(1.2)
		local s = sample(2)
		say("%d %.2fms worst %.1f slow %d gpu %.2f tri %.0fk dc %.0f shadow %.0fk/%.0f", i, s.sum * 1000, s.worst * 1000, s.slow, s.gpu * 1000, s.tri / 1000, s.draw, s.shadeTri / 1000, s.shadeDraw)
		say("   %s", passes())
		countKinds()
		total.ms += s.sum * 1000
		total.worst = math.max(total.worst, s.worst * 1000)
		total.slow += s.slow
		total.gpu += s.gpu * 1000
		total.tri += s.tri
		total.draw += s.draw
		total.shade += s.shadeTri
		most, least = math.max(most, s.tri), math.min(least, s.tri)
	end
	local n = #CAMERAS
	say("MEAN %.2fms worst %.1f slow>20ms %d gpu %.2f tri %.0fk max %.0fk dc %.0f shadow %.0fk mem %.0fMB", total.ms / n, total.worst, total.slow, total.gpu / n, total.tri / n / 1000, most / 1000, total.draw / n, total.shade / n / 1000, Stats:GetTotalMemoryUsageMb())
	if most - least < 10 then
		say("COUNTERS FROZEN: bring the Studio window to the front and run again")
	end
	local order = {}
	for name, k in kinds do
		table.insert(order, { name = name, k = k })
	end
	table.sort(order, function(a, b)
		return a.k.tris > b.k.tris
	end)
	say("solid models in the picture, mean of the views (parts x triangles each):")
	for i = 1, math.min(26, #order) do
		local k = order[i].k
		say("  %s %.0f x %.0f = %.1fk", order[i].name, k.parts / n, k.tris / k.parts, k.tris / n / 1000)
	end
end

function modes.terrain()
	local sum = 0
	for i, c in CAMERAS do
		view = CFrame.lookAt(c[1], c[2])
		task.wait(1)
		hide(visible({ workspace }, nil, true)) -- every view again: gardens, fish and light strands arrive with the camera
		task.wait(0.15)
		local s = sample(0.4)
		sum += s.tri
		say("%d terrain and sky alone: %.0fk dc %.0f gpu %.2f", i, s.tri / 1000, s.draw, s.gpu * 1000)
	end
	say("MEAN terrain and sky alone: %.0fk", sum / #CAMERAS / 1000)
end

function modes.cost()
	view = CFrame.lookAt(CAMERAS[AT][1], CAMERAS[AT][2])
	task.wait(2)
	local function measure(): (number, number, number)
		task.wait(0.4)
		local s = sample(0.2)
		return s.tri, s.draw, s.shadeTri
	end
	local groups: { { name: string, list: { Instance } } } = {}
	local function add(name: string, list: { Instance })
		if #list > 0 then
			table.insert(groups, { name = name, list = list })
		end
	end
	for _, thing in camera:GetChildren() do
		add("camera: " .. thing.Name, visible({ thing }))
	end
	for _, top in workspace:GetChildren() do
		if top:IsA("Terrain") or top:IsA("Camera") then
			continue
		elseif top.Name == "SeaEggCoralReef" or top.Name == "SeaEggSanctuary" then
			for _, child in top:GetChildren() do
				for _, root in if child.Name == "Polish09B" then child:GetChildren() else { child } do
					add((if top.Name == "SeaEggSanctuary" then "home: " else "reef: ") .. root.Name, visible({ root }))
				end
			end
		else
			add("world: " .. top.Name, visible({ top }))
		end
	end
	-- The same scenery again, cut the other way.
	local function named(pattern: string): (Instance) -> boolean
		return function(thing)
			return string.find(thing.Name, pattern) ~= nil
		end
	end
	local function class(name: string): (Instance) -> boolean
		return function(thing)
			return thing:IsA(name)
		end
	end
	add("KIND detailed shapes", visible(CollectionService:GetTagged("SeaEggNear")))
	add("KIND simple shapes", visible(CollectionService:GetTagged("SeaEggFar")))
	add("KIND kelp blades", visible(CollectionService:GetTagged("SeaEggKelp")))
	add("KIND schools", visible(CollectionService:GetTagged("SeaEggSchool")))
	add("KIND stones", visible({ workspace.SeaEggCoralReef }, function(thing)
		return thing.Name == "Rock" or thing.Name == "Limestone" or thing.Name == "ArchStone" or thing.Name == "NestRim"
	end))
	add("KIND staghorn, detailed", visible({ workspace.SeaEggCoralReef }, named("^Staghorn$")))
	add("KIND beams", visible({ workspace }, class("Beam")))
	add("KIND particles", visible({ workspace }, class("ParticleEmitter")))

	local tri, draw, shade = measure()
	say("camera %d: %.0fk triangles, %.0f draw calls, shadows %.0fk (not in the first number)", AT, tri / 1000, draw, shade / 1000)
	say("split: %s", passes())
	local rows = {}
	for _, g in groups do
		hide(g.list)
		local t, d = measure()
		show()
		table.insert(rows, { name = g.name, parts = #g.list, tri = tri - t, draw = draw - d })
	end
	Lighting.GlobalShadows = false
	local _, dark, noShade = measure()
	Lighting.GlobalShadows = true
	local again = measure()
	hide(visible({ workspace }, nil, true))
	local bare, bareDraw = measure()
	show()
	table.sort(rows, function(a, b)
		return a.tri > b.tri
	end)
	for _, r in rows do
		if r.tri > 400 or r.draw > 2.5 then
			say("  %.1fk  %.0f dc  %s (%d)", r.tri / 1000, r.draw, r.name, r.parts)
		end
	end
	say("  terrain and sky alone: %.0fk, %.0f dc", bare / 1000, bareDraw)
	say("  shadows off: %.0f dc fewer, shadow triangles %.0fk to %.0fk", draw - dark, shade / 1000, noShade / 1000)
	say("  same view again: %.0fk (a large difference means the rows are noisy)", again / 1000)
end

------------------------------------------------------------------ run, then put everything back
local ok, problem = pcall(function()
	table.insert(undo, show)
	local shadows = Lighting.GlobalShadows
	table.insert(undo, function()
		Lighting.GlobalShadows = shadows
	end)
	local cameraType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("ZZ_ProfileReef", Enum.RenderPriority.Camera.Value + 50, function()
		camera.CFrame = view
	end)
	table.insert(undo, function()
		RunService:UnbindFromRenderStep("ZZ_ProfileReef")
		camera.CameraType = cameraType
	end)
	if LEVEL then
		local rendering = (settings() :: any).Rendering
		local was = rendering.QualityLevel
		rendering.QualityLevel = (Enum.QualityLevel :: any)[LEVEL]
		table.insert(undo, function()
			rendering.QualityLevel = was
		end)
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if STAND and root and (root.Position - STAND).Magnitude > 60 then
		local was = root.CFrame
		root.CFrame = CFrame.new(STAND)
		table.insert(undo, function()
			root.CFrame = was
		end)
	end
	view = CFrame.lookAt(CAMERAS[1][1], CAMERAS[1][2])
	task.wait(5) -- streaming, the graphics level and ReefDetail all settle
	local level = (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel
	local touch = game:GetService("UserInputService").TouchEnabled
	local low = touch or (level.Value > 0 and level.Value <= 3) -- the rule in the four reef scripts
	say("%s | saved level %s | touch %s | low rules %s | view %dx%d fov %.0f", MODE, tostring(level), tostring(touch), tostring(low), camera.ViewportSize.X, camera.ViewportSize.Y, camera.FieldOfView)
	if LEVEL == "Level01" and not low then
		say("LOW RULES OFF: the reef scripts follow the saved level, and LEVEL did not change that. Set Graphics to Manual, 1 in the Esc menu, use LEVEL = nil and run again")
	end
	assert((modes :: any)[MODE], "MODE is views, terrain or cost")()
end)
for i = #undo, 1, -1 do
	local fine, why = pcall(undo[i])
	if not fine then
		say("NOT PUT BACK: %s", tostring(why))
	end
end
if not ok then
	say("STOPPED: %s", tostring(problem))
end
return table.concat(out, "\n")
