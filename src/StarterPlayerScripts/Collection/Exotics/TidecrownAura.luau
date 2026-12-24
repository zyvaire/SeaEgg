--!strict
-- The aura: energy down the spine, lightning between the antlers, burning eyes, ribbons from the tail, drifting glints,
-- water thrown aside in turns and an occasional shockwave. Everything is made once. The engine moves nearly all of it,
-- because it rides on the bones; the script only changes widths, brightness and the shape of the lightning.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("TidecrownConfig"))
local Body = require(script.Parent:WaitForChild("TidecrownBody"))
local Bolts, Surge = Config.Bolts, Config.Surge

local Aura = {}
local V = Vector3.new

type Link = { beam: Beam, haze: boolean, at: number, base: number }
type Bolt = { a: Attachment, b: Attachment, nodes: { Attachment }, beams: { Beam }, glow: { Beam } }
type Ring = { part: BasePart, a: Attachment, b: Attachment, beam: Beam, late: number }
export type Aura = {
	look: Config.Look, scale: number, length: number, links: { Link }, bolts: { Bolt }, trails: { Trail }, fine: { Trail },
	eyes: { ParticleEmitter }, gleams: { Beam }, glints: { ParticleEmitter }, push: { ParticleEmitter }, bubbles: { ParticleEmitter },
	rings: { Ring }, lights: { PointLight }, random: Random,
	detail: number, waved: number, shaped: number, calm: boolean?, striking: boolean?, surging: boolean?, pushing: boolean?,
}

local function beam(a: Attachment, b: Attachment, picture: string?, colour: Color3, emission: number, parent: Instance): Beam
	local new = Instance.new("Beam")
	new.Attachment0, new.Attachment1 = a, b
	new.FaceCamera = true
	new.Segments = 4
	new.LightInfluence = 0
	new.LightEmission = emission
	new.Color = ColorSequence.new(colour)
	new.Transparency = NumberSequence.new(0)
	if picture then
		new.Texture = (Config.Pictures :: any)[picture]
		new.TextureMode = Enum.TextureMode.Stretch
		new.TextureLength = 1
		new.TextureSpeed = 0
	end
	new.Parent = parent
	return new
end

local function emitter(at: Instance, name: string, picture: string, a: Color3, b: Color3): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Name = name
	new.Texture = (Config.Pictures :: any)[picture]
	new.Color = ColorSequence.new(a, b)
	new.LightInfluence = 0
	new.LightEmission = 0.8
	new.Enabled = false
	new.Parent = at
	return new
end

local function keys(...: { number }): NumberSequence
	local list = {}
	for _, k in { ... } do
		table.insert(list, NumberSequenceKeypoint.new(k[1], k[2], k[3] or 0))
	end
	return NumberSequence.new(list)
end

-- Seconds since the last shockwave. Every player's game works out the same moments.
function Aura.since(t: number): number
	local function start(slot: number): number
		return slot * Surge.Every + Surge.Jitter * (0.5 + 0.5 * math.sin(slot * 12.9898))
	end
	local slot = math.floor(t / Surge.Every)
	if t < start(slot) then
		slot -= 1
	end
	return t - start(slot)
end

-- The crest of the back, neck to tail, in the Blender file's axes: x, sideways, height of the body's middle and its radius.
local CREST = {
	{ "Skull", -5.9, 0, 2.2, 0.1 }, { "Spine01", -4.95, 0.12, 1.7, 0 }, { "Spine02", -4.05, 0.2, 0.75, 0 }, { "Spine03", -3.5, 0.24, -0.15, 0 },
	{ "Spine04", -2.9, 0.22, -0.75, 0 }, { "Spine05", -2.05, 0.09, -1.05, 0 }, { "Spine06", -1, -0.18, -1.2, 0 }, { "Spine07", 0.05, -0.44, -1.1, 0 },
	{ "Spine08", 1.0, -0.66, -0.65, 0 }, { "Spine09", 1.85, -0.81, 0.15, 0 }, { "Spine10", 2.88, -0.77, 1.1, 0 }, { "Spine11", 4.1, -0.45, 2, 0 },
	{ "Spine12", 5.4, 0.07, 2.22, 0 }, { "Spine13", 6.55, 0.49, 1.85, 0 }, { "Spine14", 7.25, 0.72, 0.8, 0 }, { "Spine15", 7.35, 0.8, -0.2, 0 },
}

local function buildSpine(self: Aura, rig: Body.Rig)
	local Colour = self.look
	local points = {}
	for i, k in CREST do
		-- Each point's X runs along the back, so that the beams bend with it.
		local p, n = CREST[math.max(1, i - 1)], CREST[math.min(#CREST, i + 1)]
		local way = V(-(n[2] - p[2] :: any), n[4] - p[4] :: any, n[3] - p[3] :: any).Unit
		local side = way:Cross(V(0, 0, 1)).Unit
		points[i] = Body.attach(rig, k[1] :: any, V(k[2] :: any, k[3] :: any, k[4] :: any), CFrame.fromMatrix(Vector3.zero, way, side))
	end
	for i = 1, #points - 1 do
		local a, b = CREST[i], CREST[i + 1]
		local gap = V(b[2] - a[2] :: any, b[3] - a[3] :: any, b[4] - a[4] :: any).Magnitude * self.scale
		for layer = 1, 3 do
			local picture = if layer == 1 then nil elseif layer == 2 then "Flow" else nil
			local colour = if layer == 3 then Colour.Energy else Colour.Core
			local line = beam(points[i], points[i + 1], picture, colour, if layer == 1 then 0.4 else 0.15, rig.mesh)
			line.CurveSize0, line.CurveSize1 = gap / 3, gap / 3
			line.ZOffset = 0.12 * self.scale * (4 - layer)
			line.TextureSpeed = if layer == 2 then -0.9 else 0
			line.Transparency = NumberSequence.new(if layer == 3 then 0.3 else 0)
			table.insert(self.links, { beam = line, haze = layer > 1, at = i / #points, base = (if layer == 1 then 0.12 elseif layer == 2 then 1.5 else 0.42) * self.scale })
		end
	end
end

local function buildBolts(self: Aura, rig: Body.Rig)
	local Colour = self.look
	for pair = 1, 3 do
		local bolt: Bolt = { a = Body.mark(rig, "AntlerL" .. pair), b = Body.mark(rig, "AntlerR" .. pair), nodes = {}, beams = {}, glow = {} }
		local skull = bolt.a.Parent
		bolt.nodes[0] = bolt.a
		for i = 1, Bolts.Nodes - 1 do
			local node = Instance.new("Attachment")
			node.Position = bolt.a.Position:Lerp(bolt.b.Position, i / Bolts.Nodes)
			node.Parent = skull
			bolt.nodes[i] = node
		end
		bolt.nodes[Bolts.Nodes] = bolt.b
		for i = 1, Bolts.Nodes do
			local core = beam(bolt.nodes[i - 1], bolt.nodes[i], nil, Colour.Hot, 0.9, rig.mesh)
			core.Width0, core.Width1 = 0.045 * self.scale, 0.045 * self.scale
			core.Segments = 1
			local glow = beam(bolt.nodes[i - 1], bolt.nodes[i], nil, Colour.Gold, 0.2, rig.mesh)
			glow.Width0, glow.Width1 = 0.13 * self.scale, 0.13 * self.scale
			glow.ZOffset = -0.05 * self.scale
			glow.Transparency = NumberSequence.new(0.15)
			glow.Segments = 1
			table.insert(bolt.beams, core)
			table.insert(bolt.glow, glow)
		end
		table.insert(self.bolts, bolt)
	end
end

local function trail(rig: Body.Rig, bone: string, a: Vector3, b: Vector3, life: number, picture: string?, from: Color3, to: Color3, solid: number): Trail
	local new = Instance.new("Trail")
	new.Attachment0, new.Attachment1 = Body.attach(rig, bone, a), Body.attach(rig, bone, b)
	new.Lifetime = life
	new.FaceCamera = true
	new.LightInfluence = 0
	new.LightEmission = 0.15
	if picture then
		new.Texture = (Config.Pictures :: any)[picture]
		new.TextureMode = Enum.TextureMode.Stretch
	end
	new.Color = ColorSequence.new(from, to)
	new.Transparency = keys({ 0, solid }, { 0.5, solid + (1 - solid) * 0.4 }, { 1, 1 })
	new.WidthScale = keys({ 0, 1 }, { 0.6, 1.5 }, { 1, 0.3 })
	new.MinLength = 0.05 * rig.scale
	new.Enabled = false
	new.Parent = rig.mesh
	return new
end

local function buildTrails(self: Aura, rig: Body.Rig)
	local Colour = self.look
	local s = Config.Marks
	local function spread(name: string, half: number): (Vector3, Vector3)
		return s[name][2] + V(half, 0, 0), s[name][2] - V(half, 0, 0)
	end
	local slow = Config.Trail.Tail * math.clamp(rig.length / 64, 0.7, 1.3)
	for _, name in { "TailL", "TailR" } do
		local a, b = spread(name, 0.13)
		table.insert(self.trails, trail(rig, "Spine15", a, b, slow, nil, Colour.Core, Colour.Energy, 0.05))
		a, b = spread(name, 0.95)
		table.insert(self.fine, trail(rig, "Spine15", a, b, slow * 1.1, "Flow", Colour.Energy, Colour.Deep, 0))
	end
	local a, b = spread("TailM", 0.09)
	table.insert(self.trails, trail(rig, "Spine15", a, b, slow * 1.15, nil, Colour.Hot, Colour.Gold, 0.05))
	for _, name in { "WhiskerL", "WhiskerR" } do
		a, b = spread(name, 0.05)
		table.insert(self.fine, trail(rig, "Skull", a, b, Config.Trail.Whisker, nil, Colour.Eye, Colour.Energy, 0.2))
	end
end

local function buildParticles(self: Aura, rig: Body.Rig)
	local Colour = self.look
	local s = self.scale
	for _, side in { "L", "R" } do
		-- The eyes: a steady gleam that stays with the head, and a streak drawn back from it.
		local eye = Body.mark(rig, "Eye" .. side)
		local gleam = emitter(eye, "Eye", "Star", Colour.Core, Colour.Eye)
		gleam.LockedToPart = true
		gleam.Lifetime = NumberRange.new(1)
		gleam.Rate = 4
		gleam.Speed = NumberRange.new(0)
		gleam.Size = keys({ 0, 0.8 * s }, { 0.5, 1.5 * s }, { 1, 0.8 * s })
		gleam.Transparency = keys({ 0, 1 }, { 0.5, 0.15 }, { 1, 1 })
		gleam.LightEmission = 0.6
		gleam.ZOffset = 0.35 * s
		table.insert(self.eyes, gleam)
		local streak = beam(eye, Body.mark(rig, "Brow" .. side), nil, Colour.Eye, 0.3, rig.mesh)
		streak.Width0, streak.Width1 = 0.3 * s, 0.03 * s
		streak.Transparency = NumberSequence.new(0.15, 1)
		streak.ZOffset = 0.3 * s
		table.insert(self.gleams, streak)
		-- Water pushed off the outside of a turn, as rings that open like ripples.
		for _, bone in { "Spine05", "Spine09" } do
			local k = if side == "L" then -1 else 1
			local flank = Body.attach(rig, bone, if bone == "Spine05" then V(-2.3, 1.2 * k, -2.1) else V(1.9, -0.8 + 0.8 * k, -0.6), CFrame.lookAlong(Vector3.zero, V(-0.45, 0, k)))
			local push = emitter(flank, "Push" .. side, "Ripple", Colour.Water, Colour.Water)
			push.EmissionDirection = Enum.NormalId.Front
			push.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
			push.Lifetime = NumberRange.new(1.8, 2.3)
			push.Rate = 1.3
			push.Speed = NumberRange.new(1.5 * s, 2 * s)
			push.Drag = 0.9
			push.SpreadAngle = Vector2.new(8, 8)
			push.Size = keys({ 0, 0.8 * s }, { 0.4, 3.6 * s }, { 1, 5.6 * s })
			push.Transparency = keys({ 0, 1 }, { 0.15, 0.62 }, { 1, 1 })
			push.LightEmission = 0.35
			table.insert(self.push, push)
		end
	end
	for _, k in { { "Spine02", V(-4.6, 0.2, -0.2) }, { "Spine07", V(-0.4, -0.3, -2) }, { "Spine12", V(5.2, 0, 1.6) } } :: { { any } } do
		local glint = emitter(Body.attach(rig, k[1], k[2]), "Glints", "Star", Colour.Core, Colour.Energy)
		glint.Lifetime = NumberRange.new(2.4, 4.2)
		glint.Rate = 3
		glint.Speed = NumberRange.new(0.5 * s, 1.15 * s)
		glint.Drag = 0.35
		glint.SpreadAngle = Vector2.new(180, 180)
		glint.Size = keys({ 0, 0 }, { 0.35, 0.3 * s, 0.12 * s }, { 0.55, 0.1 * s }, { 0.75, 0.24 * s, 0.1 * s }, { 1, 0 })
		glint.Rotation = NumberRange.new(-15, 15)
		table.insert(self.glints, glint)
	end
	for _, k in { { "ClawL", V(-4.9, -2.4, -3) }, { "ClawR", V(-4.9, 2.4, -3) } } :: { { any } } do
		local bubble = emitter(Body.attach(rig, k[1], k[2]), "Bubbles", "Bubble", Colour.Water, Color3.new(1, 1, 1))
		bubble.Lifetime = NumberRange.new(2, 3.4)
		bubble.Rate = 7
		bubble.Speed = NumberRange.new(0.2 * s, 0.6 * s)
		bubble.Acceleration = V(0, 0.45 * s, 0)
		bubble.SpreadAngle = Vector2.new(180, 180)
		bubble.Size = keys({ 0, 0.05 * s }, { 0.3, 0.16 * s, 0.08 * s }, { 1, 0.22 * s, 0.1 * s })
		bubble.Transparency = keys({ 0, 0.6 }, { 0.2, 0.15 }, { 1, 1 })
		bubble.LightEmission = 0.4
		table.insert(self.bubbles, bubble)
	end
end

function Aura.new(rig: Body.Rig, look: Config.Look, folder: Instance): Aura
	local Colour = look
	local self: Aura = {
		look = look, scale = rig.scale, length = rig.length, links = {}, bolts = {}, trails = {}, fine = {}, eyes = {}, gleams = {}, glints = {},
		push = {}, bubbles = {}, rings = {}, lights = {}, random = Random.new(11), detail = -1, waved = 0, shaped = 0,
	}
	buildSpine(self, rig)
	buildBolts(self, rig)
	buildTrails(self, rig)
	buildParticles(self, rig)
	for i = 1, 2 do
		local part = Instance.new("Part")
		part.Name = "Shockwave"
		part.Size = Vector3.one
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		part.Parent = folder
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = part, part
		local ring = beam(a, b, "Ripple", if i == 1 then Colour.Energy else Colour.Core, 0.85, part)
		ring.FaceCamera = false
		ring.Segments = 1
		ring.Enabled = false
		table.insert(self.rings, { part = part, a = a, b = b, beam = ring, late = (i - 1) * 0.45 })
	end
	for _, k in { { "Skull", V(-6.6, 0, 3.2) }, { "Spine07", V(0, -0.3, -4.2) } } :: { { any } } do
		local light = Instance.new("PointLight")
		light.Color = Colour.Light
		light.Range = math.min(60, 9 * self.scale)
		light.Shadows = false
		light.Parent = Body.attach(rig, k[1], k[2])
		table.insert(self.lights, light)
	end
	Aura.setDetail(self, 0)
	return self
end

-- 3 everything, 2 no braids, fine trails or second light, 1 far away: the spine, the eyes and the tail ribbons, 0 off.
function Aura.setDetail(self: Aura, detail: number)
	if self.detail == detail then
		return
	end
	self.detail = detail
	self.waved, self.shaped = 0, 0
	self.striking, self.pushing, self.surging, self.calm = nil, nil, nil, nil
	for _, link in self.links do
		link.beam.Enabled = if link.haze then (if link.beam.Texture == Config.Pictures.Flow then detail >= 3 else detail >= 2) else detail >= 1
		link.beam.Segments = if detail >= 3 then 4 else 2
	end
	for _, streak in self.gleams do
		streak.Enabled = detail >= 1
	end
	for _, ring in self.rings do
		ring.beam.Enabled = false -- a shockwave under way comes back in the same frame
	end
	for _, eye in self.eyes do
		eye.Enabled = detail >= 1
	end
	for _, glint in self.glints do
		glint.Rate = if detail >= 3 then 3 else 1.5
	end
	for i, light in self.lights do
		light.Enabled = detail >= 3 or (detail == 2 and i == 1)
	end
	if detail == 0 then
		for _, list in { self.trails, self.fine } do
			for _, line in list do
				line.Enabled = false
				line:Clear()
			end
		end
		for _, list in { self.glints, self.push, self.bubbles, self.eyes } do
			for _, dots in list do
				dots.Enabled = false
				dots:Clear()
			end
		end
		for _, bolt in self.bolts do
			for i = 1, #bolt.beams do
				bolt.beams[i].Enabled, bolt.glow[i].Enabled = false, false
			end
		end
	end
end

-- Things that only begin or end when Reduced Motion or the detail changes.
local function settle(self: Aura, calm: boolean)
	self.calm = calm
	for _, line in self.trails do
		line.Enabled = not calm
	end
	for _, line in self.fine do
		line.Enabled = self.detail >= 3 and not calm
	end
	for _, glint in self.glints do
		glint.Enabled = self.detail >= 2 and not calm
	end
	for _, link in self.links do
		if link.beam.Texture == Config.Pictures.Flow then
			link.beam.TextureSpeed = if calm then 0 else -0.9
		end
	end
	if calm then
		for _, list in { self.trails, self.fine } do
			for _, line in list do
				line:Clear()
			end
		end
	end
end

local function strike(self: Aura, on: boolean)
	self.striking = on
	for i, bolt in self.bolts do
		local shown = on and (self.detail >= 3 or i == 1)
		for k = 1, #bolt.beams do
			bolt.beams[k].Enabled = shown
			bolt.glow[k].Enabled = shown and self.detail >= 2
		end
	end
end

-- `turn`: how hard it turns, -1 to 1. `calm`: Reduced Motion, where the energy glows without moving, flashing or bursting.
function Aura.update(self: Aura, rig: Body.Rig, along: number, t: number, turn: number, calm: boolean)
	if self.detail == 0 then
		return
	end
	if self.calm ~= calm then
		settle(self, calm)
	end
	local since = if calm then 1000 else Aura.since(t)

	-- A new shape for the lightning several times a second, only while it strikes.
	local striking = not calm and (since < 1.6 or (self.detail >= 2 and (t % Bolts.Every) < Bolts.Lasts))
	if striking ~= self.striking then
		strike(self, striking)
	end
	if striking and math.abs(t - self.shaped) > 1 / Bolts.Rate then
		self.shaped = t
		for i, bolt in self.bolts do
			if self.detail < 3 and i > 1 then
				break
			end
			local from, to = bolt.a.Position, bolt.b.Position
			local reach = (to - from).Magnitude
			for k = 1, Bolts.Nodes - 1 do
				local loose = reach * 0.15 * math.sin(math.pi * k / Bolts.Nodes)
				bolt.nodes[k].Position = from:Lerp(to, k / Bolts.Nodes) + self.random:NextUnitVector() * loose
			end
		end
	end

	-- The shockwave: two rings open round the body and run from the head to the tail.
	local surging = self.detail >= 2 and since < Surge.Lasts + 0.5
	if surging then
		for _, ring in self.rings do
			local age = (since - ring.late) / Surge.Lasts
			local seen = age > 0 and age < 1
			ring.beam.Enabled = seen
			if seen then
				local size = self.length * (0.12 + 0.46 * (1 - (1 - age) ^ 2)) -- no wider, or it would open over the neighbours
				ring.part.CFrame = Body.at(rig, along, self.length * 0.72 * age)
				ring.a.Position, ring.b.Position = V(-size / 2, 0, 0), V(size / 2, 0, 0)
				ring.beam.Width0, ring.beam.Width1 = size, size
				ring.beam.Transparency = NumberSequence.new(1 - 0.8 * math.sin(math.pi * math.sqrt(age)) ^ 0.8)
			end
		end
	elseif self.surging then
		for _, ring in self.rings do
			ring.beam.Enabled = false
		end
	end
	self.surging = surging

	if math.abs(t - self.waved) < 1 / Config.Wave then
		return
	end
	self.waved = t
	local clock = if calm then 0 else t
	local far = if self.detail == 1 then 3.2 else 1
	local front = since / 1.6 -- the surge runs down the back in 1.6 seconds
	local function wide(at: number): number
		local pulse = math.max(0, math.sin(6.2832 * (at * 1.5 - clock * 0.42))) ^ 6
		local surge = if front < 1.4 then 2.2 * math.exp(-((at - front) / 0.12) ^ 2) else 0
		return 0.72 + 0.75 * pulse + surge
	end
	for _, link in self.links do
		if link.beam.Enabled then
			local taper = 1.1 - 0.5 * link.at
			link.beam.Width0 = link.base * taper * wide(link.at) * far
			link.beam.Width1 = link.base * (taper - 0.5 / #CREST) * wide(link.at + 1 / #CREST) * far
		end
	end
	local flare = if since < 3 then math.exp(-((since - 0.5) / 0.8) ^ 2) else 0
	for i, light in self.lights do
		light.Brightness = 0.7 + 0.2 * math.sin(clock * 1.7 + i) + 0.8 * flare
	end

	-- Water is thrown from the outside of a turn, and from the claws.
	local pushing = not calm and self.detail >= 2 and math.abs(turn) > 0.55
	if pushing ~= self.pushing then
		self.pushing = pushing
		for _, push in self.push do
			push.Enabled = pushing and (push.Name == "PushR") == (turn > 0)
		end
		for _, bubble in self.bubbles do
			bubble.Enabled = pushing and self.detail >= 3
		end
	end
end

return Aura
