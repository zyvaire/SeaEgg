--!strict
-- Cosmetic only, on this client: the colour of the water around the camera, fish that thread through the coral, a whale and
-- a shark in the haze, swaying fans and grass, drifting specks and stray bubbles. It never touches the diver, the camera
-- or anything a player can use. Phones and low graphics get less of it. Reduce Motion lets the scenery come to rest.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local UserSettings = UserSettings():GetService("UserGameSettings")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("ReefLifeConfig") :: ModuleScript) :: any

local function lite(): boolean
	local level = UserSettings.SavedQualityLevel.Value
	return UserInputService.TouchEnabled or (level > 0 and level <= 3)
end

local folder = Instance.new("Folder")
folder.Name = "ReefLifeLocal"
folder.Parent = workspace

------------------------------------------------------------------ the colour of the water
local air = Lighting:WaitForChild("Atmosphere") :: Atmosphere
local tint = Lighting:WaitForChild("SeaEggTint") :: ColorCorrectionEffect
local COLOURS, NUMBERS = { "air", "decay", "ambient", "outdoor", "tint", "water" }, { "density", "bright" }
local few = lite()
local waters: { BasePart } = {}
-- Moving ripples on the underside of the surface. ReefAmbience slides them, their colour follows the water here.
local ripples: { { sheet: Texture, colour: Color3 } } = {}
local rest: { CFrame } = {} -- where the slopes of far water belong
local SIDES = { Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(0, 0, -1) }
task.spawn(function()
	local water = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water")
	table.insert(waters, water:WaitForChild("Surface") :: BasePart)
	for i = 1, 4 do
		table.insert(waters, water:WaitForChild("FarWater" .. i) :: BasePart)
	end
	for i = 1, 4 do
		rest[i] = waters[i + 1].CFrame
	end
	for _, part in waters do
		for _, sheet in part:GetChildren() do
			if sheet:IsA("Texture") then
				table.insert(ripples, { sheet = sheet, colour = sheet.Color3 })
			end
		end
	end
end)
local wanted: { [string]: any } = table.clone(Config.Route[1].mood)
local current: { [string]: any } = table.clone(wanted)
local fresh = true

local function blend(into: { [string]: any }, other: { [string]: any }, amount: number)
	for _, key in COLOURS do
		into[key] = into[key]:Lerp(other[key], amount)
	end
	for _, key in NUMBERS do
		into[key] += (other[key] - into[key]) * amount
	end
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function updateMood(eye: Vector3, dt: number, now: number)
	local route = Config.Route
	for key, value in route[1].mood do
		wanted[key] = value
	end
	for i = 2, #route do
		blend(wanted, route[i].mood, smooth((eye.Z - route[i - 1].z) / (route[i].z - route[i - 1].z)))
	end
	for _, nest in Config.Nests do
		local amount = smooth((nest.outer - (nest.at - eye).Magnitude) / (nest.outer - nest.inner))
		if amount > 0 then
			blend(wanted, nest.mood, amount)
		end
	end
	blend(current, wanted, if fresh then 1 else 1 - math.exp(-dt * 3 / Config.MoodSeconds))
	fresh = false
	air.Color, air.Decay, air.Density = current.air, current.decay, current.density
	Lighting.Ambient, Lighting.OutdoorAmbient = current.ambient, current.outdoor
	-- The sun comes and goes a little, as if waves passed over it. Far too slow to flicker.
	Lighting.Brightness = current.bright * (1 + 0.03 * math.sin(now * 0.31) + 0.02 * math.sin(now * 0.83 + 1))
	tint.TintColor = current.tint
	-- The lowest setting leaves out everything past some 500 studs, and bare sky shows as a pale band behind the reef. There
	-- the far water comes along with the diver, just inside that distance.
	local sea, dim = current.water, if few then 0.88 else 1
	local wall = Color3.new(sea.R * 0.7 * dim, sea.G * 0.95 * dim, sea.B * dim) -- bluer than the surface: light fades with distance
	local close = UserSettings.SavedQualityLevel.Value == 1
	for i, home in rest do
		local side = SIDES[i]
		waters[i + 1].CFrame = if close then CFrame.lookAlong(Vector3.new(eye.X, 100, eye.Z) + side * 470, side * 0.3 - Vector3.yAxis) else home
	end
	for i, part in waters do
		part.Color = if i == 1 then sea else wall
	end
	local lit = sea.B / Config.Route[1].mood.water.B
	for _, r in ripples do
		r.sheet.Color3 = Color3.new(r.colour.R * lit, r.colour.G * lit, r.colour.B * lit)
	end
end

------------------------------------------------------------------ wildlife
-- Where an animal is follows from the clock alone: how far along its loop, where in its group, how its tail stands. So
-- animals can be moved less often, hidden or left out at any time, and are exactly right again at once.
local TAU, UP = math.pi * 2, Vector3.yAxis
local KIT = { "BlueWhale", "ReefShark", "ReefTang", "SunAngel", "FlashDart", "EmberShelf", "EmberKelp", "MoonCrystal", "GoldenCrown", "TableCoral" }
local parts: { BasePart }, frames: { CFrame } = {}, {}

type Path = { at: { Vector3 }, way: { Vector3 }, bend: { number }, step: number, long: number, middle: Vector3, reach: number }
-- A closed loop that passes close to the points. Its bend changes gradually, so nothing snaps round. `bend` is the turn to
-- the left per stud, evened out over `soft` studs either way.
local function newPath(points: { Vector3 }, grain: number, soft: number): Path
	local fine: { Vector3 }, marks: { number }, long = {}, {}, 0
	local n = #points
	for i = 1, n do
		local a, b, c, d = points[(i - 2) % n + 1], points[i], points[i % n + 1], points[(i + 1) % n + 1]
		for k = 0, 15 do
			local f = k / 16
			local g = 1 - f
			local at = (a * g ^ 3 + b * (3 * f ^ 3 - 6 * f ^ 2 + 4) + c * (3 * g ^ 3 - 6 * g ^ 2 + 4) + d * f ^ 3) / 6
			if #fine > 0 then
				long += (at - fine[#fine]).Magnitude
			end
			table.insert(fine, at)
			table.insert(marks, long)
		end
	end
	long += (fine[1] - fine[#fine]).Magnitude
	table.insert(fine, fine[1])
	table.insert(marks, long)

	-- The same loop in even steps, so a distance leads straight to its place.
	local count = math.round(long / grain)
	local path: Path = { at = {}, way = {}, bend = {}, step = long / count, long = long, middle = Vector3.zero, reach = 0 }
	local k = 1
	for i = 0, count - 1 do
		local d = i * path.step
		while marks[k + 1] < d do
			k += 1
		end
		local at = fine[k]:Lerp(fine[k + 1], (d - marks[k]) / (marks[k + 1] - marks[k]))
		table.insert(path.at, at)
		path.middle += at / count
	end
	for i = 1, count do
		table.insert(path.way, (path.at[i % count + 1] - path.at[(i - 2) % count + 1]).Unit)
		path.reach = math.max(path.reach, (path.at[i] - path.middle).Magnitude)
	end
	local span = math.max(1, math.round(soft / path.step))
	for i = 1, count do
		local before, after = path.way[(i - span - 1) % count + 1], path.way[(i + span - 1) % count + 1]
		table.insert(path.bend, before:Cross(after).Y / (2 * span * path.step))
	end
	for _, list in { path.at, path.way, path.bend } :: { any } do
		table.insert(list, list[1])
	end
	return path
end
local function ride(path: Path, distance: number): (Vector3, Vector3, number)
	local f = distance % path.long / path.step
	local i = math.clamp(math.floor(f) + 1, 1, #path.at - 1)
	f -= i - 1
	return path.at[i]:Lerp(path.at[i + 1], f), path.way[i]:Lerp(path.way[i + 1], f), path.bend[i] + (path.bend[i + 1] - path.bend[i]) * f
end

-- How far an animal has come after t seconds, how fast it is just now (1 is its usual pace) and where it is in its rhythm:
-- a quiet stretch, then a push, never quite regular. `own` shifts the rhythm, so that not everybody pushes at once.
type Rhythm = { pace: number, every: number, hold: number }
local function travel(kind: Rhythm, t: number, own: number): (number, number, number)
	local rate = TAU / kind.every
	local even = t * rate + own
	local a = even + 0.8 * math.sin(t * rate * 0.25)
	local b = a - kind.hold * math.sin(a)
	local gain = (1 - kind.hold * math.cos(a)) * (1 - kind.hold * math.cos(b)) - 1
	local speed = 1 + (1 + 0.2 * math.cos(t * rate * 0.25)) * gain
	return (t * rate + b - kind.hold * math.sin(b) - a) * kind.pace / rate, speed, a
end

-- Nothing is shown before the whole kit is here. If it does not come, the plain old fish stands in for what is missing.
local kitHere, patience = false, 8
local function isKitHere(): boolean
	local kit = shared:FindFirstChild("Tidegarden")
	for _, name in KIT do
		local model = kit and kit:FindFirstChild(name)
		if not (model and model:IsA("Model") and model.PrimaryPart) or (model:GetAttribute("Joint") and not model:FindFirstChild("Tail")) then
			return false
		end
	end
	return true
end

type Body = { part: BasePart, turn: CFrame?, tail: BasePart?, joint: CFrame, rest: CFrame, shown: number }
local function newBody(name: string, size: number): Body?
	if not kitHere and patience > 0 then
		return nil
	end
	local kit = shared:FindFirstChild("Tidegarden")
	local model = kit and kit:FindFirstChild(name)
	local main = if model and model:IsA("Model") then model.PrimaryPart else nil
	local body: Body
	if model and main then
		-- An import may have arrived turned round. The pivot of the template still has the nose in front.
		local nose = main:GetPivot()
		local turn = nose:ToObjectSpace(main.CFrame)
		body = { part = main:Clone(), turn = if turn.LookVector.Z < -0.999 then nil else turn, joint = CFrame.identity, rest = CFrame.identity, shown = 0 }
		body.part.Size *= size
		local fin, joint = model:FindFirstChild("Tail"), model:GetAttribute("Joint")
		if fin and fin:IsA("BasePart") and typeof(joint) == "Vector3" then
			local tail, rest = fin:Clone(), nose:ToObjectSpace(fin.CFrame)
			tail.Size *= size
			body.tail = tail
			body.joint = CFrame.new(joint * size)
			body.rest = CFrame.new((rest.Position - joint) * size) * rest.Rotation
		end
	else
		local old = shared:FindFirstChild("ReefLifeKit")
		local shape = old and old:FindFirstChild("ReefFish")
		if not (shape and shape:IsA("BasePart")) then
			return nil
		end
		body = { part = shape:Clone(), joint = CFrame.identity, rest = CFrame.identity, shown = 0 }
		local plain = Config.StandIn[name]
		body.part.Size *= plain.long / body.part.Size.Z
		body.part.Color = plain.colour
	end
	body.part:SetAttribute("Species", name)
	return body
end
local function drop(body: Body)
	body.part:Destroy()
	if body.tail then
		body.tail:Destroy()
	end
end
-- 0 is gone, 1 is solid. In between it fades, so nothing appears or vanishes at a stroke.
local function show(body: Body, amount: number)
	amount = if amount < 0.02 then 0 else math.min(amount, 1)
	if amount == body.shown or (amount > 0 and amount < 1 and body.shown > 0 and math.abs(amount - body.shown) < 0.02) then
		return
	end
	local home = if amount > 0 then folder else nil
	for _, part in { body.part, body.tail } :: { any } do
		part.Transparency = 1 - amount
		if part.Parent ~= home then
			part.Parent = home
		end
	end
	body.shown = amount
end

-- Small fish. One school to a loop, each fish with its own place, delay, drift and tail beat.
type FishKind = {
	size: number, pace: number, every: number, hold: number, stride: number, beat: number, sway: Vector2, lean: number, tight: number,
	crew: number, gap: number, wide: Vector3, roam: number, gaze: number, graze: number,
}
type Fish = { body: Body?, there: number, side: number, up: number, back: number, late: number, own: number, seed: number, drift: number, tempo: number, size: number }
type School = { name: string, kind: FishKind, path: Path, fish: { Fish }, seed: number, wait: number, since: number, hidden: boolean }
local schools: { School } = {}
for n, loop in Config.Loops do
	local kind: FishKind = Config.Fish[loop.species]
	local school: School = { name = loop.species, kind = kind, path = newPath(loop.points, 1, 2), fish = {}, seed = n * 1.7, wait = 0, since = 0, hidden = true }
	for i = 1, loop.count do
		local seed = i * 2.4 + school.seed
		local fish: Fish = {
			there = 0, side = 0, up = 0, back = 0, late = 0, own = school.seed, seed = seed, drift = 0.7 + 0.25 * math.sin(seed * 5),
			tempo = 1 + 0.16 * math.sin(seed * 3), size = kind.size * (1 + 0.09 * math.sin(seed * 7)),
		}
		if kind.crew == 0 then
			-- One cloud, evenly filled. Those at the back answer a little later, so a push or a turn runs through the school.
			local ring, back = math.sqrt((i - 0.5) / loop.count), i * 0.58 % 1 * kind.wide.Z
			fish.side, fish.up = math.cos(i * 2.02) * ring * kind.wide.X, math.sin(i * 2.02) * ring * kind.wide.Y
			fish.back, fish.late = back * 0.6, back * 0.4 / kind.pace
		else
			-- Small crews spread along the loop. Each stops and starts a little after the one before it.
			local crew, mate = (i - 1) // kind.crew, (i - 1) % kind.crew
			fish.side = math.sin(crew * 2.4 + school.seed) * kind.wide.X + (mate - (kind.crew - 1) / 2) * 1.5
			fish.up = math.cos(crew * 1.9 + school.seed) * kind.wide.Y + mate * 0.5
			fish.back, fish.late, fish.own = crew * kind.gap + mate * 0.8, mate * 0.3, school.seed + crew * 0.6
		end
		table.insert(school.fish, fish)
	end
	table.insert(schools, school)
end
local function updateSchool(school: School, eye: Vector3, ahead: Vector3, diver: Vector3, t: number, dt: number, flow: number)
	school.wait -= dt
	school.since += dt
	if school.wait > 0 then
		return
	end
	local kind, path, gone = school.kind, school.path, school.since
	local sight = if few then Config.Sight.few else Config.Sight.full
	local to = path.middle - eye
	local far = to.Magnitude - path.reach - 5
	school.since = 0
	if far > sight then
		school.wait = 0.25
		if not school.hidden then
			school.hidden = true
			for _, fish in school.fish do
				if fish.body then
					show(fish.body, 0)
				end
			end
		end
		return
	end
	school.hidden = false
	-- A far fish is a few pixels, and nobody sees the ones behind the camera. Both can be moved less often.
	local wait = if to:Dot(ahead) < -path.reach - 5 then 0.1 else math.clamp(far / 4000, 0, 1 / 20)
	school.wait = if flow == 0 then 0.25 elseif few then math.max(wait * 2, 1 / 30) else wait

	local line = diver - eye
	local reach = line.Magnitude
	local close = far < 25 and reach > 0.1
	local aside, above = 1.2 * math.sin(t * 0.11 + school.seed), 0.8 * math.sin(t * 0.17 + school.seed * 2)
	for i, fish in school.fish do
		-- On phones and low graphics half of them leave. They fade, the others do not notice.
		fish.there = math.clamp(fish.there + (if few and i > math.ceil(#school.fish / 2) then -gone else gone) / 1.5, 0, 1)
		local body = fish.body
		if fish.there == 0 then
			if body then
				drop(body)
				fish.body = nil
			end
			continue
		end
		local run, speed = travel(kind, t - fish.late, fish.own)
		local d = run - fish.back
		local at, way, bend = ride(path, d)
		local across = way:Cross(UP).Unit
		local slow = smooth((0.6 - speed) / 0.4)
		local p, q = t * fish.drift + fish.seed, t * fish.drift * 1.37 + fish.seed * 2
		at += across * (fish.side + aside + kind.roam * math.sin(p)) + UP * (fish.up + above + kind.roam * 0.6 * math.sin(q) - kind.graze * slow * 0.6)
		local clear = math.min(fish.there, (sight - (at - eye).Magnitude) / Config.Sight.fade)
		if not body then
			body = if clear > 0 then newBody(school.name, fish.size) else nil
			if not body then
				continue
			end
			fish.body = body
		end
		show(body, clear)
		if body.shown == 0 then
			continue
		end
		-- It points where it is really going, its own drifting included.
		local front = way * math.max(speed * kind.pace, 1.5) + across * (kind.roam * fish.drift * math.cos(p)) + UP * (kind.roam * 0.82 * fish.drift * math.cos(q))
		if close then
			-- Fish make room for the diver and for the view of the diver.
			local off = at - eye
			off -= line / reach * math.clamp(off:Dot(line / reach), 0, reach)
			local gap = off.Magnitude
			if gap < 8 and gap > 0.05 then
				local push = (1 - gap / 8) ^ 2 * flow
				at += off / gap * push * 3.5
				front += off / gap * push * 3
			end
		end
		local tail = math.sin(TAU * (d / kind.stride + t * kind.beat * fish.tempo) + fish.seed) * (kind.sway.X + kind.sway.Y * math.min(speed, 1.5))
		local look = kind.gaze * slow * math.sin(t * 0.5 + fish.seed * 3)
		local nose = kind.graze * slow * (1 + 0.2 * math.sin(t * 7 + fish.seed))
		front = (front.Unit + (across * (tail + look) - UP * nose) * flow).Unit
		across = front:Cross(UP).Unit
		across = (across + across:Cross(front) * (kind.lean * math.clamp(bend * kind.tight, -1, 1) * math.min(speed, 1.2) * flow)).Unit
		local frame = CFrame.fromMatrix(at, across, across:Cross(front), -front)
		table.insert(parts, body.part)
		table.insert(frames, if body.turn then frame * body.turn else frame)
	end
end

-- The whale and the shark. Few strokes, then a glide while the speed runs off. The body answers the tail about a point behind
-- the head, so the nose moves a little and the other way.
type GiantKind = {
	species: string, size: number, start: number, pace: number, every: number, hold: number, rest: number, stride: number, push: number, upright: boolean,
	body: number, tail: number, lag: number, hang: number, pivot: number, heave: number, lean: number, tight: number, soft: number, sight: Vector2, points: { Vector3 },
}
type Giant = { kind: GiantKind, path: Path, body: Body?, there: number, wait: number, since: number }
local giants: { Giant } = {}
for _, kind: GiantKind in Config.Shapes do
	table.insert(giants, { kind = kind, path = newPath(kind.points, 4, kind.soft), there = 0, wait = 0, since = 0 })
end
local function updateGiant(giant: Giant, eye: Vector3, t: number, dt: number, flow: number)
	giant.wait -= dt
	giant.since += dt
	if giant.wait > 0 then
		return
	end
	giant.wait = if flow == 0 then 0.25 elseif few then 1 / 40 else 0
	giant.there = math.min(giant.there + giant.since / 1.5, 1)
	giant.since = 0
	local kind = giant.kind
	local run, speed, a = travel(kind, t, 0)
	local d = run + kind.start
	local effort = (kind.rest + (1 - kind.rest) * smooth(0.85 + 1.6 * math.sin(a + 0.1))) * flow
	local phase = TAU * d / kind.stride
	-- The small forward surge follows the downstroke.
	local at, way, bend = ride(giant.path, d - kind.push * effort * math.cos(phase))
	local long, short = t * TAU / 37, t * TAU / 15
	at += UP * kind.heave * (0.75 * math.sin(long) + 0.25 * math.sin(short))
	local clear = math.min(giant.there, (kind.sight.Y - (at - eye).Magnitude) / (kind.sight.Y - kind.sight.X))
	local body = giant.body
	if not body then
		body = if clear > 0 then newBody(kind.species, kind.size) else nil
		if not body then
			return
		end
		giant.body = body
	end
	show(body, clear)
	if body.shown == 0 then
		return
	end
	local climb = kind.heave * (0.75 / 37 * math.cos(long) + 0.25 / 15 * math.cos(short)) * TAU / (speed * kind.pace)
	local front = (way + UP * climb).Unit
	local across = front:Cross(UP).Unit
	local lean = (kind.lean * math.clamp(bend * kind.tight, -1, 1) + 0.03 * math.sin(t * 0.21)) * flow
	local bow, swing = kind.body * effort * math.sin(phase), kind.tail * effort * math.sin(phase - kind.lag)
	-- A whale's tail beats up and down, a shark's from side to side.
	local function turned(angle: number): CFrame
		return if kind.upright then CFrame.Angles(0, angle, 0) else CFrame.Angles(angle, 0, 0)
	end
	local world = CFrame.fromMatrix(at, across, across:Cross(front), -front) * CFrame.Angles(0, 0, lean) * CFrame.new(0, 0, -kind.pivot) * turned(bow) * CFrame.new(0, 0, kind.pivot)
	table.insert(parts, body.part)
	table.insert(frames, if body.turn then world * body.turn else world)
	if body.tail then
		table.insert(parts, body.tail)
		table.insert(frames, world * body.joint * turned(swing + kind.hang) * body.rest)
	end
end

local function updateWildlife(view: CFrame, diver: Vector3, t: number, dt: number, flow: number)
	debug.profilebegin("ReefLife animals")
	for _, giant in giants do
		updateGiant(giant, view.Position, t, dt, flow)
	end
	for _, school in schools do
		updateSchool(school, view.Position, view.LookVector, diver, t, dt, flow)
	end
	debug.profileend()
end
-- Called now and then. When the kit is complete, whatever was made before it makes way for the real models.
local function checkKit(dt: number)
	if kitHere then
		return
	end
	patience -= dt
	kitHere = isKitHere()
	if not kitHere then
		return
	end
	for _, giant in giants do
		if giant.body then
			drop(giant.body)
		end
		giant.body, giant.there = nil, 0
	end
	for _, school in schools do
		for _, fish in school.fish do
			if fish.body then
				drop(fish.body)
			end
			fish.body, fish.there = nil, 0
		end
	end
	-- Load the meshes now rather than when each animal is first seen.
	task.spawn(function()
		ContentProvider:PreloadAsync({ shared:WaitForChild("Tidegarden") })
	end)
end

------------------------------------------------------------------ fans and grass
type Frond = { part: BasePart, foot: CFrame, rest: CFrame, seed: number, soft: number }
local fronds: { [Instance]: Frond } = {}
local nearFronds: { Frond } = {}
local function addFrond(part: Instance)
	if part:IsA("BasePart") then
		local foot = part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0)
		fronds[part] = {
			part = part, foot = foot, rest = CFrame.new(0, part.Size.Y / 2, 0), seed = part.Position.X * 0.13 + part.Position.Z * 0.09,
			soft = if part.Name == "SeaGrass" then 0.11 else 0.045,
		}
	end
end
CollectionService:GetInstanceAddedSignal("SeaEggSway"):Connect(addFrond)
CollectionService:GetInstanceRemovedSignal("SeaEggSway"):Connect(function(part)
	fronds[part] = nil
end)
for _, part in CollectionService:GetTagged("SeaEggSway") do
	addFrond(part)
end
local function findFronds(eye: Vector3, reach: number)
	table.clear(nearFronds)
	for _, f in fronds do
		if (f.foot.Position - eye).Magnitude < reach then
			table.insert(nearFronds, f)
		end
	end
end
local function updateFronds(now: number)
	for _, f in nearFronds do
		-- One slow surge crosses the reef; each plant answers it in its own time.
		local surge = math.sin(now * 0.62 + f.seed) + 0.35 * math.sin(now * 1.37 + f.seed * 3.1)
		table.insert(parts, f.part)
		table.insert(frames, f.foot * CFrame.Angles(surge * f.soft, 0, math.cos(now * 0.53 + f.seed * 1.7) * f.soft * 0.5) * f.rest)
	end
end

------------------------------------------------------------------ specks and bubbles
local function pin(name: string, at: Vector3, size: Vector3): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Transparency = name, size, at, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
local function fade(peak: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, peak), NumberSequenceKeypoint.new(0.7, peak), NumberSequenceKeypoint.new(1, 1) })
end
local specks = pin("Specks", Vector3.new(0, 80, 500), Vector3.new(70, 34, 70))
local drift = Instance.new("ParticleEmitter")
drift.Texture = "rbxasset://textures/whiteCircle.png"
drift.Size = NumberSequence.new(0.07, 0.05)
drift.Transparency = fade(0.45)
drift.Color = ColorSequence.new(Color3.fromRGB(226, 248, 238))
drift.LightEmission, drift.LightInfluence = 0.5, 0.6
drift.Lifetime = NumberRange.new(6, 10)
drift.Speed = NumberRange.new(0.2, 0.7)
drift.SpreadAngle = Vector2.new(180, 180)
drift.Acceleration = Vector3.new(0.05, -0.02, 0.03)
drift.Parent = specks

local moon = Config.Nests[3].at
local motes = pin("MoonMotes", moon + Vector3.new(2, 4, 4), Vector3.new(52, 20, 48))
local glimmer = Instance.new("ParticleEmitter")
glimmer.Texture = "rbxasset://textures/whiteCircle.png" -- round. glow.png is a spiked star close to the lens
glimmer.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(0.5, 0.12), NumberSequenceKeypoint.new(1, 0.04) })
glimmer.Transparency = fade(0.25)
glimmer.Color = ColorSequence.new(Color3.fromRGB(120, 226, 255), Color3.fromRGB(168, 150, 255))
glimmer.LightEmission, glimmer.LightInfluence = 1, 0
glimmer.Lifetime = NumberRange.new(5, 9)
glimmer.Speed = NumberRange.new(0.3, 0.9)
glimmer.SpreadAngle = Vector2.new(60, 60)
glimmer.Parent = motes

local ember = pin("EmberMotes", Config.Nests[2].at + Vector3.new(6, 2, 10), Vector3.new(44, 12, 36))
local flecks = glimmer:Clone()
flecks.Size = NumberSequence.new(0.1, 0.03)
flecks.Color = ColorSequence.new(Color3.fromRGB(255, 150, 70), Color3.fromRGB(226, 52, 40))
flecks.Parent = ember

-- Petals of light that sink from the Heartbloom. Large, as they are seen from the reefs across the lane.
local crown = pin("HeartMotes", Config.Heart + Vector3.new(6, -30, 6), Vector3.new(60, 50, 110))
local petals = glimmer:Clone()
petals.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 0.2) })
petals.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 140, 200))
petals.Lifetime, petals.Acceleration = NumberRange.new(8, 13), Vector3.new(0.12, -0.18, 0.05)
petals.Parent = crown

-- Now and then a small cloud of plankton lights up ahead of the diver, and goes out again.
local cloud = pin("Plankton", Vector3.zero, Vector3.new(9, 5, 9))
local plankton = glimmer:Clone()
plankton.Color = ColorSequence.new(Color3.fromRGB(110, 255, 226), Color3.fromRGB(90, 170, 255))
plankton.Enabled, plankton.Speed = false, NumberRange.new(0.1, 0.5)
plankton.Parent = cloud
local planktonIn = 12
local function updatePlankton(frame: CFrame, dt: number)
	planktonIn -= dt
	if planktonIn <= 0 then
		planktonIn = (if few then 30 else 14) + math.random() * 16
		local at = frame * Vector3.new(math.random(-26, 26), math.random(-6, 8), -math.random(34, 58))
		cloud.Position = Vector3.new(at.X, math.clamp(at.Y, 68, 130), at.Z)
		plankton:Emit(if few then 9 else 24)
	end
end

-- The heart of each big tree breathes, one slow breath in eight seconds.
local hearts: { [Instance]: number } = {}
local function updateHearts(now: number)
	for _, light in CollectionService:GetTagged("SeaEggHeartLight") do
		local full = hearts[light] or (light :: PointLight).Brightness
		hearts[light] = full
		;(light :: PointLight).Brightness = full * (0.88 + 0.12 * math.sin(now * 0.78))
	end
end

local function setRates()
	drift.Rate, glimmer.Rate, flecks.Rate = if few then 5 else 16, if few then 3 else 8, if few then 2 else 7
	petals.Rate = if few then 2 else 6
end
setRates()

local vent = pin("Bubbles", Vector3.zero, Vector3.new(1.4, 0.2, 1.4))
local bubbles = Instance.new("ParticleEmitter")
bubbles.Texture = "rbxasset://textures/whiteCircle.png"
bubbles.Size = NumberSequence.new(0.12, 0.34)
bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.8, 0.65), NumberSequenceKeypoint.new(1, 1) })
bubbles.Color = ColorSequence.new(Color3.fromRGB(206, 246, 255))
bubbles.Lifetime = NumberRange.new(3.5, 6)
bubbles.Speed = NumberRange.new(2.5, 4.5)
bubbles.SpreadAngle = Vector2.new(9, 9)
bubbles.EmissionDirection = Enum.NormalId.Top
bubbles.Enabled = false
bubbles.Parent = vent

-- The Ember Lion's vents: amber bubbles that wobble upward and lean with the current. Fewer on phones and low graphics.
local chimneys: { [Instance]: { ParticleEmitter } } = {}
local AMBER = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 176, 60)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 112, 30)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 96)),
})
local function addChimney(mouth: Instance)
	if not mouth:IsA("Attachment") or chimneys[mouth] then
		return
	end
	local stream = bubbles:Clone()
	stream.Name, stream.Color = "Stream", AMBER
	stream.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1.1) })
	stream.Lifetime, stream.Speed, stream.SpreadAngle = NumberRange.new(5, 8), NumberRange.new(4, 6.5), Vector2.new(8, 8)
	stream.Acceleration, stream.LightEmission, stream.LightInfluence = Vector3.new(-0.35, 0.1, -0.2), 0.1, 0
	stream.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) })
	stream.Parent = mouth
	-- Slow warm haze over the opening.
	local haze = bubbles:Clone()
	haze.Name, haze.Texture = "Haze", "rbxasset://textures/particles/smoke_main.dds"
	haze.Color, haze.Size = ColorSequence.new(Color3.fromRGB(255, 150, 70), Color3.fromRGB(120, 110, 170)), NumberSequence.new(3, 10)
	haze.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.86), NumberSequenceKeypoint.new(1, 1) })
	haze.Lifetime, haze.Speed, haze.RotSpeed, haze.Rotation = NumberRange.new(5, 7), NumberRange.new(2, 3), NumberRange.new(-12, 12), NumberRange.new(0, 360)
	haze.Acceleration, haze.LightEmission, haze.LightInfluence = Vector3.new(-0.5, 0, -0.3), 0.35, 0.3
	haze.Parent = mouth
	chimneys[mouth] = { stream, haze }
end
CollectionService:GetInstanceAddedSignal("SeaEggVent"):Connect(addChimney)
CollectionService:GetInstanceRemovedSignal("SeaEggVent"):Connect(function(mouth)
	chimneys[mouth] = nil
end)
for _, mouth in CollectionService:GetTagged("SeaEggVent") do
	addChimney(mouth)
end
local function updateChimneys(eye: Vector3, still: boolean)
	for mouth, pair in chimneys do
		local near = not still and ((mouth :: Attachment).WorldPosition - eye).Magnitude < (if few then 90 else 170)
		pair[1].Enabled, pair[1].Rate = near, if few then 4 else 11
		pair[2].Enabled, pair[2].Rate = near and not few, 2.2
	end
end

local bubbleIn = 2
local function updateBubbles(eye: Vector3, dt: number)
	bubbleIn -= dt
	if bubbleIn > 0 then
		return
	end
	bubbleIn = if lite() then 4 + math.random() * 5 else 1.5 + math.random() * 3.5
	local rocks = Config.BubbleRocks
	local at = rocks[math.random(#rocks)]
	for _ = 1, 8 do
		if (at - eye).Magnitude < 90 then
			break
		end
		at = rocks[math.random(#rocks)]
	end
	if (at - eye).Magnitude < 90 then
		vent.Position = at
		bubbles:Emit(math.random(3, 8))
	end
end

------------------------------------------------------------------ loop
-- Reduce Motion does not stop the clock dead: it runs down, and tails and leaning settle with it. `life` is how awake the
-- scenery is. Whoever starts with it on sees the animals at a moment when the whale and the shark are both in view.
local life = if GuiService.ReducedMotionEnabled then 0 else 1
local held, clock, look = 0, if life == 0 then Config.StillAt else 0, 0
RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.25)
	local still = GuiService.ReducedMotionEnabled
	life = math.clamp(life + (if still then -dt else dt) / Config.Settle, 0, 1)
	local flow = smooth(life)
	clock += dt * flow
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	table.clear(parts)
	table.clear(frames)
	held += dt
	if held >= (if few then 1 / 20 else 1 / 45) then
		local step = held
		held = 0
		updateMood(eye, step, clock)
		look -= step
		if look <= 0 then
			look = 0.5
			checkKit(0.5)
			if few ~= lite() then
				few = not few
				setRates()
			end
			findFronds(eye, if few then 45 else 85)
			specks.Position = eye + camera.CFrame.LookVector * 48
			drift.Enabled = not still
			glimmer.Enabled = not still and (eye - moon).Magnitude < 170
			updateChimneys(eye, still)
			petals.Enabled = not still and (eye - crown.Position).Magnitude < 420
			flecks.Enabled = not still and (eye - ember.Position).Magnitude < 150
		end
		if not still then
			updateBubbles(eye, step)
			updatePlankton(camera.CFrame, step)
			updateHearts(clock)
		end
		updateFronds(clock)
	end
	updateWildlife(camera.CFrame, camera.Focus.Position, clock, dt, flow)
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
