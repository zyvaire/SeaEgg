--!strict
-- Veilwing's hatch, a door between the stars. It goes quiet, and stars wake one by one in a ring on the sand round the egg.
-- Lines join them, crystals rise, and their light runs in to the shell until it is drawn all over. Then the water behind it
-- tears from top to bottom and opens on a midnight sky. Two eyes look out; the shell falls away and Veilwing comes through,
-- holds still while it opens its wings to their full width, calls once, and swims off as the tear closes into stars behind
-- it. VeilFlight says where it moves and where the camera stands; HatchExotic runs the show.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("VeilwingConfig"))
local EggConfig = require(shared:WaitForChild("EggConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local HatchStage = require(script.Parent:WaitForChild("HatchStage"))
local VeilFlight = require(script.Parent:WaitForChild("VeilFlight"))

type Crystal = { part: BasePart, a: number, r: number, after: number, high: number, size: number }
type Spark = { a: number, r: number, deep: number, size: number }

local HatchVeil = {}
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local TAU = 2 * math.pi
local HIT = 3.4
local TEAR = 2 -- when the water tears
local CLOSE = 2.7 -- seconds after the burst that the tear begins to close: it swims off as it does
local SHUT = 0.95 -- and how long that takes
local LOUD = Config.Hatch.Loud
local HUSH = 0.32 -- how long everything holds its breath before the burst
local CALL = 1.75 -- when it calls, after the burst: its jaw is widest a moment later
local TICKS = { 1.5, 2.1, 2.6, 2.95 } -- when the shell is heard to crack
local WATER = Color3.fromRGB(200, 232, 255)
local EYES = { Vector3.new(-0.045, -0.016, -0.275), Vector3.new(0.045, -0.016, -0.275) } -- in its own wingspans
local smooth, out, sound, puffs = HatchStage.smooth, HatchStage.out, HatchStage.sound, HatchStage.puffs
local sin, cos = math.sin, math.cos

local function onShell(u: number, a: number, size: number): Vector3
	local c = cos(math.pi * u)
	local r = 1.03 * sin(math.pi * u) * (1 + 0.17 * c) * size
	return Vector3.new(cos(a) * r, 1.25 * (1 - c) * size, sin(a) * r)
end

function HatchVeil.new(stage: HatchStage.Stage): HatchStage.Show
	local pen, colours, scale, studs, random, lite = stage.pen, stage.colours, stage.scale, stage.studs, stage.random, stage.lite
	local dim = 1 - 0.7 * math.min(colours.main.R, colours.main.G, colours.main.B)
	local ground = stage.ground
	local shell = EggConfig.EggScale * scale
	local flight = VeilFlight.new(stage, HIT, shell)
	local mouth = flight.mouth
	local shift = mouth - ground
	local turn = stage.hatch.at.Rotation
	local ringed = 2.4 * scale + studs * 0.05 -- how wide the ring of stars on the sand is
	-- The ring of starlight stays in its owner's reef, and never washes over the camera.
	local wide = math.clamp(math.min(-stage.past(mouth) - 1, (flight.eye - flight.middle).Magnitude * 0.62), 6, studs * 0.7)
	local thin = 0.05 + 0.03 * scale

	-- The ring on the sand: stars, some near and some far, and which of them are joined.
	local COUNT = if lite then 8 else 12
	local stars: { Vector3 } = {}
	for i = 1, COUNT do
		local a = i / COUNT * TAU + random:NextNumber(-0.09, 0.09)
		stars[i] = Vector3.new(cos(a), 0, sin(a)) * ringed * (if i % 2 == 0 then 1 else 0.78) + Y * 0.2
	end
	local fractures: { { Vector3 } } = {}
	for i = 1, if lite then 4 else 7 do
		local a = i / (if lite then 4 else 7) * TAU
		local line = {}
		for k = 0, 5 do
			line[k + 1] = onShell(0.16 + k * 0.12, a + random:NextNumber(-0.24, 0.24), shell * 1.02)
		end
		fractures[i] = line
	end
	local source = shared:WaitForChild("LunaraModels"):WaitForChild("Satellite") :: MeshPart -- the crystal drawn for Lunara
	local crystals: { Crystal } = {}
	for i = 1, if lite then 5 else 10 do
		local part = source:Clone()
		part:ClearAllChildren()
		local size = random:NextNumber(0.5, 1) * (0.55 + 0.4 * scale)
		part.Name, part.TextureID, part.Material = "Shard", "", Enum.Material.Neon
		part.Color = if i % 3 == 0 then colours.second else colours.main:Lerp(colours.dark, if i % 2 == 0 then 0.35 else 0.1)
		part.Size = source.Size * Vector3.new(0.3, 0.75, 0.3) * size
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		part.Parent = stage.root
		crystals[i] = {
			part = part, a = i * 2.4, r = ringed * random:NextNumber(0.72, 1.1), after = 1.2 + i * 0.09, size = size,
			high = random:NextNumber(1.4, 4.4) * (0.6 + 0.4 * scale),
		}
	end

	-- The tear. Its frame faces the way Veilwing comes; a place in it is given in halves of its width and height, and how far
	-- behind its face in studs.
	local door = flight.rift - ground
	local across, tall = flight.across, flight.tall
	local function interior(name: string, colour: Color3): Part
		local part = HatchLines.part(stage.root, name, Enum.PartType.Block, colour)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	local night = interior("Night", colours.dark)
	local depths: { Part } = {} -- a glow that grows toward its heart
	for i = 1, 3 do
		depths[i] = interior("Dusk", colours.dark:Lerp(colours.main, 0.1 + 0.13 * i))
	end
	stage.pool.Color = colours.dark:Lerp(colours.main, 0.6)
	local clouds = puffs(night, Config.Pictures.Cloud, colours.main, 0.6)
	clouds.Color = ColorSequence.new(colours.main, colours.second)
	clouds.LockedToPart = true
	clouds.Lifetime = NumberRange.new(1.2, 2.2)
	clouds.Speed = NumberRange.new(0)
	clouds.RotSpeed = NumberRange.new(-40, 40)
	clouds.Rotation = NumberRange.new(0, 360)
	clouds.Shape = Enum.ParticleEmitterShape.Disc
	clouds.EmissionDirection = Enum.NormalId.Front
	clouds.ZOffset = 0.05 * studs
	clouds.Size = NumberSequence.new(across * 0.45, across * 0.85)
	clouds.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.72), NumberSequenceKeypoint.new(1, 1) })
	local sparks: { Spark } = {}
	for i = 1, if lite then 14 else 34 do
		sparks[i] = { a = random:NextNumber(0, TAU), r = random:NextNumber(), deep = random:NextNumber(0, 0.03) * studs, size = random:NextNumber(0.5, 1.4) }
	end

	-- Bubbles are drawn in from all round; stars fly out when the shell goes, and when the tear shuts.
	local air = HatchLines.part(stage.root, "Air", Enum.PartType.Ball, colours.main)
	air.Size = Vector3.one * ringed * 3.2
	local bubbles = puffs(air, Config.Pictures.Bubble, WATER, 0.3)
	bubbles.Shape, bubbles.ShapeInOut, bubbles.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeInOut.Inward, Enum.ParticleEmitterShapeStyle.Surface
	bubbles.Lifetime = NumberRange.new(1, 1.7)
	bubbles.Speed = NumberRange.new(ringed * 0.6, ringed)
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 * scale, 0.15 * scale), NumberSequenceKeypoint.new(1, 0.06) })
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.25), NumberSequenceKeypoint.new(1, 0.7) })
	local dust = puffs(air, Config.Pictures.Star, colours.bright, 0.8)
	dust.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, colours.bright), ColorSequenceKeypoint.new(0.4, colours.second), ColorSequenceKeypoint.new(1, colours.main) })
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Lifetime = NumberRange.new(0.9, 2.2)
	dust.Drag = 1.8
	dust.Speed = NumberRange.new(studs * 0.15, studs * 0.7)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2 + studs * 0.02, studs * 0.008), NumberSequenceKeypoint.new(1, 0) })
	local ash = dust:Clone() -- the tear's own, where it stood
	ash.Speed = NumberRange.new(studs * 0.05, studs * 0.38)
	ash.Parent = night

	local hum = sound(stage, Config.Hatch.Hum, 0.8, 0)
	hum.Looping = true
	local rise, chimes = sound(stage, Config.Hatch.Rise, 0.8, 0, true), sound(stage, Config.Hatch.Chimes, 0.85, 0, true)
	local open, rush = sound(stage, Config.Hatch.Open, 0.95, 0, true), sound(stage, Config.Hatch.Rush, 0.8, 0)
	local call: { AudioPlayer } = {}
	for i, voice in Config.Hatch.Call do
		call[i] = sound(stage, voice.id, voice.speed * (1.1 - studs * 0.002), 0, true) -- a bigger one is deeper
	end
	local played: { [AudioPlayer]: boolean } = {}
	local function begin(player: AudioPlayer, from: number)
		if not played[player] then
			played[player] = true
			player.TimePosition = from
			player:Play()
		end
	end
	local function calls(since: number, loudness: number)
		if since < CALL then
			return
		end
		for i, voice in Config.Hatch.Call do
			begin(call[i], voice.from)
			call[i].Volume = LOUD * voice.volume * loudness * smooth((since - CALL) / 0.25) * (1 - smooth((since - CALL - 1.3) / 1.1))
		end
	end
	local function chime(t: number, since: number, loudness: number)
		begin(chimes, 0.4)
		chimes.Volume = LOUD * loudness * smooth((t - 0.3) / 0.8) * (1 - smooth((since - 2.8) / 1.2))
	end

	local burst, shut, ticked = false, false, 0
	local function moved(t: number): Vector3
		return shift * smooth((t - 1) / 1.6)
	end
	local function seat(t: number): CFrame
		local lift = smooth((t - 0.5) / 1.9)
		local shake = 0.05 * smooth((t - 2.2) / 1) * (1 - smooth((t - HIT + HUSH) / 0.12))
		return CFrame.new(moved(t) + Y * ((0.35 + studs * 0.035) * lift + 0.12 * shell * lift * sin(t * 2.1)))
			* CFrame.Angles(sin(t * 33) * shake, 0.5 * lift * smooth(t / HIT), cos(t * 29) * shake)
	end

	-- A star: a bright heart and four fine points, always facing whoever looks.
	local function star(at: Vector3, size: number, colour: Color3, seen: number)
		pen.line(at - Y * size, at, 0, size * 0.32, colour, seen, 0.1)
		pen.line(at, at + Y * size, size * 0.32, 0, colour, seen, 0.1)
		if not lite then
			local side = workspace.CurrentCamera.CFrame.RightVector * size * 0.8
			pen.line(at - side, at, 0, size * 0.28, colour, seen, 0.1)
			pen.line(at, at + side, size * 0.28, 0, colour, seen, 0.1)
		end
	end
	-- The drawing on the sand. `woken`, `joined`: how far it has come, 0 to 1. `flow`: seconds, or nil when it stands still.
	local function drawing(move: Vector3, woken: number, joined: number, seen: number, flow: number?)
		for i, p in stars do
			local own = smooth(woken * (COUNT + 3) / 3 - (i * 5 % COUNT) / 3)
			local twinkle = if flow then 0.8 + 0.2 * sin(flow * 4 + i * 2.1) else 0.9
			star(move + p + Y * 0.25 * scale, (0.34 + 0.2 * scale) * own * twinkle, colours.bright, own * seen)
			for skip = 1, 5, 4 do -- to the next one, and right across, which draws a star round the egg
				if skip == 5 and i % 2 == 1 then
					continue
				end
				local part = smooth(joined * 2.2 - (i * 5 % COUNT) / COUNT * 1.2)
				if part > 0 then
					local q = stars[(i + skip - 1) % COUNT + 1]
					local tip = p:Lerp(q, part)
					pen.line(move + p, move + tip, thin * 3.4, thin * 3.4, colours.main, 0.32 * part * seen)
					pen.line(move + p, move + tip, thin, thin, if skip == 1 then colours.second else colours.bright, 0.9 * seen * part, 0.1)
				end
			end
			if flow and joined > 0.5 then -- light runs in from every star to the egg, and up to its heart
				local k = (flow * 0.9 + i * 0.382) % 1
				local function at(u: number): Vector3
					u = math.clamp(u, 0, 1)
					return p * (1 - u) + Y * 1.3 * shell * u ^ 3
				end
				pen.line(move + at(k), move + at(k - 0.16), thin * 2.6, 0, colours.bright, 0.85 * sin(k * math.pi) * smooth(joined * 2 - 1) * seen, 0.1)
			end
		end
	end
	local function broken(frame: CFrame, grown: number, lit: number)
		for i, line in fractures do
			local own = smooth(grown * 1.6 - (i * 0.618 % 1) * 0.6) * 5
			for k = 1, 5 do
				local part = math.clamp(own - k + 1, 0, 1)
				if part > 0 then
					local p, q = frame * line[k], frame * line[k]:Lerp(line[k + 1], part)
					pen.line(p, q, 0.13 * shell, 0.13 * shell, colours.main, 0.5 * lit, 0.1)
					pen.line(p, q, 0.04 * shell, 0.04 * shell, colours.bright, lit, 0.2)
				end
			end
		end
	end
	-- The tear in `frame`: `w`, `h` how far open it is each way, `t` for what moves in it. It is a well, not a picture: ring
	-- behind ring goes back into the night, each smaller and darker and turning its own way, so it has depth from any side.
	local STEPS = if lite then 12 else 24
	local RINGS = if lite then 3 else 5
	local WELL = 0.085 * studs -- from its face to its floor
	local shades: { Color3 } = {}
	for i = 1, RINGS do
		shades[i] = colours.main:Lerp(colours.dark, 0.12 + 0.66 * (i - 1) / (RINGS - 1))
	end
	local violet = colours.main:Lerp(colours.dark, 0.25)
	local cracks: { { Vector3 } } = {}
	for i = 1, if lite then 4 else 9 do -- where the water round it has split
		local a = i * 2.4 + random:NextNumber(-0.3, 0.3)
		local line, r, turned = {}, 0.94, a
		for k = 1, 4 do
			line[k] = Vector3.new(cos(turned) * r, sin(turned) * r, 0)
			r += random:NextNumber(0.07, 0.17)
			turned += random:NextNumber(-0.16, 0.16)
		end
		cracks[i] = line
	end
	local function tear(frame: CFrame, w: number, h: number, t: number, seen: number)
		local function at(x: number, y: number, deep: number): Vector3
			local jag = (1 - math.min(1, w)) * 0.035 * tall * (sin(y * 9 + 1) + 0.6 * sin(y * 21)) -- a crack before it is a door
			return frame * Vector3.new(x * across * w + jag, y * tall * h, deep)
		end
		local shown = if seen > 0.02 and h > 0.02 and w > 0.08 then 1 - seen else 1
		night.Transparency = shown
		night.CFrame = CFrame.new(ground) * frame * CFrame.new(0, 0, WELL)
		local size = Vector3.new(across * 2.02 * w, tall * 2.04 * h, 0)
		night.Size = size + Z * 0.2
		for i, depth in depths do -- a dim heart far down in it
			depth.Transparency = 1 - (1 - shown) * 0.4
			depth.CFrame = night.CFrame * CFrame.new(0.04 * i * across * w * sin(t * 0.7), 0.03 * i * tall * h * cos(t * 0.5), -0.004 * i * studs)
			depth.Size = size * (0.72 - 0.2 * i) + Z * 0.1
		end
		if seen <= 0.02 or h <= 0.02 then
			return
		end
		local function edge(a: number, layer: number): (number, number)
			local r = 1 + 0.07 * sin(3 * a + t * 0.9 + layer * 2) + 0.05 * sin(7 * a - t * 1.4 + layer) + 0.035 * sin(13 * a + t * 2.3)
			local c, s = cos(a), sin(a)
			return c * (1 - 0.3 * math.abs(s) ^ 3) * r, s * r
		end
		for ring = RINGS, 1, -1 do
			local down = (ring - 1) / (RINGS - 1)
			local far, deep = 1.02 - 0.5 * down ^ 0.8, WELL * 0.92 * down
			local turned = (if ring % 2 == 0 then -1 else 1) * t * (0.25 + 0.3 * down) + ring
			local width = studs * (0.05 - 0.018 * down) * (0.25 + 0.75 * math.min(1, w))
			local strong = (0.62 - 0.3 * down) * seen
			local many = if ring == 1 then STEPS else STEPS * 2 // 3
			local x0, y0 = edge(0, ring)
			for i = 1, many do
				local a = i / many * TAU
				local x1, y1 = edge(a, ring)
				local p, q = at(x0 * far, y0 * far, deep), at(x1 * far, y1 * far, deep)
				-- Thick here and thin there, and the thick part goes round: that is what is seen to turn.
				local swell = 0.5 + 0.5 * sin(2 * a - turned * 2)
				pen.line(p, q, width * (0.5 + swell), width * (0.5 + swell), shades[ring], strong * (0.55 + 0.45 * swell))
				if ring == 1 then
					local flicker = 0.7 + 0.3 * sin(a * 5 - t * 6)
					local cold = sin(3 * a + t * 1.1) > 0.35
					local thick = studs * 0.011 * (0.4 + 0.6 * math.min(1, w)) * (0.6 + 0.6 * swell)
					pen.line(p, q, thick, thick, if cold then colours.second else violet:Lerp(colours.bright, 0.35), 0.9 * seen * flicker, 0.1)
				elseif swell > 0.6 then
					pen.line(p, q, width * 0.16, width * 0.16, if ring % 2 == 0 then colours.second else colours.main, 0.55 * seen * swell * (1 - 0.5 * down), 0.05)
				end
				x0, y0 = x1, y1
			end
		end
		-- The water round it has cracked; light runs out along the splits.
		local split = smooth((w - 0.2) / 0.6)
		for i, line in cracks do
			local lit = (0.45 + 0.55 * math.max(0, sin(t * 2.6 + i * 1.9))) * seen * split
			for k = 1, #line - 1 do
				local thick = studs * 0.012 * (1 - (k - 1) / 3.4)
				local p, q = at(line[k].X, line[k].Y, 0), at(line[k + 1].X, line[k + 1].Y, 0)
				pen.line(p, q, thick * 2.4, thick * 1.7, violet, 0.5 * lit, 0.05)
				pen.line(p, q, thick * 0.6, thick * 0.35, if i % 3 == 0 then colours.second else colours.main, 0.95 * lit, 0.1)
			end
		end
		if w < 0.3 then
			return
		end
		-- Inside: arms of light winding down to its floor, and stars that go with them.
		local inner = smooth((w - 0.3) / 0.5) * seen
		for arm = 1, if lite then 2 else 3 do
			for k = 0, 5 do
				local function on(u: number): Vector3
					local a, r = arm / 3 * TAU + u * 3.4 + t * 0.8, 0.06 + 0.78 * u
					return at(cos(a) * r, sin(a) * r, WELL * 0.95 * (1 - u) ^ 0.8)
				end
				local u = k / 6
				pen.line(on(u), on(u + 1 / 6), studs * (0.01 + 0.026 * u), studs * (0.014 + 0.026 * u), if k < 2 then colours.second else violet, 0.26 * (1 - u * 0.5) * inner)
			end
		end
		for i, spark in sparks do
			local r = 0.9 * (1 - (spark.r + t * 0.12) % 1)
			local a = spark.a + t * 0.45 + (1 - r) * 2.4
			local p = at(cos(a) * r, sin(a) * r, WELL * 0.9 * (1 - r) - spark.deep * 0.3)
			local wide = studs * 0.008 * spark.size
			local colour, lit = if i % 3 == 0 then colours.second elseif i % 3 == 1 then colours.main else colours.bright, inner * (0.55 + 0.45 * sin(t * 3 + i)) * math.min(1, r * 4)
			pen.line(p - Y * wide, p, 0, wide * 0.9, colour, lit, 0.1)
			pen.line(p, p + Y * wide, wide * 0.9, 0, colour, lit, 0.1)
		end
	end
	local function pace(since: number): number
		return math.max(1, studs * (0.7 * (1 - smooth(since / 1.3)) + 0.12 + 0.36 * smooth((since - flight.leave) / 0.9)))
	end

	local calm = if stage.calm then flight.still() else nil
	return {
		length = HIT + flight.finish + 0.3, hit = HIT,
		title = { 1.75, 3.35 },
		path = function(s)
			local at, turned = flight.pose(s)
			return at, turned / pace(s)
		end,
		along = function(since)
			return since, pace(since)
		end,
		egg = seat,
		draw = function(t, since)
			local move = moved(t)
			local hold = if since < 0 then smooth((since + HUSH) / 0.14) else 0
			local fade = 1 - smooth((since - 0.5) / 1.6)
			local woken, joined = smooth(t / 1.15), smooth((t - 1.05) / 1.3)
			HatchLines.disc(stage.pool, ground + move + Y * 0.06, Y, ringed * 1.12 * out(t / 1.6), 0.55 * smooth(t / 1) * fade)
			HatchLines.disc(stage.back, ground + move + Y * 0.1, Y, ringed * (0.3 + 0.1 * sin(t * 2.2)) * smooth(t / 1.2), 0.35 * smooth(t / 1) * fade * (1 - 0.5 * hold))
			stage.back.Color = colours.main
			drawing(move, woken, joined, fade * (1 - 0.35 * hold), t)

			-- The tear: a thread of light first, then as wide as it needs to be, and at the end a thread again.
			local shutting = smooth((since - CLOSE) / SHUT)
			local h = out((t - TEAR) / 0.45) * (1 - 0.95 * shutting)
			local w = (0.035 + 0.965 * smooth((t - TEAR - 0.35) / 0.95) + 0.07 * sin(t * 2.4) * smooth((t - TEAR - 1) / 0.5)) * (1 - 0.97 * smooth((since - CLOSE) / (SHUT * 0.8)))
			tear(door, w, h, t, if t < TEAR then 0 else 1 - smooth((since - CLOSE - SHUT + 0.1) / 0.25))
			clouds.Rate = if t > TEAR + 0.6 and since < CLOSE - 0.6 then (if lite then 6 else 18) else 0
			clouds.Enabled = clouds.Rate > 0

			if since < 0 then
				local frame = seat(t)
				broken(frame * turn, smooth((t - 1.4) / 1.7), smooth((t - 1.3) / 0.5) * (0.75 + 0.25 * sin(t * 9)))
				-- The water is drawn in to the egg, and then on into the tear behind it.
				local press = smooth((t - 1.7) / 1) * (1 - hold)
				local goal = door.Position
				for i = 1, if lite then 6 else 14 do
					local k = (0.35 * t + 0.08 * t * t + i * 0.618) % 1
					local a, r = i * 2.4, ringed * 1.9
					local from = move + Vector3.new(cos(a) * r, (0.3 + 2.6 * (i * 0.382 % 1)) * shell, sin(a) * r)
					local by = frame.Position + Y * (1 + 0.7 * sin(i * 3)) * shell + Vector3.new(cos(a + 1.3), 0, sin(a + 1.3)) * shell * 1.3
					local function at(u: number): Vector3
						u = math.clamp(u, 0, 1)
						return from:Lerp(by, u):Lerp(by:Lerp(goal, u), u)
					end
					local seen = sin(k * math.pi) * press
					pen.line(at(k), at(k - 0.07), thin * 1.1, thin * 0.7, WATER, 0.5 * seen)
					pen.line(at(k - 0.07), at(k - 0.14), thin * 0.7, 0, WATER, 0.25 * seen)
				end
			else
				if not burst then
					burst = true
					air.CFrame = CFrame.new(mouth + Y * shell * 1.3)
					air.Size = Vector3.one * shell
					dust:Emit(if lite then 26 else 64)
				end
				-- Starlight runs out from the shell; then, as its wings are widest, one great ring from its heart.
				local gone = out(since / 0.8)
				for i = 1, if lite then 8 else 16 do
					local a = i * 2.4
					local way = Vector3.new(cos(a), 0.25 + 0.55 * (i * 0.618 % 1), sin(a)).Unit
					local far = studs * (0.22 + 0.2 * (i * 0.382 % 1))
					local heart = shift + Y * shell * 1.3
					pen.line(heart + way * far * gone, heart + way * far * out((since - 0.12) / 0.8), 0.12 + studs * 0.004, 0, if i % 2 == 0 then colours.second else colours.bright, 0.9 * (1 - smooth((since - 0.2) / 0.6)))
				end
				local s = since - CALL - 0.2
				if s > 0 then
					local body = flight.pose(since)
					local middle = body.Position - ground
					local go = out(s / 1.3)
					local seen = 1 - smooth((s - 0.3) / 1)
					local u, v = X, (Z + Y * 0.14).Unit
					local r = studs * 0.1 + (wide - studs * 0.1) * go
					pen.ring(middle, u, v, r, 0, 0, studs * 0.022 * (1 - go) + 0.12, colours.main, 0.4 * seen, 8, -0.3)
					pen.ring(middle, u, v, r * 0.96, 0.4, 0, studs * 0.004 + 0.06, colours.second, 0.8 * seen, 8, -0.2)
					for i = 1, if lite then 6 else 12 do
						local a = i / (if lite then 6 else 12) * TAU + 0.2 * go
						star(middle + (u * cos(a) + v * sin(a)) * r, studs * 0.018, colours.bright, seen)
					end
				end
				if since > CLOSE + SHUT * 0.7 and not shut then
					shut = true
					ash:Emit(if lite then 22 else 55)
				end
			end
			-- Two eyes in the dark before anything else of it is seen.
			local looks = smooth((t - 2.75) / 0.35) * (1 - smooth(since / 0.4))
			if looks > 0.02 then
				local body = flight.pose(math.max(since, -0.2)) - ground
				for i, eye in EYES do
					local p = door:PointToObjectSpace(body * (eye * studs))
					local spot = door * Vector3.new(p.X, p.Y, math.min(p.Z, 0.01 * studs))
					local side = door.RightVector * (if i == 1 then -1 else 1) * studs * 0.016
					local a, b = spot - side - Y * studs * 0.006, spot + side * 1.6 + Y * studs * 0.013
					pen.line(a, b, studs * 0.012, studs * 0.06, colours.second, 0.45 * looks, 0.05 * studs)
					pen.line(a, b, studs * 0.004, studs * 0.024, colours.bright, looks, 0.055 * studs)
				end
			end

			for i, crystal in crystals do
				local rising = smooth((math.min(t, HIT) - crystal.after) / 1.3)
				local s = math.max(0, since)
				local a = crystal.a + 0.4 * t + 0.6 * out(s / 2)
				local far = crystal.r * (1 - 0.12 * rising) + studs * 0.16 * out(s / 1.4)
				local lift = -crystal.size * 1.4 + rising * (crystal.high + crystal.size) + 0.3 * sin(t * 1.9 + crystal.a) * rising + studs * 0.2 * smooth(s / 3)

				local spot = move + Vector3.new(cos(a) * far, lift, sin(a) * far)
				if i % 2 == 0 then -- every other one goes to the tear as it opens, and rides round it until it shuts
					local b = crystal.a + t * 0.7
					local rim = 1.16 - 0.9 * smooth((since - CLOSE) / SHUT)
					spot = spot:Lerp(door * Vector3.new(cos(b) * across * rim, sin(b) * tall * rim, -0.02 * studs * (1 + sin(b * 2))), smooth((t - TEAR - 0.1 * i / 2) / 1.1))
				end
				crystal.part.Transparency = if rising <= 0 then 1 else 0.05 + 0.95 * smooth((since - (if i % 2 == 0 then CLOSE + 0.3 else 1.5)) / (if i % 2 == 0 then 0.6 else 1.3))
				crystal.part.CFrame = CFrame.new(ground + spot) * CFrame.Angles(0.3 * sin(t + crystal.a), t * 0.9 + crystal.a, 0.2)
			end

			if since < 0 then
				air.CFrame = CFrame.new(ground + move + Y * shell * 1.3)
			end
			bubbles.Rate = if since < 0 then (if lite then 14 else 38) * smooth(t / 1.4) * (1 - hold) else 0
			while TICKS[ticked + 1] and t >= TICKS[ticked + 1] do
				ticked += 1
				EggEffects.play("Crack", stage.root)
			end

			local quiet = 1 - 0.85 * hold
			begin(hum, 0)
			hum.PlaybackSpeed = 0.75 + 0.35 * smooth((t - 0.8) / 2.4)
			hum.Volume = LOUD * (0.25 + 0.75 * smooth((t - 0.6) / 2.4)) * smooth(t / 0.5) * quiet * (1 - smooth((since - 1.8) / 1.8))
			chime(t, since, 0.8 * quiet)
			if t > TEAR - 0.1 then
				begin(open, 0)
				open.Volume = LOUD * 1.5 * smooth((t - TEAR + 0.1) / 0.3) * quiet * (1 - smooth((since - 1.2) / 1.2))
			end
			if t > 1.2 then
				begin(rise, 0)
				rise.Volume = LOUD * 0.8 * smooth((t - 1.2) / 0.5) * quiet * (1 - smooth(since / 0.5))
			end
			if since >= 0 then
				begin(rush, 1.5)
				rush.Volume = LOUD * 1.6 * smooth(since / 0.12) * (1 - smooth((since - 0.7) / 1.1))
			end
			calls(since, 1)
			stage.light.Color = colours.main
			stage.light.Brightness = dim * (0.5 * woken + 1.1 * joined * (1 - 0.6 * hold) + 1.4 * math.max(0, 1 - math.abs(since - 0.05) / 0.4)) * (1 - smooth((since - 1.6) / 2))
		end,
		seen = function(since)
			return smooth(since / 0.22)
		end,
		reveal = function(since)
			return math.max(0, since)
		end,
		camera = function(t, since, side)
			return flight.camera(t, since, side, Vector3.zero)
		end,
		keep = function(t, since)
			local eye = workspace.CurrentCamera.CFrame.Position
			local shots = { { eye = eye, middle = ground + moved(t) + Y * 1.3 * shell, radius = 2.5 * shell } }
			if t > HIT - 1.4 then
				table.insert(shots, { eye = flight.eye, middle = flight.middle, radius = studs * 0.55 })
				if since > 0 then
					shots[1] = { eye = eye, middle = (flight.pose(since)).Position, radius = studs * 0.55 }
				end
			end
			return shots
		end,
		still = if calm then {
			length = 5.6, hit = 1.8, at = calm,
			draw = function(t, since)
				-- The same sky and the same call, but nothing moves: it only brightens and fades.
				local lit = smooth(t / 1.5)
				local cool = 1 - smooth((since - 2) / 1.5)
				HatchLines.disc(stage.pool, ground + Y * 0.06, Y, ringed * 1.12, 0.55 * lit * cool)
				drawing(Vector3.zero, 1, 1, lit * cool, nil)
				tear((calm - ground) * CFrame.new(0, 0.08 * studs, 0.3 * studs), 1, 1, 0, smooth((t - 0.7) / 1) * cool)
				if since < 0 then
					broken(turn, 1, lit * 0.8)
				end
				begin(hum, 0)
				hum.Volume = LOUD * 0.5 * lit * cool
				chime(t, since, 0.5)
				calls(since, 0.75)
				stage.light.Color = colours.main
				stage.light.Brightness = dim * 1.2 * lit * cool
			end,
		} else nil,
	}
end

return HatchVeil
