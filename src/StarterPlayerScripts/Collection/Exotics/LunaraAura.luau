--!strict
-- The aura: a glowing crescent, crystals on an orbit, braided currents, wingtip wakes, a galaxy and ripples below, glints
-- and bubbles. Everything is made once and then only moved, widened or recoloured. One clock drives all of it, so a
-- surge starts at the halo, runs round the currents, lifts the crystals and lands on the sand as a ripple.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("LunaraConfig"))
local Pose = require(shared:WaitForChild("LunaraPose"))
local Art = require(script.Parent:WaitForChild("LunaraArt"))
local Body = require(script.Parent:WaitForChild("LunaraBody"))

local Aura = {}
local TAU = 2 * math.pi
local WHITE = Color3.new(1, 1, 1)
local NODES, POINTS = Config.Ribbon.Nodes, Config.Wake.Nodes
local STEP = Config.Wake.Step
local ARC = 2.4 -- half the crescent, in radians
local RIPPLES = 3
local SPECTRUM = { 0, 0.14, 0.32, 0.14, 0.32, 0.84, 0.72, 0.6 } -- body, wings, tips, tail: how far each is along the rainbow

type Arc = { beam: Beam, at: number, strand: number, tint: number, base: number, haze: boolean, fade: number }
type Wake = { points: { Attachment }, past: { Vector3 }, side: string, beams: { Beam } }
type Ripple = { a: Attachment, b: Attachment, beam: Beam }
type Crystal = { part: BasePart, rest: CFrame, skin: SurfaceAppearance?, size: number }
export type Aura = {
	look: Config.Look, scale: number, width: number, fit: number, floor: number, room: number,
	halo: BasePart, haloRest: CFrame, haloGlow: { Beam },
	ring: BasePart, arcs: { Arc },
	crystals: { Crystal },
	still: BasePart, wakes: { Wake }, pushed: number,
	low: BasePart, ripples: { Ripple }, vortex: { { part: BasePart, spin: number, beam: Beam } },
	stars: ParticleEmitter, bubbles: ParticleEmitter, burst: ParticleEmitter, light: PointLight,
	parts: { BasePart }, frames: { CFrame },
	detail: number, waved: number, burstOf: number, calm: boolean?,
}

local function pin(name: string, folder: Instance, at: CFrame): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.CFrame = at
	part.Parent = folder
	return part
end

local function attach(part: BasePart, at: CFrame): Attachment
	local point = Instance.new("Attachment")
	point.CFrame = at
	point.Parent = part
	return point
end

-- A frame at `p` whose X axis runs along `along`, which is how beams bend.
local function along(p: Vector3, way: Vector3): CFrame
	local x = if way.Magnitude > 1e-4 then way.Unit else Vector3.xAxis
	local up = if math.abs(x.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
	local z = x:Cross(up).Unit
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end

local function beam(a: Attachment, b: Attachment, texture: string?, colour: Color3, emission: number, parent: Instance): Beam
	local new = Instance.new("Beam")
	new.Attachment0, new.Attachment1 = a, b
	new.FaceCamera = true
	new.Segments = 6
	new.LightInfluence = 0
	new.LightEmission = emission
	new.Color = ColorSequence.new(colour)
	new.Transparency = NumberSequence.new(0)
	if texture then
		Art.paint(new, texture)
		new.TextureMode = Enum.TextureMode.Stretch
		new.TextureLength = 1
		new.TextureSpeed = 0
	end
	new.Parent = parent
	return new
end

local function range(from: number, middle: number, to: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(0.5, middle), NumberSequenceKeypoint.new(1, to) })
end

local function buildHalo(template: Instance, look: Config.Look, scale: number, folder: Instance): (BasePart, CFrame, { Beam })
	local size = scale * Config.HaloScale
	local halo = Body.part(template, "MoonHalo", size, nil, folder)
	;(halo :: any).TextureID = ""
	halo.Material = Enum.Material.Neon
	halo.Color = look.halo
	halo.CastShadow = false
	local rest = Body.rest("MoonHalo", size)
	-- A halo of light along the crescent, thick in the middle and gone at the points.
	local glow, points = {}, {}
	local parts = 6
	for i = 0, parts do
		local a = -ARC + 2 * ARC * i / parts
		local p = Vector3.new(math.sin(a), -math.cos(a), 0) * 5 * size
		points[i] = attach(halo, rest:Inverse() * along(p, Vector3.new(math.cos(a), math.sin(a), 0)))
	end
	for i = 1, parts do
		local line = beam(points[i - 1], points[i], "Soft", look.halo, 0.9, halo)
		local function wide(k: number): number
			return (0.5 + 3.6 * (1 - ((k * 2 / parts) - 1) ^ 2)) * size
		end
		line.Width0, line.Width1 = wide(i - 1), wide(i)
		local bend = 2 * ARC / parts * 5 * size / 3
		line.CurveSize0, line.CurveSize1 = bend, bend
		line.Transparency = NumberSequence.new(1 - 0.6 * look.haloGlow)
		line.ZOffset = -0.5
		table.insert(glow, line)
	end
	return halo, rest, glow
end

local function buildRing(self: Aura, folder: Instance)
	local look, width = self.look, self.width * self.fit
	local count = #look.strands
	for set = 1, if look.second then 2 else 1 do
		local tilt = if set == 2 then CFrame.Angles(0.5, 0.9, 0.12) else CFrame.identity
		local shrink = if set == 2 then 0.8 else 1
		for s = 1, count do
			-- Up to three strands braid as in the Blender picture. More lie side by side, like a rainbow.
			local strand = if count == 1 then 0 elseif count <= 3 then s - 2 else 0
			local rise = if count > 3 then (s - (count + 1) / 2) * 0.36 * self.scale else 0
			local function at(a: number): Vector3
				return tilt * (Pose.orbit(CFrame.identity, width, a, strand).Position * shrink + Vector3.new(0, rise, 0))
			end
			local points = {}
			for i = 1, NODES do
				local a = TAU * (i - 1) / NODES
				points[i] = attach(self.ring, along(at(a), at(a + 0.01) - at(a - 0.01)))
			end
			local hazy = look.haze > 0 and s == (count + 1) // 2 and set == 1
			for i = 1, NODES do
				local a, b = points[i], points[i % NODES + 1]
				local bend = (a.Position - b.Position).Magnitude * 1.03 / 3
				for _, haze in if hazy then { false, true } else { false } do
					local line = beam(a, b, if haze then "Flow" else nil, look.strands[s], if haze then 0.8 else 0.25, self.ring)
					line.CurveSize0, line.CurveSize1 = bend, bend
					local base = (if strand == 0 and count <= 3 then 0.2 else 0.11) * look.thick
					if count > 3 then
						base = 0.36 * look.thick
					end
					local fade = if haze then 1 - 0.75 * look.haze elseif set == 2 then 0.25 else 0.04
					line.Transparency = NumberSequence.new(fade)
					if haze then
						base = 1.25
						line.TextureSpeed = -0.35
						line.ZOffset = -0.3
					end
					table.insert(self.arcs, { beam = line, at = TAU * (i - 1) / NODES, strand = strand, tint = (s - 1) / count * 0.86, base = base * self.scale, haze = haze, fade = fade })
				end
			end
		end
	end
end

local function buildWakes(self: Aura)
	local look = self.look
	for _, side in { "LeftWake", "RightWake" } do
		local wake: Wake = { points = {}, past = {}, side = side, beams = {} }
		for i = 1, POINTS do
			wake.points[i] = attach(self.still, CFrame.identity)
		end
		for layer, colour in look.wake do
			for i = 1, POINTS - 1 do
				local line = beam(wake.points[i], wake.points[i + 1], if layer == 1 then "Soft" else "Flow", colour, 0.7, self.still)
				line.Segments = 5
				local most = (if layer == 1 then 0.75 else 2) * self.scale
				local function wide(k: number): number
					return most * (1 - (k / (POINTS - 1)) ^ 1.4) * (if k == 0 then 0.5 else 1) + 0.03
				end
				line.Width0, line.Width1 = wide(i - 1), wide(i)
				local from, to = (i - 1) / (POINTS - 1), i / (POINTS - 1)
				local solid = if layer == 1 then 0.05 else 0.35
				line.Transparency = NumberSequence.new(solid + (1 - solid) * from, solid + (1 - solid) * to)
				if layer == 2 then
					line.TextureSpeed = -0.5
				end
				line:SetAttribute("Layer", layer)
				table.insert(wake.beams, line)
			end
		end
		table.insert(self.wakes, wake)
	end
end

-- A picture lying flat, `size` across.
local function sheet(part: BasePart, texture: string, colour: Color3, emission: number): (Attachment, Attachment, Beam)
	local flatten = CFrame.Angles(math.pi / 2, 0, 0) -- a beam is as wide as its attachments' Y axis
	local a, b = attach(part, CFrame.new(-1, 0, 0) * flatten), attach(part, CFrame.new(1, 0, 0) * flatten)
	local flat = beam(a, b, texture, colour, emission, part)
	flat.FaceCamera = false
	flat.Segments = 1
	return a, b, flat
end
local function resize(a: Attachment, b: Attachment, flat: Beam, size: number)
	a.Position, b.Position = Vector3.new(-size / 2, 0, 0), Vector3.new(size / 2, 0, 0)
	flat.Width0, flat.Width1 = size, size
end

local function emitter(part: BasePart, name: string, texture: string, colours: { Color3 }): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Name = name
	Art.paint(new, texture)
	new.Color = if #colours > 1 then ColorSequence.new(colours[1], colours[2]) else ColorSequence.new(colours[1])
	new.LightInfluence = 0
	new.LightEmission = 0.8
	new.SpreadAngle = Vector2.new(180, 180)
	new.Parent = part
	return new
end

-- `room`: how wide the ripples may open.
function Aura.new(template: Instance, name: string, width: number, floor: CFrame, room: number, folder: Instance): Aura
	local look = Config.Looks[name]
	local scale, fit = width / Config.Mesh, Config.Fit(width)
	local halo, haloRest, haloGlow = buildHalo(template, look, scale, folder)
	local low = pin("Below", folder, floor * CFrame.new(0, 0.35, 0))
	local ring = pin("Ring", folder, floor)
	local cloud = pin("Glints", folder, floor)
	cloud.Size = Vector3.new(34, 12, 26) * scale * fit
	local under = pin("Bubbles", folder, floor * CFrame.new(0, 1, 0))
	under.Size = Vector3.new(20 * scale, 1, 14 * scale)

	local stars = emitter(cloud, "Stars", "Star", look.stars)
	stars.Rate = look.starRate
	stars.Lifetime = NumberRange.new(1.8, 3.4)
	stars.Speed = NumberRange.new(0.2 * scale, 0.7 * scale)
	-- Each one flashes twice while it turns.
	stars.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.22, 1.25 * scale, 0.5 * scale), NumberSequenceKeypoint.new(0.45, 0.3 * scale),
		NumberSequenceKeypoint.new(0.68, 0.95 * scale, 0.4 * scale), NumberSequenceKeypoint.new(1, 0),
	})
	stars.Rotation = NumberRange.new(-12, 12)
	stars.RotSpeed = NumberRange.new(-14, 14)
	stars.Shape = Enum.ParticleEmitterShape.Sphere
	stars.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface

	local bubbles = emitter(under, "Bubbles", "Bubble", { look.ripple:Lerp(WHITE, 0.6) })
	bubbles.Rate = look.bubbles
	bubbles.Lifetime = NumberRange.new(3.5, 5.5)
	bubbles.Speed = NumberRange.new(1.6 * scale, 2.6 * scale)
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.SpreadAngle = Vector2.new(9, 9)
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1 * scale), NumberSequenceKeypoint.new(0.3, 0.34 * scale, 0.16 * scale), NumberSequenceKeypoint.new(1, 0.5 * scale, 0.2 * scale) })
	bubbles.Transparency = range(0.5, 0.1, 1)
	bubbles.LightEmission = 0.4

	local burst = emitter(halo, "Burst", "Star", look.stars)
	burst.Enabled = false
	burst.Lifetime = NumberRange.new(1, 2)
	burst.Speed = NumberRange.new(5 * scale, 11 * scale)
	burst.Drag = 1.8
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 1.7 * scale, 0.7 * scale), NumberSequenceKeypoint.new(1, 0) })
	burst.RotSpeed = NumberRange.new(-60, 60)

	local light = Instance.new("PointLight")
	light.Range = math.min(60, 20 * scale)
	light.Color = look.light
	light.Shadows = false
	light.Parent = ring

	local self: Aura = {
		look = look, scale = scale, width = width, fit = fit, floor = floor.Y, room = room,
		halo = halo, haloRest = haloRest, haloGlow = haloGlow,
		ring = ring, arcs = {}, crystals = {},
		still = pin("Wakes", folder, CFrame.new(floor.Position)), wakes = {}, pushed = 0,
		low = low, ripples = {}, vortex = {},
		stars = stars, bubbles = bubbles, burst = burst, light = light,
		parts = { halo, ring, cloud }, frames = {},
		detail = -1, waved = 0, burstOf = -1,
	}
	buildRing(self, folder)
	buildWakes(self)
	for _ = 1, RIPPLES do
		local a, b, flat = sheet(low, "Ripple", look.ripple, 0.8)
		table.insert(self.ripples, { a = a, b = b, beam = flat })
	end
	if look.vortex > 0 then
		for i = 1, 2 do
			local disc = pin("Vortex" .. i, folder, low.CFrame * CFrame.new(0, i * 0.12, 0))
			local a, b, flat = sheet(disc, "Vortex", look.strands[if i == 1 then 2 else 1], 0.3)
			resize(a, b, flat, width * (if i == 1 then 1 else 0.62))
			flat.Transparency = NumberSequence.new(1 - look.vortex * (if i == 1 then 0.8 else 0.6))
			table.insert(self.vortex, { part = disc, spin = if i == 1 then -0.22 else -0.4, beam = flat })
			table.insert(self.parts, disc)
		end
	end
	local cover = Body.skin(template, name)
	for i = 1, look.crystals do
		local big = look.crystalSize * (if i % 2 == 0 or look.crystals <= 6 then 1 else 0.6)
		local part, skin = Body.part(template, "Satellite", scale * big, cover, folder)
		part.Size *= Vector3.new(1, look.crystalTall, 1)
		part.CastShadow = false
		table.insert(self.crystals, { part = part, rest = CFrame.Angles(0, math.pi, 0), skin = skin, size = big })
		table.insert(self.parts, part)
	end
	return self
end

-- 3 everything, 2 no haze, wide wakes or bursts, 1 far away: crescent, crystals and one bold current.
function Aura.setDetail(self: Aura, detail: number)
	if self.detail == detail then
		return
	end
	self.detail = detail
	local middle = self.arcs[1] and #self.look.strands > 3
	for _, arc in self.arcs do
		arc.beam.Enabled = if arc.haze then detail >= 3 else detail >= 2 or middle or arc.strand == 0
		arc.beam.Segments = if detail >= 3 then 6 elseif detail == 2 then 4 else 3
	end
	for _, wake in self.wakes do
		table.clear(wake.past)
		for _, line in wake.beams do
			line.Enabled = detail >= 3 or (detail == 2 and line:GetAttribute("Layer") == 1)
		end
	end
	for _, ripple in self.ripples do
		ripple.beam.Enabled = detail >= 2
	end
	for i, disc in self.vortex do
		disc.beam.Enabled = detail >= 3 or i == 1
	end
	self.stars.Enabled = detail >= 2
	self.stars.Rate = self.look.starRate * (if detail >= 3 then 1 else 0.5)
	self.bubbles.Enabled = detail >= 3
	self.light.Enabled = detail >= 2
	self.waved = 0
end

local function bump(x: number): number -- 1 at 0, fading over about a sixth of a turn
	local d = math.abs((x + math.pi) % TAU - math.pi)
	return math.exp(-(d / 0.55) ^ 2)
end

-- `calm`: Reduced Motion. The aura stays, standing still, with no particles, wakes or surges.
function Aura.update(self: Aura, rig: Body.Rig, root: CFrame, t: number, open: number, calm: boolean)
	local look, scale = self.look, self.scale
	local since, which = Body.sinceFlare(t)
	if calm then
		since = 1000
	end
	local surge = math.clamp((since - 1.6) / 0.5, 0, 1) * math.clamp(1 - (since - 2.4) / 3.4, 0, 1) ^ 1.6 * look.surge
	local clock = if calm then 0 else t
	if calm ~= self.calm then
		self.calm = calm
		for _, arc in self.arcs do
			if arc.haze then
				arc.beam.TextureSpeed = if calm then 0 else -0.35
			end
		end
	end
	local breath = 0.5 + 0.5 * math.sin(clock * 1.5)
	local frames = self.frames

	-- Crescent, currents and crystals.
	local tilt = CFrame.Angles(0, 0, 0.05 * math.sin(clock * 0.5))
	frames[1] = rig.frames.MoonHalo * tilt * self.haloRest
	local middle = rig.middle
	frames[2] = middle
	frames[3] = middle
	local n = 3
	for _, disc in self.vortex do
		n += 1
		frames[n] = CFrame.new(root.X, self.low.Position.Y + 0.12 * (n - 3), root.Z) * CFrame.Angles(0, clock * disc.spin, 0)
	end
	local count = #self.crystals
	for i, crystal in self.crystals do
		n += 1
		local angle = TAU * (i / count + clock / 24) + 0.34
		local spread = 1 + 0.07 * math.min(surge, 1.2) + (if count > 6 and i % 2 == 0 then 0.03 else -0.02)
		local spot = Pose.orbit(middle, self.width * self.fit * spread, angle, 0)
		local bob = 0.25 * scale * math.sin(clock * 1.1 + i * 2)
		frames[n] = CFrame.new(spot.Position + Vector3.new(0, bob + surge * 0.9 * scale, 0)) * spot.Rotation * CFrame.Angles(0, surge * 2, 0) * crystal.rest
	end
	workspace:BulkMoveTo(self.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	-- Wakes: where each wingtip was, carried back by the water.
	if self.detail >= 2 and not calm then
		self.pushed = math.min(self.pushed, t)
		local back = -root.LookVector * 5.5 * scale * look.wakeLength
		local gap = STEP / 4
		local steps = if t - self.pushed > 1 then 1 else math.floor((t - self.pushed) / gap)
		for _, wake in self.wakes do
			local tip = rig.frames[wake.side].Position
			local past = wake.past
			for _ = 1, steps do
				table.insert(past, 1, tip)
			end
			while #past > POINTS * 4 do
				table.remove(past)
			end
		end
		self.pushed = if steps == 1 and t - self.pushed > 1 then t else self.pushed + steps * gap
		local part = (t - self.pushed) / gap
		local origin = self.still.Position
		local spots: { Vector3 } = {}
		for _, wake in self.wakes do
			local past = wake.past
			for k = 0, POINTS - 1 do
				local age = k * 4 - part
				local low = math.max(0, math.floor(age))
				local a = if low == 0 then rig.frames[wake.side].Position else past[math.min(low, #past)] or rig.frames[wake.side].Position
				local b = past[math.min(low + 1, #past)] or a
				local p = if k == 0 then rig.frames[wake.side].Position else a:Lerp(b, math.clamp(age - low, 0, 1))
				spots[k] = p + back * (k * STEP) + Vector3.new(0, 0.22 * scale * k * math.sin(t * 1.3 - k * 1.1), 0) - origin
			end
			for k = 0, POINTS - 1 do
				local way = (spots[math.min(k + 1, POINTS - 1)] - spots[math.max(k - 1, 0)])
				wake.points[k + 1].CFrame = along(spots[k], way)
			end
			for i, line in wake.beams do
				local k = (i - 1) % (POINTS - 1)
				local bend = (spots[k + 1] - spots[k]).Magnitude / 3
				line.CurveSize0, line.CurveSize1 = bend, bend
			end
		end
	end

	-- Widths, colours and light change a little slower than the frame rate; the eye cannot tell.
	if t - self.waved < 1 / Config.Ribbon.Wave and t >= self.waved then
		return
	end
	self.waved = t
	local far = self.detail <= 1
	local front = (since - 1.8) * 2.6 -- where the surge has got to on its way round
	for _, arc in self.arcs do
		if not arc.beam.Enabled then
			continue
		end
		local function wide(a: number): number
			local flow = 0.95 + 0.55 * math.sin(5 * a + arc.strand - clock * 1.4)
			if arc.haze then
				flow = 1.05 + 0.35 * math.sin(2 * a - clock * 0.8)
			elseif look.rainbow then
				flow = 1 + 0.12 * math.sin(3 * a - clock * 1.4) -- one closed band
			end
			local wave = if since > 1.8 and since < 5 then look.surge * 2 * (bump(a - front) + bump(a + front)) else 0
			return arc.base * (flow + wave) * (if far then 2.4 else 1)
		end
		arc.beam.Width0, arc.beam.Width1 = wide(arc.at), wide(arc.at + TAU / NODES)
		if look.rainbow and not arc.haze then
			arc.beam.Color = ColorSequence.new(
				Color3.fromHSV((arc.at / TAU + arc.tint - clock * 0.09) % 1, 0.78, 1),
				Color3.fromHSV((arc.at / TAU + 1 / NODES + arc.tint - clock * 0.09) % 1, 0.78, 1)
			)
		end
	end
	local halo = if look.rainbow then Color3.fromHSV((clock * 0.06) % 1, 0.45, 1) else look.halo
	self.halo.Color = halo:Lerp(WHITE, math.min(0.6, 0.12 * breath + 0.4 * surge))
	local shown = NumberSequence.new(math.clamp(1 - look.haloGlow * (0.5 + 0.18 * breath + 0.35 * surge), 0, 1))
	for _, line in self.haloGlow do
		line.Transparency = shown
		if look.rainbow then
			line.Color = ColorSequence.new(halo)
		end
	end
	if look.rainbow then
		-- The plates of this skin are light and shade only, so the parts' own colours flow through the whole body.
		for i, part in rig.parts do
			part.Color = Color3.fromHSV((clock * 0.07 + SPECTRUM[i]) % 1, 0.78, 1)
		end
		for i, crystal in self.crystals do
			crystal.part.Color = Color3.fromHSV((clock * 0.07 + i / #self.crystals) % 1, 0.75, 1)
		end
	end
	local strength = look.shine * (0.8 + 0.4 * breath + 1.2 * surge)
	for _, skin in rig.skins do
		skin.EmissiveStrength = strength
	end
	for _, crystal in self.crystals do
		if crystal.skin then
			crystal.skin.EmissiveStrength = look.shine * (1.3 + 0.5 * breath + 1.6 * surge)
		end
	end
	self.light.Brightness = look.lightStrength * (0.7 + 0.4 * breath + 1.3 * surge)

	if self.detail >= 2 then
		self.low.CFrame = CFrame.new(root.X, self.low.Position.Y, root.Z)
		for i, ripple in self.ripples do
			local age = (clock / 6.5 + (i - 1) / RIPPLES) % 1
			local power = look.rippleStrength
			local size = self.width * (0.25 + 1.05 * age)
			-- The last one answers the surge.
			if i == RIPPLES and since > 2.2 and since < 5.2 then
				age = (since - 2.2) / 3
				size = self.width * (0.2 + 1.4 * (1 - (1 - age) ^ 2))
				power = math.min(1, power * 1.6)
			end
			resize(ripple.a, ripple.b, ripple.beam, math.min(size, self.room))
			local seen = power * math.sin(math.pi * age) ^ 0.8 * (1 - 0.4 * age)
			ripple.beam.Transparency = NumberSequence.new(math.clamp(1 - seen, 0, 1))
		end
	end
	self.stars.Enabled = self.detail >= 2 and not calm
	self.bubbles.Enabled = self.detail >= 3 and not calm
	if since > 1.8 and since < 3 and self.burstOf ~= which then
		self.burstOf = which
		if self.detail >= 3 then
			self.burst:Emit(math.floor(22 * look.surge))
		end
	end
	for _, wake in self.wakes do
		if calm and wake.beams[1].Enabled then
			for _, line in wake.beams do
				line.Enabled = false
			end
		end
	end
end

return Aura
