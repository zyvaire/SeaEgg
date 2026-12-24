--!strict
-- The Celestial Veil, the light round Veilwing: crystals that drift about it, constellations that light up on its wings, a gem
-- that sends a slow wave of light over its crown and out to its wingtips, a short trail behind the star on its tail, star
-- dust, and now and then a ring in the water. Made once, then only switched, timed and moved; what is fixed to its body
-- hangs on its bones, so it follows every beat of its wings.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("VeilwingConfig"))
local HatchLines = require(script.Parent.Parent:WaitForChild("HatchLines"))

local Aura = {}
type Line = { beam: Beam, at: number, width: number } -- `at`: seconds after the gem that the wave gets to it
type Crystal = { part: BasePart, turn: number, pace: number, wide: number, long: number, high: number, spin: Vector3 }
type Spray = { emitter: ParticleEmitter, rate: number, level: number }
export type Aura = {
	scale: number, look: Config.Look, lines: { Line }, crystals: { Crystal }, parts: { BasePart }, frames: { CFrame },
	sprays: { Spray }, trail: Trail, wings: { Trail }, lamp: PointLight, skins: { SurfaceAppearance }, glow: { number }, shine: number,
	ring: BasePart, pen: HatchLines.Painter, ringAt: CFrame?, ringed: number,
	level: number, still: boolean, checked: number,
}
export type Socket = (bone: string, p: Vector3) -> Attachment -- a place in the space of the supplied model, on a bone

-- Stars on the upper side of the left wing, where the artist's own lie, and the bone each hangs on.
local STARS = {
	{ "L0", Vector3.new(-3, 0.76, 1) }, { "L1", Vector3.new(-4.2, 0.9, 1.5) }, { "L1", Vector3.new(-5.6, 1.27, 0.8) },
	{ "L2", Vector3.new(-7.4, 1.65, 0.9) }, { "L2", Vector3.new(-6.6, 0.95, 2.2) }, { "L1", Vector3.new(-5, 0.5, 3.2) }, { "L0", Vector3.new(-3, 0.16, 3) },
}
local JOINS = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 2, 6 }, { 6, 7 } }
local EDGES = { { "L2", Vector3.new(-9.1, 2.6, -0.25) }, { "L2", Vector3.new(-7.35, 0.6, 3.2) }, { "L1", Vector3.new(-5.8, 0.26, 4.1) } }
local GEM = Vector3.new(0, 0.5, -4.72)
local FIRST = 0.75 -- when the wave reaches the first star
local RED = Vector3.new(-1, 1, 1)

local function swell(peak: number, spread: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, peak, spread), NumberSequenceKeypoint.new(1, 0) })
end

function Aura.new(socket: Socket, scale: number, look: Config.Look, skins: { SurfaceAppearance }, folder: Instance): Aura
	local grain = math.sqrt(scale) -- a giant's dust is bigger, but not as much bigger as it is
	local sprays: { Spray } = {}
	local function spray(name: string, picture: string, at: Attachment, rate: number, level: number, colour: ColorSequence): ParticleEmitter
		local new = Instance.new("ParticleEmitter")
		new.Name, new.Texture, new.Color = name, picture, colour
		new.LightInfluence, new.LightEmission = 0, 0.8
		new.SpreadAngle = Vector2.new(180, 180)
		new.Enabled = false
		new.Parent = at
		table.insert(sprays, { emitter = new, rate = rate, level = level })
		return new
	end
	local lines: { Line } = {}
	local function line(a: Attachment, b: Attachment, at: number, width: number, from: Color3, to: Color3)
		local beam = Instance.new("Beam")
		beam.Name = "Constellation"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.Segments = 1
		beam.LightInfluence, beam.LightEmission = 0, 0.7
		beam.Color = ColorSequence.new(from, to)
		beam.Transparency = NumberSequence.new(0.2)
		beam.Width0, beam.Width1 = 0, 0
		beam.Enabled = false
		beam.Parent = a
		table.insert(lines, { beam = beam, at = at, width = width * scale })
	end

	local gem = socket("Head", GEM)
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Shadows, lamp.Enabled = look.main, math.min(24, 6 * scale), false, false
	lamp.Parent = gem
	local halo = spray("Halo", Config.Pictures.Cloud, gem, 1.6, 2, ColorSequence.new(look.second, look.main)) -- a soft light, never a bright disc
	halo.LockedToPart = true
	halo.Lifetime = NumberRange.new(1.5)
	halo.Speed = NumberRange.new(0)
	halo.Rotation = NumberRange.new(0, 360)
	halo.Size = NumberSequence.new(1.2 * scale, 1.7 * scale)
	halo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.78), NumberSequenceKeypoint.new(1, 1) })

	for side = 1, 2 do
		local function own(bone: string, p: Vector3): Attachment
			return socket(if side == 1 then bone else (bone:gsub("L", "R")), if side == 1 then p else p * RED)
		end
		local crown = own("Head", Vector3.new(-0.75, 1.15, -3.1))
		local shoulder = own("Spine0", Vector3.new(-1.15, 0.8, -1.1))
		local stars: { Attachment } = {}
		for i, star in STARS do
			stars[i] = own(star[1] :: string, star[2] :: Vector3)
			local twinkle = spray("Star", Config.Pictures.Star, stars[i], 0.55, if i % 2 == 1 then 2 else 3, ColorSequence.new(look.bright, look.second))
			twinkle.LockedToPart = true
			twinkle.Lifetime = NumberRange.new(1.4, 2.4)
			twinkle.Speed = NumberRange.new(0)
			twinkle.Size = swell(0.62 * scale, 0.16 * scale)
			twinkle.ZOffset = 0.2
		end
		line(gem, crown, 0.12, 0.09, look.bright, look.second)
		line(crown, shoulder, 0.38, 0.09, look.second, look.second)
		line(shoulder, stars[1], 0.6, 0.08, look.second, look.bright)
		for i, join in JOINS do
			line(stars[join[1]], stars[join[2]], FIRST + (join[2] - 1) * 0.24, 0.055, look.bright, look.second)
		end
		for i, edge in EDGES do
			local dust = spray("Edge", Config.Pictures.Star, own(edge[1] :: string, edge[2] :: Vector3), Config.Edge, if i == 1 then 2 else 3, ColorSequence.new(look.second, look.main))
			dust.Lifetime = NumberRange.new(0.9, 1.9)
			dust.Speed = NumberRange.new(0.2, 1.2)
			dust.Drag = 0.8
			dust.Size = swell(0.42 * grain, 0.2 * grain)
		end
	end
	for _, place in { { "Head", Vector3.new(0, 1.4, -2.4) }, { "Spine1", Vector3.new(0, 1.3, 0.8) }, { "Spine4", Vector3.new(0, 0.9, 4.8) } } do
		local dust = spray("Dust", Config.Pictures.Star, socket(place[1] :: string, place[2] :: Vector3), Config.Dust, 2, ColorSequence.new(look.bright, look.main))
		dust.Lifetime = NumberRange.new(1.6, 3.4)
		dust.Speed = NumberRange.new(0.6, 2.6)
		dust.Acceleration = Vector3.new(0, 0.5, 0)
		dust.Drag = 0.7
		dust.Size = swell(0.3 * grain, 0.14 * grain)
	end

	-- The tips of its wings draw a short thin line in the water.
	local wings: { Trail } = {}
	for side = -1, 1, 2 do
		local bone = if side < 0 then "L2" else "R2"
		local streak = Instance.new("Trail")
		streak.Name = "WingTrail"
		streak.Attachment0, streak.Attachment1 = socket(bone, Vector3.new(side * 9.05, 2.5, -0.1)), socket(bone, Vector3.new(side * 8.75, 2.3, 0.15))
		streak.FaceCamera = true
		streak.LightInfluence, streak.LightEmission = 0, 0.6
		streak.Color = ColorSequence.new(look.second, look.main)
		streak.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 1) })
		streak.WidthScale = NumberSequence.new(0.7, 0)
		streak.MinLength = 0.12 * scale
		streak.Lifetime = Config.WingTrail
		streak.Enabled = false
		streak.Parent = streak.Attachment0
		table.insert(wings, streak)
	end

	local tail = socket("Spine5", Vector3.new(0, -0.23, 7.3))
	local sparks = spray("TailStars", Config.Pictures.Star, tail, 7, 2, ColorSequence.new(look.bright, look.second))
	sparks.Lifetime = NumberRange.new(0.6, 1.3)
	sparks.Speed = NumberRange.new(0.2, 1)
	sparks.Size = swell(0.5 * grain, 0.2 * grain)
	local trail = Instance.new("Trail")
	trail.Name = "StarTrail"
	trail.Attachment0, trail.Attachment1 = socket("Spine5", Vector3.new(0, 0.17, 7.25)), socket("Spine5", Vector3.new(0, -0.63, 7.25))
	trail.FaceCamera = true
	trail.LightInfluence, trail.LightEmission = 0, 0.8
	trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, look.bright), ColorSequenceKeypoint.new(0.3, look.second), ColorSequenceKeypoint.new(1, look.main) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.MinLength = 0.1 * scale
	trail.Enabled = false
	trail.Parent = tail

	local crystals: { Crystal }, parts: { BasePart } = {}, {}
	local source = shared:WaitForChild("LunaraModels"):WaitForChild("Satellite") :: MeshPart -- the crystal drawn for Lunara
	for i = 1, Config.Crystals do
		local part = source:Clone()
		part:ClearAllChildren()
		part.Name = "VeilCrystal"
		part.TextureID = ""
		part.Material = Enum.Material.Neon
		part.Color = if i % 3 == 0 then look.second else look.main:Lerp(Color3.new(), if i % 2 == 0 then 0.45 else 0.25) -- deep, so that it stays a colour and not a white spot
		part.Size = source.Size * Vector3.new(0.12, 0.3, 0.12) * scale * (0.8 + 0.5 * (i * 0.618 % 1))
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		part.Parent = folder
		parts[i] = part
		crystals[i] = {
			part = part, turn = i * 2.4, pace = (0.16 + 0.07 * (i * 0.382 % 1)) * (if i % 3 == 0 then -1 else 1),
			wide = 3.6 + 1.6 * (i * 0.618 % 1), long = 5 + 1.6 * (i * 0.382 % 1), high = 1.7 + 0.5 * (i % 3), spin = Vector3.new(0.3 + 0.1 * i, 0.7 - 0.05 * i, 0.2),
		}
	end
	local ring = HatchLines.part(folder, "Ripple", Enum.PartType.Block, look.main)
	ring.Size = Vector3.one * 0.1
	local glow = {}
	for i, skin in skins do
		glow[i] = skin.EmissiveStrength
	end
	return {
		scale = scale, look = look, lines = lines, crystals = crystals, parts = parts, frames = table.create(#parts, CFrame.identity),
		sprays = sprays, trail = trail, wings = wings, lamp = lamp, skins = skins, glow = glow, shine = -1,
		ring = ring, pen = HatchLines.new(ring), ringAt = nil, ringed = 0, level = 0, still = true, checked = -1,
	}
end

local function refresh(aura: Aura)
	local moving = not aura.still
	for _, spray in aura.sprays do
		local on = moving and aura.level >= spray.level
		spray.emitter.Enabled = on
		spray.emitter.Rate = spray.rate * (if aura.level == 2 then 0.6 else 1)
	end
	aura.trail.Enabled = moving and aura.level >= 1
	if not aura.trail.Enabled then
		aura.trail:Clear()
	end
	for _, streak in aura.wings do
		streak.Enabled = moving and aura.level >= 2
	end
	aura.lamp.Enabled = aura.level >= 3
	for i, crystal in aura.crystals do
		crystal.part.Transparency = if aura.level >= 3 or (aura.level == 2 and i % 2 == 0) then 0.1 else 1
	end
	for i, line in aura.lines do
		line.beam.Enabled = aura.level >= 2
	end
	if aura.level < 3 then
		aura.ringAt = nil
		aura.pen.begin(0.6)
		aura.pen.finish()
	end
end

function Aura.setDetail(aura: Aura, level: number)
	aura.level = level
	refresh(aura)
end

-- `body`: where its pivot is. `pace`: how fast it swims, in its own widths a second. `reveal`: seconds since it burst from its
-- egg; its stars then light one after another as its wings open.
function Aura.update(aura: Aura, t: number, body: CFrame, calm: boolean, reveal: number?, pace: number)
	if aura.still ~= calm then
		aura.still = calm
		refresh(aura)
	end
	if aura.level == 0 then
		return
	end
	local scale = aura.scale
	local since = if reveal then reveal - 1.5 elseif calm then 100 else t % Config.Wave
	local pulse = if calm then 0.5 else 0.5 + 0.5 * math.sin(t * 1.3)
	local first = math.exp(-((since - 0.1) / 0.35) ^ 2)
	if aura.level >= 2 then
		for i, line in aura.lines do
			local wave = math.exp(-((since - line.at) / 0.3) ^ 2)
			local rest = if calm then 0.4 else 0.3 + 0.22 * math.sin(t * 0.8 + i * 1.9)
			local grown = if reveal then math.clamp((since - line.at + 0.2) / 0.4, 0, 1) else 1
			local settled = if reveal then 1 + 1.2 * (1 - math.clamp((reveal - 3) / 1.5, 0, 1)) else 1
			local width = line.width * (rest * settled + 1.5 * wave) * grown
			line.beam.Width0, line.beam.Width1 = width, width * 0.7
		end
		for i, crystal in aura.crystals do
			-- Each on a way of its own that swells and sinks, so that they never look like one wheel.
			local a = crystal.turn + (if calm then 0 else t * crystal.pace + 0.35 * math.sin(t * 0.37 + i))
			local far = if calm then 1 else 1 + 0.08 * math.sin(t * 0.5 + i * 1.3)
			local at = Vector3.new(math.cos(a) * crystal.wide * far, crystal.high + (if calm then 0 else 0.7 * math.sin(t * 0.6 + i * 2.1)) + 0.7 * first, math.sin(a) * crystal.long * far + 0.8)
			local s = if calm then 0 else t
			aura.frames[i] = body * CFrame.new(at * scale) * CFrame.Angles(0.35 * math.sin(s * crystal.spin.X + i), s * crystal.spin.Y, 0.3 * math.sin(s * 0.5 + i * 2))
			if aura.look.cycle and not calm then
				crystal.part.Color = Color3.fromHSV((t * 0.06 + i / #aura.crystals) % 1, 0.55, 1)
			end
		end
		workspace:BulkMoveTo(aura.parts, aura.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- Its stars and gem glow with the wave. Twelve times a second is plenty for that.
	local checked = math.floor(t * 12)
	if checked ~= aura.checked then
		aura.checked = checked
		local late = math.exp(-((since - 1.5) / 0.7) ^ 2)
		local shine = 0.85 + 0.3 * pulse + 0.6 * first + 0.55 * late + (if reveal and not calm then 0.5 * (1 - math.clamp((reveal - 2.6) / 1.4, 0, 1)) else 0)
		for i, skin in aura.skins do
			skin.EmissiveStrength = aura.glow[i] * shine
		end
		aura.lamp.Brightness = 0.35 + 0.35 * pulse + 1.3 * first
		aura.trail.Lifetime = Config.Trail * math.clamp(0.4 + 1.6 * pace, 0.4, 1.5)
	end
	if aura.level < 3 or calm then
		return
	end
	-- A ring opens in the water it has just left, and is gone in two seconds.
	local ringed = (t + 7) % Config.Ripple
	if ringed < 2.2 and not reveal then
		if not aura.ringAt or ringed < aura.ringed then
			aura.ringAt = body * CFrame.new(0, 0, 2 * scale)
			aura.ring.CFrame = aura.ringAt
		end
		local k = ringed / 2.2
		local r = scale * (1 + 6.5 * (1 - (1 - k) ^ 2.4))
		local seen = 0.4 * math.sin(math.min(1, k * 1.15) * math.pi)
		aura.pen.begin(0.6)
		aura.pen.ring(Vector3.zero, Vector3.xAxis, Vector3.yAxis, r, 0, 0, 0.34 * scale * (1 - k), aura.look.main, seen, 6)
		aura.pen.ring(Vector3.zero, Vector3.xAxis, Vector3.yAxis, r * 0.93, 0.4, 0, 0.09 * scale, aura.look.bright, seen, 6)
		aura.pen.finish()
	elseif aura.ringAt then
		aura.ringAt = nil
		aura.pen.begin(0.6)
		aura.pen.finish()
	end
	aura.ringed = ringed
end

return Aura
