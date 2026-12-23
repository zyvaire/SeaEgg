--!strict
-- The hatching of a giant creature, where its owner put the egg. Tidecrown: water winds up round the egg, golden lightning
-- strikes it, and the dragon itself pours up out of the sea bed and away round the reef. Lunara: a crescent and its stars
-- gather behind the egg, moonlight breaks it, and its light climbs to open water and unfolds. Everyone near sees the same
-- show; only the owner's camera follows it, by the same rules as the Supernova. Cosmetic: the server hatched it already.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local BaseLayout = require(shared:WaitForChild("BaseLayout"))
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local TidecrownConfig = require(shared:WaitForChild("TidecrownConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local ExoticTypes = require(script.Parent:WaitForChild("Exotics"):WaitForChild("ExoticTypes"))
local ExoticView = require(script.Parent.Exotics:WaitForChild("ExoticView"))
local TidecrownBody = require(script.Parent.Exotics:WaitForChild("TidecrownBody"))
local HatchDirector = require(script.Parent:WaitForChild("HatchDirector"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local HatchSupernova = require(script.Parent:WaitForChild("HatchSupernova"))

type Hatch = HatchSupernova.Hatch
type Piece = HatchSupernova.Piece
type Shard = { part: BasePart, offset: CFrame, out: Vector3, spin: Vector3 }
type Colours = { main: Color3, second: Color3, bright: Color3, dark: Color3 }
-- What both shows work with. Positions given to `pen` are from the spot on the sand, with the world's axes.
type Stage = {
	hatch: Hatch, scale: number, studs: number, ground: Vector3, lite: boolean, root: Part,
	pen: HatchLines.Painter, colours: Colours, random: Random,
	light: PointLight, pool: Part, back: Part,
	plan: ExoticRoute.Plan, ring: ExoticRoute.Path, -- where it will swim, in the world
	inside: (at: Vector3, room: number) -> Vector3, -- the nearest spot with that much room to the fence
	clear: (at: Vector3, room: number) -> Vector3, -- the same, brought out in front of the clam or the trainer
	past: (at: Vector3) -> number, -- how far a place is beyond the water of the reef; less than 0 inside it
	view: () -> Vector3,
}
type Show = {
	length: number, hit: number,
	egg: (t: number) -> CFrame, -- the egg before it bursts
	draw: (t: number, since: number) -> (), -- light, before and after
	path: ExoticRoute.Path, along: (since: number) -> (number, number), -- the creature's way, how far along it is and its speed
	seen: (since: number) -> number, -- how much of it can be seen
	camera: (t: number, since: number, side: Vector3) -> (Vector3, Vector3), -- from where, at what
	reveal: (since: number) -> number,
}

local HatchExotic = {}
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local TAU = 2 * math.pi
local sin, cos = math.sin, math.cos
local LEAVE = 0.6
local current: Instance? = nil
local letGo: (() -> ())? = nil

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function out(t: number): number
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end

-- A smooth way from `from`, leaving straight up, onto the ring at `join`. Before its start it is straight down.
local function rising(from: Vector3, ring: ExoticRoute.Path, join: number, pull: number): (ExoticRoute.Path, number)
	local goal = (ring(join)).Position
	local way = (ring(join)).LookVector
	local gap = (goal - from).Magnitude * pull
	local points: { Vector3 }, lengths = {}, { [0] = 0 }
	local COUNT = 60
	for i = 0, COUNT do
		local u = i / COUNT
		local u2, u3 = u * u, u * u * u
		points[i] = from * (2 * u3 - 3 * u2 + 1) + Y * gap * (u3 - 2 * u2 + u) + goal * (3 * u2 - 2 * u3) + way * gap * (u3 - u2)
		if i > 0 then
			lengths[i] = lengths[i - 1] + (points[i] - points[i - 1]).Magnitude
		end
	end
	local total = lengths[COUNT]
	local flat = ((goal - from) * Vector3.new(1, 0, 1))
	local ahead = if flat.Magnitude > 1 then flat.Unit else way
	local function facing(at: Vector3, along: Vector3): CFrame
		local steep = math.max(0, along.Y) -- its back turns from the way it is going to the light above
		return CFrame.lookAlong(at, along, Y * (1 - steep) - ahead * steep)
	end
	return function(s)
		if s <= 0 then
			return facing(from + Y * s, Y), 0
		elseif s >= total then
			return ring(join + s - total)
		end
		local low, high = 0, COUNT
		while high - low > 1 do
			local middle = (low + high) // 2
			if lengths[middle] <= s then
				low = middle
			else
				high = middle
			end
		end
		local part = (s - lengths[low]) / math.max(1e-3, lengths[high] - lengths[low])
		local before = points[math.min(low + 1, COUNT)] - points[math.max(low - 1, 0)]
		local after = points[math.min(high + 1, COUNT)] - points[math.max(high - 1, 0)]
		return facing(points[low]:Lerp(points[high], part), before.Unit:Lerp(after.Unit, part).Unit), 0
	end, total
end

------------------------------------------------------------------ Tidecrown: water and golden lightning
local STRIKES = { 1.05, 1.7, 2.3, 2.75, 3.25 }
local SPANS = 4
local SWAY = 0.1 -- water the beating tail and its fin need beyond the resting spine, in its own lengths

-- Ropes of running water: each a few curved beams end to end, with a bright thread inside.
type Rope = { points: { Attachment }, wide: { Beam }, core: { Beam }, shown: number }
local function newRopes(stage: Stage, count: number): { Rope }
	local ropes = {}
	for i = 1, count do
		local rope: Rope = { points = {}, wide = {}, core = {}, shown = -1 }
		for k = 0, SPANS do
			rope.points[k] = Instance.new("Attachment")
			rope.points[k].Parent = stage.root
		end
		for k = 1, SPANS do
			for layer = 1, 2 do
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = rope.points[k - 1], rope.points[k]
				beam.FaceCamera = true
				beam.Segments = 12
				beam.LightInfluence = 0
				beam.Color = ColorSequence.new(if layer == 2 then stage.colours.bright elseif i % 2 == 0 then stage.colours.main else stage.colours.main:Lerp(stage.colours.bright, 0.55))
				beam.LightEmission = if layer == 1 then 0.35 else 0.6
				if layer == 1 then
					beam.Texture = TidecrownConfig.Pictures.Flow
					beam.TextureMode = Enum.TextureMode.Stretch
					beam.TextureLength = 1
					beam.TextureSpeed = -1.6
				end
				beam.ZOffset = if layer == 1 then 0 else 0.15
				beam.Parent = stage.root
				table.insert(if layer == 1 then rope.wide else rope.core, beam)
			end
		end
		ropes[i] = rope
	end
	return ropes
end

-- `at(h)` is where the rope is at each height, 0 to 1.
local function drawRope(rope: Rope, at: (h: number) -> Vector3, width: number, opacity: number)
	for k = 0, SPANS do
		local h = k / SPANS
		local along = (at(h + 0.01) - at(h - 0.01)).Unit
		local side = along:Cross(Y)
		rope.points[k].CFrame = CFrame.fromMatrix(at(h), along, if side.Magnitude > 0.01 then side.Unit else X)
	end
	local step = math.round(opacity * 20) / 20
	for k = 1, SPANS do
		local a, b = (k - 1) / SPANS, k / SPANS
		local bend = (rope.points[k].Position - rope.points[k - 1].Position).Magnitude * 0.35
		for layer, beam in { rope.wide[k], rope.core[k] } do
			local w = if layer == 1 then width else width * 0.13
			beam.Width0, beam.Width1 = w * (1 - 0.6 * a), w * (1 - 0.6 * b)
			beam.CurveSize0, beam.CurveSize1 = bend, bend
			if rope.shown ~= step then
				local from, to = step * (if a == 0 then 0 else 1 - a ^ 2), step * (1 - b ^ 2)
				beam.Enabled = step > 0
				beam.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1 - from), NumberSequenceKeypoint.new(0.3, 1 - step * (1 - (a + 0.3 / SPANS) ^ 2)), NumberSequenceKeypoint.new(1, 1 - to),
				})
			end
		end
	end
	rope.shown = step
end

local function tide(stage: Stage): Show
	local pen, colours, scale, studs = stage.pen, stage.colours, stage.scale, stage.studs
	local hit = 2.75
	-- When the spine points up, the underside swings toward the fence.
	-- Leave room for the full ventral reach plus three studs during the turn.
	local reachDown = ExoticConfig.Kinds[stage.hatch.species].down * studs
	local mouth = stage.clear(stage.inside(stage.ground, math.max(stage.plan.side, reachDown) + 3), studs * 0.3 + 2)
	local shift = mouth - stage.ground
	-- Where on its round it joins: far enough to straighten out, and ahead of where it is going. Its tail swings wide as it
	-- levels out, so the best place is the first of these where the whole body stays inside the fence on the way.
	local places = {}
	for i = 0, 35 do
		local s = i / 36 * math.max(1, stage.plan.round)
		local at = stage.ring(s)
		local gap = (at.Position - mouth) * Vector3.new(1, 0, 1)
		places[i + 1] = { s = s, cost = math.abs(gap.Magnitude - math.max(26, studs * 0.7)) / 20 - (if gap.Magnitude > 1 then gap.Unit:Dot(at.LookVector) else 0) * 1.6 }
	end
	table.sort(places, function(a, b)
		return a.cost < b.cost
	end)
	local join, least = places[1].s, math.huge
	for _, place in places do
		local climb, long = rising(mouth, stage.ring, place.s, 1.15)
		local over = -math.huge
		for k = 1, 8 do -- from standing straight up to swimming level
			for _, at in TidecrownBody.trace(studs, climb, long * 0.5 + k / 8 * (long * 0.5 + studs)) do
				over = math.max(over, stage.past(at))
			end
		end
		if over < least then
			join, least = place.s, over
		end
		if over < -SWAY * studs then
			break
		end
	end
	local path, reach = rising(mouth, stage.ring, join, 1.15)
	local pace = studs / 1.55
	local finish = (reach + studs * 0.6) / pace + 1.5
	local tall = math.min(48, 14 + studs * 0.42)
	local wide = 3.2 * scale + studs * 0.055
	local ropes = newRopes(stage, if stage.lite then 4 else 7)
	-- Bubbles pour up inside the water.
	local spring = HatchLines.part(stage.root, "Spring", Enum.PartType.Block, colours.bright)
	spring.Size = Vector3.new(wide * 1.7, 0.4, wide * 1.7)
	local foam = Instance.new("ParticleEmitter")
	foam.Texture = TidecrownConfig.Pictures.Bubble
	foam.Color = ColorSequence.new(colours.bright)
	foam.LightInfluence, foam.LightEmission = 0, 0.4
	foam.Rate = 0
	foam.Lifetime = NumberRange.new(0.7, 1.3)
	foam.Speed = NumberRange.new(tall * 0.35, tall * 0.8)
	foam.SpreadAngle = Vector2.new(7, 7)
	foam.EmissionDirection = Enum.NormalId.Top
	foam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2 * scale, 0.1), NumberSequenceKeypoint.new(1, 0.7 * scale, 0.4 * scale) })
	foam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 1) })
	foam.Parent = spring
	local shapes: { { Vector3 } } = {}
	local shaped = -1

	local function bolt(which: number, power: number, t: number)
		if t - shaped > 0.06 or t < shaped then
			shaped = t
			table.clear(shapes)
		end
		local points = shapes[which]
		if not points then
			points = {}
			local top = Vector3.new(stage.random:NextNumber(-1, 1), 0, stage.random:NextNumber(-1, 1)) * tall * 0.45
			for k = 0, 9 do
				local h = k / 9
				local loose = if k == 0 or k == 9 then 0 else tall * 0.075
				points[k] = top * (1 - h) + shift * h + Y * (tall * 1.5 * (1 - h) + 1.6 * scale * h) + stage.random:NextUnitVector() * loose
			end
			shapes[which] = points
		end
		for k = 0, 8 do
			local thick = (0.5 + studs * 0.008) * (1 - k * 0.05)
			pen.line(points[k], points[k + 1], thick * 1.5, thick * 1.4, colours.second, power, -0.2)
			pen.line(points[k], points[k + 1], thick * 0.5, thick * 0.45, Color3.new(1, 1, 0.9), power)
			if k == 3 or k == 5 then
				local side = (points[k + 1] - points[k]):Cross(Y).Unit * tall * 0.16 * (if k == 3 then 1 else -1)
				pen.line(points[k], points[k] + side - Y * tall * 0.12, thick * 1.5, 0.1, colours.second, 0.8 * power)
			end
		end
	end

	return {
		length = hit + finish, hit = hit, path = path,
		egg = function(t)
			local lift = smooth((t - 0.9) / 1.6) * (2 + studs * 0.05)
			local shake = 0.05 + 0.13 * (t / hit) ^ 2
			return CFrame.new(shift * smooth((t - 0.9) / 1.6) + Y * lift) * CFrame.Angles(sin(t * 31) * shake, smooth((t - 1) / 1.7) * TAU * 1.5, cos(t * 27) * shake)
		end,
		draw = function(t, since)
			local gather = smooth(t / 1.7)
			local fall = 1 - smooth((since - 1.1) / 1.3)
			local centre = shift * gather
			HatchLines.disc(stage.pool, stage.ground + centre + Y * 0.08, Y, (wide * 1.5 + 2) * gather, 0.85 * gather * fall)
			-- Ripples run in along the sand until it bursts, then out.
			for i = 0, 3 do
				local k = (t * 0.55 + i / 4) % 1
				local r = if since < 0 then wide * (3.4 - 2.6 * k) else wide * (1 + 3 * k)
				pen.ring(centre + Y * 0.25, X, Z, r, i, 0, 0.3 + studs * 0.003, colours.bright, 0.6 * sin(k * math.pi) * gather * fall, 8)
			end
			-- Ropes of water wind up round the egg and stand round the dragon as it comes.
			local up = tall * smooth((t - 0.35) / 2.1) * fall ^ 0.5
			for i, rope in ropes do
				drawRope(rope, function(h)
					local a = i / #ropes * TAU + h * 3.4 - t * 3.3
					local r = wide * (0.72 + 0.6 * h * h + 0.1 * sin(h * 7 + t * 4 + i)) * (1 + 0.4 * smooth(since / 0.4))
					return centre + Vector3.new(cos(a) * r, h * up + 0.2, sin(a) * r)
				end, (2.1 + studs * 0.04) * gather, fall * gather)
			end
			spring.CFrame = CFrame.new(stage.ground + centre + Y * 0.3)
			foam.Rate = if t > 0.5 and fall > 0.6 then (if stage.lite then 30 else 80) else 0
			-- Spray thrown out when it breaks the surface of the sand.
			if since > 0 and since < 1.5 then
				for i = 1, if stage.lite then 10 else 18 do
					local a, k = i * 2.4, 0.7 + 0.3 * sin(i * 7)
					local way = Vector3.new(cos(a), 0, sin(a))
					local function at(s: number): Vector3
						return centre + way * (wide * 0.7 + studs * 0.3 * k * s) + Y * studs * (0.62 * k * s - 0.5 * s * s)
					end
					pen.line(at(since), at(math.max(0, since - 0.16)), 0.4 + studs * 0.008, 0.1, colours.bright, 0.9 * (1 - since / 1.5))
				end
				pen.ring(centre + Y * 0.5, X, Z, wide + studs * 0.42 * out(since / 1.1), 0, 0, 0.5 + studs * 0.03 * (1 - since / 1.5), colours.second, 0.9 * (1 - out(since / 1.3)), 6)
			end
			local flash = 0
			for i, at in STRIKES do
				local age = t - at
				if age >= 0 and age < 0.28 then
					local power = (1 - age / 0.28) ^ 0.6
					flash = math.max(flash, power)
					bolt(i, power, t)
				end
			end
			stage.light.Color = colours.main:Lerp(colours.second, flash)
			stage.light.Brightness = (1.2 * gather + 3.5 * flash) * fall
		end,
		along = function(since)
			return since * pace * (0.75 + 0.25 * smooth(since / 0.8)) - studs * 0.05, pace
		end,
		seen = function()
			return 1
		end,
		reveal = function(since)
			return math.max(0, since)
		end,
		camera = function(t, since, side)
			local back = smooth((t - 0.8) / 1.9)
			local away = (9 + 3 * scale) * (1 - back) + math.clamp(studs * 0.95, 34, 76) * back
			local follow = smooth(since / 1.1)
			local head = path(math.max(0, since) * pace)
			local target = (Y * (2 + tall * 0.24 * back)):Lerp(head.Position - stage.ground - head.LookVector * studs * 0.28, follow * 0.62)
			return side * away + Y * (4 + studs * 0.13 * back + 5 * follow), target
		end,
	}
end

------------------------------------------------------------------ Lunara: moon and stars
local function celestial(stage: Stage): Show
	local pen, colours, scale, studs = stage.pen, stage.colours, stage.scale, stage.studs
	local hit, climb = 2.9, 1.25 -- when it breaks, and how long the light takes to reach open water
	-- The nearest place on its round.
	local goal, near = stage.ring(0), math.huge
	for i = 0, 23 do
		local at = stage.ring(i / 24 * math.max(1, stage.plan.round))
		local gap = ((at.Position - stage.ground) * Vector3.new(1, 0, 1)).Magnitude
		if gap < near then
			goal, near = at, gap
		end
	end
	local middle = goal.Position - stage.ground
	local lift = 3 + 1.4 * scale
	local eye = (stage.view() - goal.Position) * Vector3.new(1, 0, 1)
	local rest = CFrame.lookAlong(goal.Position, if eye.Magnitude > 1 then eye.Unit else goal.LookVector)
	local moon = 5.5 * scale + 2
	local function star(p: Vector3, size: number, colour: Color3, seen: number, right: Vector3)
		pen.line(p - right * size, p + right * size, size * 0.24, size * 0.24, colour, seen)
		pen.line(p - Y * size * 1.5, p + Y * size * 1.5, size * 0.24, size * 0.24, colour, seen)
	end
	-- A crescent facing the viewer, thick in its middle and gone at the points.
	local function crescent(centre: Vector3, right: Vector3, r: number, turn: number, seen: number, open: number)
		local u = right * cos(turn) + Y * sin(turn)
		local v = Y * cos(turn) - right * sin(turn)
		local parts = 8
		local span = 4.5 * open / parts
		for i = 0, parts - 1 do
			local function thick(k: number): number
				return r * 0.2 * (1 - (2 * k / parts - 1) ^ 2) + 0.03
			end
			local from = -math.pi / 2 - 4.5 * open / 2 + i * span
			pen.arc(centre, u, v, r, from, span, thick(i) * 2, thick(i + 1) * 2, colours.second, seen * 0.4, -0.4)
			pen.arc(centre, u, v, r, from, span, thick(i), thick(i + 1), colours.bright, seen)
		end
	end
	return {
		length = hit + climb + 4.1, hit = hit,
		path = function()
			return rest, 0
		end,
		egg = function(t)
			local up = smooth((t - 0.5) / 2)
			return CFrame.new(Y * (lift * up + 0.3 * sin(t * 2.4) * up)) * CFrame.Angles(0, t * 0.9 * up, 0.12 * sin(t * 1.7) * up)
		end,
		draw = function(t, since)
			local view = (stage.view() - stage.ground - Y * lift).Unit
			local right = Y:Cross(view)
			right = if right.Magnitude > 0.05 then right.Unit else X
			local gather = smooth(t / 1.9)
			local gone = 1 - smooth((since - 0.5) / 0.9)
			local centre = Y * (lift + 1.6 * scale)
			-- A window of night opens behind the egg, with the moon and its stars in it.
			local behind = centre - view * 3.4 * scale
			HatchLines.disc(stage.back, stage.ground + behind, view, moon * 1.35 * gather, 0.93 * gather * gone)
			HatchLines.disc(stage.pool, stage.ground + Y * 0.08, Y, (moon + 1) * gather, 0.8 * gather * gone)
			crescent(behind + view * 0.4, right, moon * (0.55 + 0.45 * gather), 0.75 - 0.5 * gather, gather * gone, smooth((t - 0.3) / 1.8))
			pen.ring(behind + view * 0.2, right, Y, moon * 1.35 * gather, t * 0.2, 0, 0.35, colours.main, 0.9 * gather * gone, 6)
			local count = if stage.lite then 7 else 12
			local before: Vector3? = nil
			for i = 1, count do
				local a, r = i * 2.4 + 0.4, moon * (0.35 + 0.85 * ((i * 0.618) % 1))
				local p = behind + view * 0.5 + (right * cos(a) + Y * sin(a)) * r
				local seen = smooth((t - 0.25 - i * 0.1) / 0.4) * gone * (0.65 + 0.35 * sin(t * 5 + i * 2))
				star(p, (0.32 + 0.2 * (i % 3)) * scale, if i % 2 == 0 then colours.bright else colours.main:Lerp(colours.bright, 0.5), seen, right)
				if before and i % 4 ~= 1 then
					pen.line(before, p, 0.07 * scale, 0.07 * scale, colours.bright, 0.45 * smooth((t - 0.6 - i * 0.12) / 0.5) * gone)
				end
				before = p
			end
			-- Moonlight comes down in shafts and closes on the egg.
			local pour = smooth((t - 1.1) / 1.2) * (1 - smooth((since - 0.15) / 0.5))
			for i = 1, 5 do
				local a = i / 5 * TAU + t * 0.5
				local r = moon * 0.75 * (1 - 0.85 * smooth((t - 1.4) / 1.5))
				local foot = Vector3.new(cos(a) * r, 0.2, sin(a) * r)
				pen.line(foot + Y * (18 + studs * 0.4), foot, 0.4, 1.5 * scale, colours.bright, 0.4 * pour, -0.3)
			end
			for i = 1, 2 do
				local tilt = CFrame.Angles(0.5 * (i * 2 - 3), 0, 0.4)
				local r = (3.1 + 0.5 * i) * scale * (1.3 - 0.3 * gather)
				pen.ring(centre, tilt.RightVector, tilt.LookVector, r, t * (2.2 - i), 0.5, 0.2 * scale, if i == 1 then colours.second else colours.main, gather * (1 - smooth(since / 0.3)), 3)
			end
			-- It breaks: one star of light, which climbs to where it will live.
			if since > 0 then
				local k = smooth(since / climb)
				local arc = Y * 6 * sin(k * math.pi)
				local spot = centre:Lerp(middle, k) + arc
				local glow = 1 - smooth((since - climb - 0.1) / 0.8)
				star(spot, (2 + studs * 0.05) * (0.6 + 0.6 * smooth((since - climb + 0.3) / 0.4)), colours.bright, glow, right)
				star(spot, (3 + studs * 0.08) * (0.6 + 0.4 * sin(since * 9) ^ 2), colours.second, glow * 0.6, (right + Y).Unit)
				for i = 1, 7 do
					local a = math.max(0, k - i * 0.035)
					local b = math.max(0, k - (i - 1) * 0.035)
					local function at(u: number): Vector3
						return centre:Lerp(middle, u) + Y * 6 * sin(u * math.pi)
					end
					pen.line(at(b), at(a), (1.4 + studs * 0.015) * (1 - (i - 1) / 7), (1.4 + studs * 0.015) * (1 - i / 7), if i < 3 then colours.bright else colours.main, 0.85 * (1 - i / 9) * glow)
				end
				pen.ring(centre, right, Y, moon * (0.4 + 1.5 * out(since / 0.8)), 0, 0, 0.7 * scale, colours.second, 1 - out(since / 0.9), 6)
				local open = since - climb
				if open > 0 and open < 2.2 then -- three rings spread behind it as it unfolds
					for i = 0, 2 do
						local s = math.clamp((open - i * 0.22) / 1.5, 0, 1)
						pen.ring(middle - view * studs * 0.12, right, Y, studs * (0.08 + 0.46 * out(s)), i, 0, (0.5 + studs * 0.012) * (1 - s), if i == 1 then colours.main else colours.second, 0.9 * (1 - s) * smooth(s / 0.1), 6)
					end
				end
				stage.light.Parent = stage.back
			end
			stage.light.Color = colours.bright:Lerp(colours.main, 0.35)
			stage.light.Brightness = 1.6 * gather * gone + 3 * math.max(0, 1 - math.abs(since) / 0.3)
		end,
		along = function()
			return 0, 0
		end,
		seen = function(since)
			return smooth((since - climb + 0.1) / 0.9)
		end,
		reveal = function(since)
			return since - climb + 0.95 -- its wings gather in the light and then open wide
		end,
		camera = function(t, since, side)
			local back = smooth((t - 0.6) / 1.8)
			local away = (8 + 3 * scale) * (1 - back) + (13 + 7 * scale) * back
			local rise = smooth((since - 0.15) / 1.2)
			local close = side * away + Y * (4 + 2 * scale)
			local wide = middle + rest.LookVector * math.clamp(studs * 1.02, 34, 80) - Y * studs * 0.12
			return close:Lerp(wide, rise), (Y * (lift + 1.2 * scale)):Lerp(middle + Y * studs * 0.03, rise)
		end,
	}
end

local STYLES: { [string]: (stage: Stage) -> Show } = { Tide = tide, Celestial = celestial }

------------------------------------------------------------------ running a show
local function plotAt(at: Vector3): Instance?
	local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
	local plots = sanctuary and sanctuary:FindFirstChild("Plots")
	for _, plot in if plots then plots:GetChildren() else {} do
		local origin = plot:FindFirstChild("Origin")
		if origin and origin:IsA("BasePart") then
			local x, z = PlacementRules.toLocal(origin.CFrame, at)
			if math.abs(x) <= 58 and z >= -4 and z <= 148 then
				return plot
			end
		end
	end
	return nil
end

function HatchExotic.retire()
	local old = current
	current = nil
	if letGo then
		letGo()
		letGo = nil
	end
	if old then
		old:Destroy()
	end
end

local function perform(root: Part, hatch: Hatch, pieces: { Piece }, own: boolean, calm: boolean, live: () -> boolean)
	local kind = ExoticConfig.Kinds[hatch.species]
	local scale, studs = SizeConfig.ById[hatch.size].scale, kind.studs[hatch.size]
	local ground = hatch.at.Position
	root.CFrame = CFrame.new(ground)
	local plot = plotAt(ground)
	local origin = if plot then (plot:FindFirstChild("Origin") :: BasePart).CFrame else CFrame.new(ground) * CFrame.new(0, 0, 60)
	local contents = plot and plot:FindFirstChild("Contents")
	local swimmers = {}
	for _, part in if contents then contents:GetChildren() else {} do
		local berth = part:GetAttribute("Berth") :: number?
		if berth then
			table.insert(swimmers, { species = part:GetAttribute("Species") :: string, size = part:GetAttribute("Size") :: string, berth = berth })
		end
	end
	local plan = ExoticRoute.plan(hatch.species, hatch.size)
	local loop = ExoticRoute.path(plan, ExoticRoute.find(hatch.species, hatch.size, swimmers) or 0)

	local colours: Colours = { main = kind.hatch.main, second = kind.hatch.second, bright = kind.hatch.bright, dark = kind.hatch.dark }
	if hatch.mutation ~= "Normal" then -- the mutation shows in the water or the moon before anyone sees the body
		local mutation = MutationConfig.ById[hatch.mutation].colour
		colours.main = colours.main:Lerp(mutation, 0.75)
		colours.bright = mutation:Lerp(Color3.new(1, 1, 1), 0.55)
	end
	local light = Instance.new("PointLight")
	light.Range = math.min(60, 14 * scale + studs * 0.3)
	light.Brightness = 0
	light.Shadows = false
	light.Parent = root
	local stage: Stage = {
		root = root, hatch = hatch, scale = scale, studs = studs, ground = ground, lite = ExoticView.modest(),
		pen = HatchLines.new(root), colours = colours, random = Random.new(),
		light = light, pool = HatchLines.part(root, "Pool", Enum.PartType.Cylinder, colours.dark), back = HatchLines.part(root, "Back", Enum.PartType.Cylinder, colours.dark),
		plan = plan,
		ring = function(along)
			local at, bend = loop(along)
			return origin * at, bend
		end,
		inside = function(at, room)
			local x, z = PlacementRules.toLocal(origin, at)
			local water = ExoticConfig.Water
			return PlacementRules.toWorld(origin, math.clamp(x, room - water.side, water.side - room), math.clamp(z, water.front + room, water.back - room), 0, 0).Position
		end,
		clear = function(at, room)
			local x, z = PlacementRules.toLocal(origin, at)
			for _, r in BaseLayout.Blocked do
				if r.z0 > 90 and x > r.x0 - room and x < r.x1 + room then
					z = math.min(z, r.z0 - room)
				end
			end
			return PlacementRules.toWorld(origin, x, z, 0, 0).Position
		end,
		past = function(at)
			local x, z = PlacementRules.toLocal(origin, at)
			local water = ExoticConfig.Water
			return math.max(math.abs(x) - water.side, water.front - z, z - water.back)
		end,
		view = function()
			return workspace.CurrentCamera.CFrame.Position
		end,
	}
	local show = (STYLES[kind.hatch.style] or celestial)(stage)

	local egg = ItemModels.egg(hatch.egg, hatch.size)
	local body = egg.PrimaryPart :: BasePart
	egg:PivotTo(hatch.at)
	egg.Parent = root
	local shards: { Shard } = {}
	for i, piece in pieces do
		local part = piece.part:Clone()
		part.Size *= scale
		shards[i] = {
			part = part, offset = CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation, out = hatch.at:VectorToWorldSpace(piece.out),
			spin = stage.random:NextUnitVector() * 5,
		}
	end

	-- The real creature, made before the show so that nothing is built in the middle of it.
	local folder = Instance.new("Folder")
	folder.Name = "Revealed"
	local path: ExoticRoute.Path = if calm then stage.ring else show.path
	local art: ExoticTypes.Art = ExoticView.make(hatch.species, hatch.size, hatch.mutation, path, CFrame.new((path(0)).Position - Y * studs * 0.3), studs, true, 0, folder)
	art.detail(0, false)
	art.draw(-studs * 4, 0, 0, true)
	ExoticView.fade(folder, 1)
	folder.Parent = root
	art.start()

	local lens = if own and not calm then HatchSupernova.newLens() else nil
	letGo = if lens then lens.release else letGo
	local eye = (workspace.CurrentCamera.CFrame.Position - ground) * Vector3.new(1, 0, 1)
	local side = if eye.Magnitude > 0.5 then eye.Unit else Z
	local before: { [Instance]: boolean } = {}
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		before[part] = true
	end
	local function arrived(): boolean -- its owner has put it to live already: two of it would be one too many
		for _, part in CollectionService:GetTagged("SeaEggCreature") do
			if not before[part] and part:GetAttribute("Owner") == hatch.owner and part:GetAttribute("Species") == hatch.species then
				return true
			end
		end
		return false
	end

	EggEffects.play("Crack", root)
	local length, hit = if calm then 4.2 else show.length, if calm then 0.9 else show.hit
	local start = os.clock()
	local burst, level, shown, checked, struck = false, 0, -1, 0, 0
	local leaving: number? = nil
	local from = hatch.at
	while live() do
		local t = os.clock() - start
		if t > checked then
			checked = t + 0.15
			if not leaving and (t >= length or arrived()) then
				leaving = t
			end
		end
		local gone = if leaving then math.clamp((t - leaving) / LEAVE, 0, 1) else 0
		if gone >= 1 then
			break
		end
		local since = t - hit
		stage.pen.begin(0.35)
		if calm then
			HatchLines.disc(stage.pool, ground + Y * 0.08, Y, 4 * scale * smooth(t), 0.6 * smooth(t) * (1 - smooth((t - 2.6) / 1)))
			stage.pen.ring(Y * 0.3, X, Z, 4 * scale, 0, 0, 0.4, colours.second, smooth(t) * (1 - smooth((t - 2.6) / 1)))
		else
			show.draw(t, since)
			while STRIKES[struck + 1] and t >= STRIKES[struck + 1] and kind.hatch.style == "Tide" do
				struck += 1
				EggEffects.play("Fanfare" .. (if struck >= 4 then 3 else 1), root)
			end
		end
		if leaving and gone > 0 then -- it becomes light and goes to its owner's hands
			local owner = Players:GetPlayerByUserId(hatch.owner)
			local hands = owner and owner.Character
			if hands and not calm then
				local goal = hands:GetPivot().Position - ground
				local at = path((show.along(since))).Position - ground
				for i = 1, 12 do
					local spread = Vector3.new(cos(i * 2.4), sin(i * 1.7), sin(i * 2.4)) * studs * 0.22
					local a, b = smooth(gone * 1.25 - i * 0.02), smooth(gone * 1.25 - i * 0.02 - 0.12)
					stage.pen.line((at + spread):Lerp(goal, a), (at + spread):Lerp(goal, b), 0.6, 0.1, if i % 2 == 0 then colours.bright else colours.second, 1 - gone * 0.6)
				end
			end
		end
		stage.pen.finish()

		if since < 0 then
			from = if calm then hatch.at else CFrame.new(ground) * show.egg(t) * hatch.at.Rotation
			egg:PivotTo(from)
		elseif not burst then
			burst = true
			local middle = body.CFrame
			from = middle
			egg:Destroy()
			for _, shard in shards do
				shard.part.Parent = root
			end
			EggEffects.play("Hatch", root)
			EggEffects.burst(middle.Position, (if calm then 0.8 else 2) * scale, nil, colours.bright)
		end
		if burst then
			for _, shard in shards do
				local away = shard.out * scale * (if calm then 1 else 8) * (1 - math.exp(-2.8 * since)) + Y * (2.4 * since - 3 * since * since)
				shard.part.CFrame = (from + away) * (if calm then CFrame.identity else CFrame.Angles(shard.spin.X * since, shard.spin.Y * since, shard.spin.Z * since)) * shard.offset
				shard.part.Transparency = math.clamp((since - 0.7) / 0.7, 0, 1)
			end
			local along, speed = show.along(since)
			local seen = (if calm then smooth(since / 0.9) else show.seen(since)) * (1 - smooth(gone))
			if math.abs(seen - shown) > 0.004 then
				shown = seen
				ExoticView.fade(folder, 1 - seen)
			end
			local wanted = if leaving or seen < 0.35 then 0 elseif stage.lite then 2 else 3
			if level ~= wanted then
				level = wanted
				art.detail(level, not stage.lite)
				art.loud(level > 0 and not calm)
			end
			if calm then
				art.draw(0, workspace:GetServerTimeNow() % 86400, 0, true)
			elseif seen > 0 or not leaving then
				art.draw(along, t + 100, speed, false, show.reveal(since))
			end
		end
		if lens then
			local at, look = show.camera(t, since, side)
			local shake = if since > 0 and since < 0.6 then 0.5 * (1 - since / 0.6) ^ 2 else 0
			local wobble = Vector3.new(sin(t * 71), sin(t * 83 + 1), sin(t * 59 + 2)) * shake
			lens.step(t, CFrame.lookAt(ground + at + wobble, ground + look), 62, leaving ~= nil)
		end
		RunService.PreRender:Wait()
	end
	-- The camera finishes its way home after everything else has gone.
	folder:Destroy()
	if lens then
		local late = os.clock()
		while live() and os.clock() - late < 1.2 do
			local at, look = show.camera(os.clock() - start, os.clock() - start - hit, side)
			if lens.step(os.clock() - start, CFrame.lookAt(ground + at, ground + look), 62, true) <= 0.001 then
				break
			end
			RunService.PreRender:Wait()
		end
	end
end

-- Plays the show and returns when it is over. `pieces` are the egg's own shell, cut by HatchView.
function HatchExotic.play(hatch: Hatch, pieces: { Piece }, own: boolean)
	local mode = Players.LocalPlayer:GetAttribute("SeaEggHatchFX")
	local calm = GuiService.ReducedMotionEnabled or mode == "Reduced" or mode == "Off"
	local root = HatchLines.part(workspace, "SeaEggExoticHatch", Enum.PartType.Block, Color3.new())
	root.Size = Vector3.one * 0.1
	Debris:AddItem(root, 20)
	if own then
		HatchDirector.retire()
		HatchExotic.retire()
		current = root
	end
	local ok, problem = pcall(perform, root, hatch, pieces, own, calm, function(): boolean
		return root.Parent ~= nil and (not own or current == root)
	end)
	if own and current == root then
		HatchExotic.retire()
	end
	root:Destroy()
	if not ok then
		warn("Exotic hatch show failed:", problem)
	end
end

return HatchExotic
