--!strict
--!native
-- Cosmetic only: moving caustic light, kelp sway and ambient fish, all on this client.
-- It never touches the diver, the camera or input. Low graphics does less work, and Reduce Motion holds everything still.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local GraphicsLevel = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("GraphicsLevel"))

-- rate: steps a second. kelp: studs within which blades sway. fish: the share of its FarAt within which a fish swims. It has
-- to match `near` in ReefDetail, or fish in view would hang still. net: share of the caustic nets' reach. fine: every strand
-- of light has a wide glow and a narrow core, otherwise one line between the two. bends: straight pieces in a strand.
-- rest: only fish close by move on every step, the rest on every other.
type Tier = { rate: number, kelp: number, fish: number, net: number, fine: boolean, bends: number, rest: boolean }
local FULL: Tier = { rate = 40, kelp = 170, fish = 1, net = 1, fine = true, bends = 7, rest = false }
-- Medium: everything is there, over a shorter distance.
local MID: Tier = { rate = 30, kelp = 125, fish = 0.72, net = 0.8, fine = true, bends = 5, rest = true }
local ULTRA: Tier = { rate = 45, kelp = 210, fish = 1, net = 1.18, fine = true, bends = 9, rest = false }
local LOW: Tier = { rate = 30, kelp = 90, fish = 0.45, net = 0.6, fine = false, bends = 4, rest = true }

local TIERS: { [string]: Tier } = { Low = LOW, Medium = MID, High = FULL, Ultra = ULTRA }

-- What moves this step. The two lists are reused, so a step makes no new tables.
local parts: { BasePart }, frames: { CFrame } = {}, {}
local count = 0
local function move(part: BasePart, frame: CFrame)
	count += 1
	parts[count] = part
	frames[count] = frame
end

------------------------------------------------------------------ kelp
type Blade = { parts: { BasePart }, rest: { CFrame }, joints: { CFrame }, back: { CFrame }, phase: number, at: Vector3 }
local blades: { [Instance]: Blade } = {}

local function addBlade(model: Instance)
	local sections, rest, joints, back = {}, {}, {}, {}
	for i = 1, 3 do
		local p = model:WaitForChild("Section" .. i, 5) :: BasePart?
		if not p then
			return
		end
		sections[i] = p
		rest[i] = p.CFrame
		joints[i] = CFrame.new(p.CFrame:PointToWorldSpace(p:GetAttribute("Joint") :: Vector3))
		back[i] = joints[i]:Inverse()
	end
	blades[model] = { parts = sections, rest = rest, joints = joints, back = back, phase = model:GetAttribute("Phase") :: number, at = rest[1].Position }
end
CollectionService:GetInstanceAddedSignal("SeaEggKelp"):Connect(addBlade)
CollectionService:GetInstanceRemovedSignal("SeaEggKelp"):Connect(function(model)
	blades[model] = nil
end)
for _, model in CollectionService:GetTagged("SeaEggKelp") do
	task.spawn(addBlade, model)
end

local EASE = 30 -- studs over which the sway dies away at the edge, so a blade never stops or starts with a jump
local function swayKelp(now: number, eye: Vector3, look: Vector3, reach: number)
	local gust = (script:GetAttribute("Gust") or 0) :: number -- a passing current, from ReefEvents
	for _, blade in blades do
		local to = blade.at - eye
		local away = to.Magnitude
		-- Blades behind the camera, and those ReefDetail leaves out, can wait.
		if away >= reach or to:Dot(look) < -12 or blade.parts[1].Transparency >= 1 then
			continue
		end
		local much = math.min(1, (reach - away) / EASE)
		local moved = CFrame.identity
		for i = 1, 3 do
			local t = now * 0.75 + blade.phase - i * 0.7
			local bend = CFrame.Angles((math.sin(t) * 0.045 + gust * 0.1) * i * much, 0, math.sin(t * 0.7 + 1) * 0.03 * i * much)
			moved = moved * blade.joints[i] * bend * blade.back[i]
			move(blade.parts[i], moved * blade.rest[i])
		end
	end
end

------------------------------------------------------------------ fish
type Fish = { part: BasePart, n: number, lag: number, side: number, up: number }
type School = { fish: { Fish }, centre: Vector3, reach: Vector2, wide: number, pace: number, far: number, always: boolean }
local schools: { [Instance]: School } = {}

local function readSchool(model: Instance)
	local reach = model:GetAttribute("Reach") :: Vector2
	local wide = math.max(reach.X, reach.Y)
	local fish: { Fish } = {}
	local far, always = 0, false
	for i, part in model:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(fish, {
				part = part, n = i,
				lag = i * 1.6 / reach.X * (1 + i % 3 * 0.25),
				side = (i * 7 % 5 - 2) * 0.9,
				up = (i * 5 % 4 - 1.5) * 1.3,
			})
			far = math.max(far, (part:GetAttribute("FarAt") or 115) :: number)
			always = always or not part:HasTag("SeaEggNear") -- ReefDetail never hides these, so they must keep swimming
		end
	end
	schools[model] = {
		fish = fish, centre = model:GetAttribute("Centre") :: Vector3, reach = reach, wide = wide,
		pace = (model:GetAttribute("Speed") :: number) / wide, far = far, always = always,
	}
end
local listeners: { [Instance]: { RBXScriptConnection } } = {}
local function addSchool(model: Instance)
	readSchool(model)
	local function again()
		readSchool(model)
	end
	-- Fish can stream in after their school.
	listeners[model] = { model.ChildAdded:Connect(again), model.ChildRemoved:Connect(again) }
end
CollectionService:GetInstanceAddedSignal("SeaEggSchool"):Connect(addSchool)
CollectionService:GetInstanceRemovedSignal("SeaEggSchool"):Connect(function(model)
	for _, listener in listeners[model] or {} do
		listener:Disconnect()
	end
	listeners[model] = nil
	schools[model] = nil
end)
for _, model in CollectionService:GetTagged("SeaEggSchool") do
	addSchool(model)
end

-- One uneven loop for the school.
local function along(school: School, t: number): Vector3
	local centre = school.centre
	local wide = 1 + 0.12 * math.sin(2 * t + centre.X) - 0.08
	return centre + Vector3.new(math.cos(t) * school.reach.X * wide, math.sin(t * 2 + centre.Z) * 1.6, math.sin(t) * school.reach.Y * wide)
end

local function moveFish(now: number, eye: Vector3, look: Vector3, tier: Tier, every: boolean)
	for _, school in schools do
		local to = school.centre - eye
		local away = to.Magnitude - school.wide
		local seen = if school.always then 420 else school.far * tier.fish + 10 -- fish stray a few studs from the loop
		if away > seen or to:Dot(look) < -school.wide - 8 then
			continue -- too far to see, or all of it behind the camera
		elseif not every and away > 45 then
			continue
		end
		for _, fish in school.fish do
			-- Each fish keeps its own place in the loop, a little early or late, and leans into the turns.
			local n = fish.n
			local a = now * school.pace - fish.lag + math.sin(now * 0.23 + n * 1.9) * 0.05
			local side, up = fish.side + math.sin(now * 0.41 + n) * 0.5, fish.up + math.sin(now * 0.4 + n) * 0.7
			local back, here, next = along(school, a - 0.09), along(school, a), along(school, a + 0.09)
			local ahead = (next - back).Unit
			local right = ahead:Cross(Vector3.yAxis).Unit
			local turn = ((next - here).Unit - (here - back).Unit):Dot(right)
			move(fish.part, CFrame.lookAlong(here + right * side + Vector3.new(0, up, 0), ahead) * CFrame.Angles(0, math.sin(now * 5 + n * 1.7) * 0.13, -math.clamp(turn * 4, -0.6, 0.6)))
		end
	end
end

------------------------------------------------------------------ caustics
-- A drifting net of curved light strands, kept around the camera and fixed to the world.
-- Nodes sit on a loose honeycomb, wander slowly, and pull the strands between them.
-- Strands that drop out of reach are kept for the next ones that come in, so swimming makes no new instances.
-- Every line of light is a draw call of its own, and the sand has hundreds. So on the sand the glow round a strand gives way to a
-- wider core with distance (THIN), where the two can no longer be told apart, and a line too faint to see is not drawn at all.
local THIN = NumberRange.new(38, 62) -- studs
local WIDER = 1.1 -- how much wider the core gets by then
local FAINT = 0.035
type Look = { width: number, alpha: number, color: Color3? }
type Node = { home: Vector2, spot: Vector3, step: number, sun: number }
type Strand = { a: Attachment, b: Attachment, beams: { Beam }, alpha: { number }, curve: number, step: number, wide: number }
type Net = {
	y: number, pitch: number, reach: number, wander: number, speed: number, fine: { Look }, plain: { Look },
	color: Color3, anchor: BasePart, down: boolean, patchy: number, clear: number, knot: number, looks: { Look }, tier: Tier?,
	nodes: { [number]: Node }, strands: { [number]: Strand }, spare: { Strand },
}
local MOON = Vector2.new(80, 800)
local LANE_X, HOME_Z, FAR_Z = 0, 0, 0 -- read from CausticSheet

local function hash(x: number, y: number): number
	return (math.sin(x * 127.1 + y * 311.7) * 43758.5453) % 1
end

-- Honeycomb corner (column, row) in studs, pushed off the grid so no two cells match.
local function corner(net: Net, column: number, row: number): Vector2
	local lift = if (column + row) % 2 == 0 then 0.25 else -0.25
	local push = Vector2.new(hash(column, row) - 0.5, hash(row + 31, column - 7) - 0.5) * 1.5
	return Vector2.new(column * 0.87 + push.X, row * 1.5 + lift + push.Y) * net.pitch
end

local function inside(net: Net, p: Vector2): boolean
	return net.down or (math.abs(p.X) < LANE_X and p.Y > HOME_Z and p.Y < FAR_Z)
end

-- The seabed is terrain past the shell arch. Its height is read once for each square of a grid, when light first gets there.
local GRID, LEVEL = 3, 60
local seabed = RaycastParams.new()
seabed.FilterType = Enum.RaycastFilterType.Include
seabed.FilterDescendantsInstances = { workspace.Terrain }
local heights: { [number]: number } = {}
local function heightAt(column: number, row: number): number
	local id = column * 4096 + row
	local known = heights[id]
	if known then
		return known
	end
	local hit = workspace:Raycast(Vector3.new(column * GRID, 84, row * GRID), Vector3.new(0, -26, 0), seabed)
	if not hit then
		return 0 -- not streamed in yet, or the flat floor at home
	end
	local high = math.max(0, hit.Position.Y - LEVEL)
	heights[id] = high
	return high
end
local function riseAt(x: number, z: number): number
	if z < 524 then
		return 0
	end
	local c, r = x / GRID, z / GRID
	local c0, r0 = math.floor(c), math.floor(r)
	local u, v = c - c0, r - r0
	local a = heightAt(c0, r0) * (1 - u) + heightAt(c0 + 1, r0) * u
	local b = heightAt(c0, r0 + 1) * (1 - u) + heightAt(c0 + 1, r0 + 1) * u
	return a * (1 - v) + b * v + 0.35
end

local SUN = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("ReefLifeConfig")).SunSpots
-- Under an arch or a cliff the sand gets less light. One look toward the sun for each corner, the first time it is used.
local shade = RaycastParams.new()
shade.FilterType = Enum.RaycastFilterType.Include
local function sunAt(p: Vector2): number
	local reef = workspace:FindFirstChild("SeaEggHeartbloom")
	if not reef then
		return 1
	end
	shade.FilterDescendantsInstances = { reef }
	if workspace:Raycast(Vector3.new(p.X, 64, p.Y), Lighting:GetSunDirection() * 130, shade) then
		return 0.22
	end
	-- Stronger where a shaft of sunlight comes down.
	local more = 0
	for _, spot in SUN do
		local away = (p - Vector2.new(spot.x, spot.z)).Magnitude / (spot.wide * 1.1)
		more = math.max(more, spot.power * math.exp(-away * away))
	end
	return 0.88 + 0.5 * more
end

local function nodeAt(net: Net, column: number, row: number): Node
	local id = column * 4096 + row
	local node = net.nodes[id]
	if not node then
		node = { home = corner(net, column, row), spot = Vector3.zero, step = -1, sun = 1 }
		if not net.down then
			node.sun = sunAt(node.home)
		end
		net.nodes[id] = node
	end
	return node
end

-- Where a node has drifted to. Up to three strands meet in it, so it is worked out once a step.
local function spotOf(net: Net, node: Node, now: number, step: number): Vector3
	if node.step ~= step then
		local p, w = node.home, net.wander
		local x = p.X + math.sin(now * net.speed + p.Y * 0.21) * w + math.sin(now * net.speed * 0.63 + p.X * 0.33) * w * 0.7
		local z = p.Y + math.cos(now * net.speed * 0.87 + p.X * 0.19) * w + math.cos(now * net.speed * 0.55 + p.Y * 0.29) * w * 0.7
		node.spot = Vector3.new(x, if net.down then net.y else net.y + riseAt(x, z), z)
		node.step = step
	end
	return node.spot
end

local function newStrand(net: Net, bends: number): Strand
	local strand: Strand = { a = Instance.new("Attachment"), b = Instance.new("Attachment"), beams = {}, alpha = {}, curve = 0, step = 0, wide = 0 }
	for l in net.looks do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = strand.a, strand.b
		beam.Segments = bends
		beam.LightInfluence = 0
		-- Additive light through the middle of a soft mask: bright centre, no hard edge.
		beam.LightEmission = 1
		beam.Texture = "rbxasset://textures/shadowblurmask.png"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 0.02
		beam.TextureSpeed = 0
		beam:SetTextureOffset(0.5)
		beam.Color = ColorSequence.new(net.looks[l].color or net.color)
		beam.Parent = net.anchor
		strand.beams[l] = beam
	end
	return strand
end

-- Hides a strand without touching its beams' own settings: a beam whose ends are nowhere is not drawn.
local function putAway(strand: Strand)
	strand.a.Parent, strand.b.Parent = nil, nil
end

local function clear(net: Net)
	for _, list: { [any]: Strand } in { net.strands :: any, net.spare :: any } do
		for key, strand in list do
			strand.a:Destroy()
			strand.b:Destroy()
			for _, beam in strand.beams do
				beam:Destroy()
			end
			list[key] = nil
		end
	end
end

local function updateStrand(net: Net, tier: Tier, column: number, row: number, k: number, from: Node, to: Node, away: number, reach: number, now: number, step: number, look: Vector3, eye: Vector3)
	local id = (column * 4096 + row) * 2 + k
	local seed = hash(column + k * 3, row)
	local strand = net.strands[id]
	local fresh = strand == nil
	local thin = if net.down or #net.looks < 2 then 0 else math.clamp((away - THIN.Min) / (THIN.Max - THIN.Min), 0, 1)
	if fresh then
		strand = table.remove(net.spare) or newStrand(net, tier.bends)
		for l, beam in strand.beams do
			local wide = net.looks[l].width * (if l == 2 then 1 + WIDER * thin else 1)
			beam.Width0, beam.Width1 = wide * (0.5 + seed * 1.1), wide * (1.6 - seed)
			strand.alpha[l] = -1
			if not net.down then
				-- Golden everywhere, and cold in the Moon Manta's nest.
				local cold = math.clamp((62 - (from.home - MOON).Magnitude) / 26, 0, 1)
				beam.Color = ColorSequence.new((net.looks[l].color or net.color):Lerp(Color3.fromRGB(96, 190, 255), cold * 0.9))
			end
		end
		strand.wide = thin
		strand.a.Parent, strand.b.Parent = net.anchor, net.anchor
		net.strands[id] = strand
	elseif math.abs(thin - strand.wide) > 0.07 or thin ~= strand.wide and (thin == 0 or thin == 1) then
		strand.wide = thin
		local wide = net.looks[2].width * (1 + WIDER * thin)
		strand.beams[2].Width0, strand.beams[2].Width1 = wide * (0.5 + seed * 1.1), wide * (1.6 - seed)
	end
	strand.step = step
	-- What is behind the camera keeps its last shape. It has drifted a little by the time the camera turns round.
	if not fresh and (from.home.X - eye.X) * look.X + (from.home.Y - eye.Z) * look.Z < -2 * net.pitch then
		return
	end
	local p, q = spotOf(net, from, now, step), spotOf(net, to, now, step)
	local along = q - p
	local length = along.Magnitude
	local bow = (seed - 0.5) * 1.1 + math.sin(now * net.speed + seed * 9) * 0.22
	local dir = along.Unit
	local side = dir:Cross(Vector3.yAxis)
	local out, back = (dir + side * bow).Unit, (dir - side * bow).Unit
	-- Beams leave along local X and spread along local Y, so Y must lie level.
	strand.a.WorldCFrame = CFrame.fromMatrix(p, out, out:Cross(Vector3.yAxis))
	strand.b.WorldCFrame = CFrame.fromMatrix(q, back, back:Cross(Vector3.yAxis))
	local curve = length * 0.4
	local bent = math.abs(curve - strand.curve) > 0.01
	if bent then
		strand.curve = curve
	end
	local fade = math.clamp((away / reach - net.clear) / (1 - net.clear), 0, 1)
	local pulse = 0.12 * math.sin(now * net.speed * 1.7 + seed * 40)
	-- Light gathers in some places and thins out in others, and those places wander. Less of it gets to the deep end.
	local pool = math.clamp(math.noise(p.X / 52, p.Z / 52, now * 0.02) * 1.5 + 0.5, 0, 1)
	local share = (1 - net.patchy + net.patchy * pool) * math.min(from.sun, to.sun)
	if not net.down then
		share *= 1 - 0.3 * math.clamp((p.Z - 640) / 180, 0, 1)
	end
	for l, beam in strand.beams do
		if bent or fresh then
			beam.CurveSize0, beam.CurveSize1 = curve, curve
		end
		-- A new sequence only when the light has changed enough to see: this used to be most of the script's garbage.
		local alpha = net.looks[l].alpha * (1 - fade) * (0.85 + pulse) * share
		if not net.down then
			alpha *= if l == 1 then 1 - thin else 1 - 0.15 * thin
			alpha = if alpha < FAINT then 0 else alpha
		end
		if math.abs(alpha - strand.alpha[l]) > 0.008 or alpha == 0 and strand.alpha[l] ~= 0 then
			strand.alpha[l] = alpha
			local on = alpha > 0
			if beam.Enabled ~= on then
				beam.Enabled = on
				if on then
					beam:SetTextureOffset(0.5) -- forgotten while a beam is off: without this it shows the empty edge of the mask
				end
			end
			if not on then
				continue
			end
			beam.Transparency = NumberSequence.new({
				-- On the sand the light gathers where strands meet, overhead it is quiet there.
				NumberSequenceKeypoint.new(0, math.max(0, 1 - alpha * net.knot)),
				NumberSequenceKeypoint.new(0.3, math.max(0, 1 - alpha * (0.7 + seed * 0.4))),
				NumberSequenceKeypoint.new(0.7, math.max(0, 1 - alpha * (1.1 - seed * 0.4))),
				NumberSequenceKeypoint.new(1, math.max(0, 1 - alpha * net.knot)),
			})
		end
	end
end

local function updateNet(net: Net, tier: Tier, eye: Vector3, look: Vector3, now: number, step: number)
	if net.tier ~= tier then
		clear(net)
		net.tier = tier
		net.looks = if tier.fine then net.fine else net.plain
	end
	local reach = net.reach * tier.net
	local cw, rh = net.pitch * 0.87, net.pitch * 1.5
	local flat = Vector2.new(eye.X, eye.Z)
	for column = math.floor((eye.X - reach) / cw), math.ceil((eye.X + reach) / cw) do
		for row = math.floor((eye.Z - reach) / rh), math.ceil((eye.Z + reach) / rh) do
			local from = nodeAt(net, column, row)
			local away = (from.home - flat).Magnitude
			if away > reach or not inside(net, from.home) then
				continue
			end
			updateStrand(net, tier, column, row, 1, from, nodeAt(net, column + 1, row), away, reach, now, step, look, eye)
			if (column + row) % 2 == 0 then
				updateStrand(net, tier, column, row, 2, from, nodeAt(net, column, row + 1), away, reach, now, step, look, eye)
			end
		end
	end
	for id, strand in net.strands do
		if strand.step ~= step then
			putAway(strand)
			table.insert(net.spare, strand)
			net.strands[id] = nil
		end
	end
end

local nets: { Net } = {}
-- Two sheets of ripples slide over each other at different speeds, so the pattern never comes round again in sight.
local sheets: { { sheet: Texture, along: Vector2 } } = {}
task.spawn(function()
	local water = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water")
	local sheet = water:WaitForChild("CausticSheet") :: BasePart
	local surface = water:WaitForChild("Surface") :: BasePart
	for i, child in surface:GetChildren() do
		if child:IsA("Texture") then
			table.insert(sheets, { sheet = child, along = child:GetAttribute("Flow") or Vector2.new(1.5, 1) })
		end
	end
	LANE_X = sheet.Size.X / 2 - 2
	HOME_Z = sheet.Position.Z - sheet.Size.Z / 2 + 2
	FAR_Z = sheet.Position.Z + sheet.Size.Z / 2 - 2
	table.insert(nets, {
		y = sheet.Position.Y + 0.02, pitch = 7.2, reach = 108, wander = 1.5, speed = 0.8, down = false, clear = 0.55, knot = 0.95,
		-- An amber glow round a pale golden line.
		fine = { { width = 3.4, alpha = 0.27, color = Color3.fromRGB(255, 158, 48) }, { width = 0.95, alpha = 0.7 } }, plain = { { width = 1.5, alpha = 0.6 } },
		color = Color3.fromRGB(255, 208, 104), anchor = sheet, patchy = 0.45, looks = {}, tier = nil, nodes = {}, strands = {}, spare = {},
	})
	table.insert(nets, {
		y = surface.Position.Y - 1.2, pitch = 34, reach = 300, wander = 7, speed = 0.5, down = true, clear = 0.45, knot = 0.4,
		fine = { { width = 17, alpha = 0.13 }, { width = 4.5, alpha = 0.13 } }, plain = { { width = 13, alpha = 0.16 } },
		color = Color3.fromRGB(150, 240, 255), anchor = surface, patchy = 0.8, looks = {}, tier = nil, nodes = {}, strands = {}, spare = {},
	})
	-- Broad soft patches: the sky through the crests of the waves.
	table.insert(nets, {
		y = surface.Position.Y - 2, pitch = 88, reach = 430, wander = 16, speed = 0.22, down = true, clear = 0.45, knot = 0.4,
		fine = { { width = 96, alpha = 0.15 } }, plain = { { width = 96, alpha = 0.15 } },
		color = Color3.fromRGB(110, 226, 255), anchor = surface, patchy = 0.95, looks = {}, tier = nil, nodes = {}, strands = {}, spare = {},
	})
end)

------------------------------------------------------------------ loop
local elapsed, clock, step = 0, 0, 0
RunService.PreRender:Connect(function(dt)
	elapsed += dt
	local tier = TIERS[GraphicsLevel.current()]
	if elapsed < 1 / tier.rate - 0.002 then
		return
	end
	if not GuiService.ReducedMotionEnabled then
		clock += math.min(elapsed, 0.25)
	end
	elapsed = 0
	step += 1
	local view = workspace.CurrentCamera.CFrame
	local eye, look = view.Position, view.LookVector
	table.clear(parts)
	table.clear(frames)
	count = 0
	-- With `rest`, even steps move everything and odd steps move the light, so no step does it all.
	local every = not tier.rest or step % 2 == 0
	if every then
		swayKelp(clock, eye, look, tier.kelp)
	end
	moveFish(clock, eye, look, tier, every)
	if count > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, s in sheets do
		s.sheet.OffsetStudsU, s.sheet.OffsetStudsV = clock * s.along.X, clock * s.along.Y
	end
	-- The nets take turns. The sand gets every other one, the slow ones overhead share the rest.
	local turn = if not tier.rest then step elseif every then -1 else step // 2
	local net = if turn >= 0 then nets[if turn % 2 == 0 then 1 elseif turn % 4 == 1 then 2 else 3] else nil
	if net then
		updateNet(net, tier, eye, look, clock, step)
	end
end)
