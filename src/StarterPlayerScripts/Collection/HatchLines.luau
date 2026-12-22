--!strict
-- A pool of beams for hatch effects. Each frame: begin(), any number of line/arc/ring calls, finish().
-- Beams are reused in call order and only written when something changed, so nothing is created mid-show
-- after the first busy frame. All positions are in the root part's space.
local HatchLines = {}

type Slot = { a: Attachment, b: Attachment, beam: Beam, colour: Color3?, opacity: number, glow: number, front: number }
export type Painter = {
	begin: (glow: number?) -> (), -- 0 solid colour for daylight, 1 bright light for a dark stage
	line: (p: Vector3, q: Vector3, from: number, to: number, colour: Color3, opacity: number, front: number?) -> (),
	arc: (centre: Vector3, u: Vector3, v: Vector3, r: number, phase: number, span: number, from: number, to: number, colour: Color3, opacity: number, front: number?) -> (),
	ring: (centre: Vector3, u: Vector3, v: Vector3, r: number, phase: number, gap: number, width: number, colour: Color3, opacity: number, count: number?, front: number?) -> (),
	finish: () -> (),
	peak: () -> number,
}

local cos, sin = math.cos, math.sin
local colours: { [Color3]: ColorSequence } = {}
local fades: { [number]: NumberSequence } = {}
for i = 0, 40 do
	fades[i] = NumberSequence.new(1 - i / 40)
end

function HatchLines.new(root: BasePart): Painter
	local straight: { Slot }, curved: { Slot } = {}, {}
	local lines, arcs, glow, peak = 0, 0, 0, 0

	local function take(pool: { Slot }, index: number, segments: number, from: number, to: number, colour: Color3, opacity: number, front: number): Slot
		local slot = pool[index]
		if not slot then
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = root, root
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a, b
			beam.FaceCamera = true
			beam.LightInfluence = 0
			beam.Segments = segments
			beam.LightEmission = 0
			beam.Parent = root
			slot = { a = a, b = b, beam = beam, colour = nil, opacity = -1, glow = 0, front = 0 }
			pool[index] = slot
		end
		local beam = slot.beam
		if slot.colour ~= colour then
			slot.colour = colour
			local sequence = colours[colour]
			if not sequence then
				sequence = ColorSequence.new(colour)
				colours[colour] = sequence
			end
			beam.Color = sequence
		end
		local step = math.clamp(math.round(opacity * 40), 0, 40)
		if slot.opacity ~= step then
			slot.opacity = step
			beam.Transparency = fades[step]
		end
		if math.abs(slot.glow - glow) > 0.04 then
			slot.glow = glow
			beam.LightEmission = glow * 0.85
			beam.Brightness = 1 + glow * 1.6
		end
		if slot.front ~= front then
			slot.front = front
			beam.ZOffset = front
		end
		beam.Width0, beam.Width1 = from, to
		if not beam.Enabled then
			beam.Enabled = true
		end
		return slot
	end

	local painter = {} :: Painter
	function painter.begin(light: number?)
		lines, arcs, glow = 0, 0, light or 0
	end
	function painter.line(p, q, from, to, colour, opacity, front)
		if opacity < 0.025 or from + to < 0.004 then
			return
		end
		lines += 1
		local slot = take(straight, lines, 1, from, to, colour, opacity, front or 0)
		slot.a.Position, slot.b.Position = p, q
	end
	-- Part of a circle in the plane of u and v, up to about a third of the way round.
	function painter.arc(centre, u, v, r, phase, span, from, to, colour, opacity, front)
		if opacity < 0.025 or from + to < 0.004 or r < 0.02 then
			return
		end
		arcs += 1
		local slot = take(curved, arcs, 9, from, to, colour, opacity, front or 0)
		local last = phase + span
		local normal = u:Cross(v).Unit
		slot.a.CFrame = CFrame.fromMatrix(centre + (u * cos(phase) + v * sin(phase)) * r, (v * cos(phase) - u * sin(phase)).Unit, normal)
		slot.b.CFrame = CFrame.fromMatrix(centre + (u * cos(last) + v * sin(last)) * r, (v * cos(last) - u * sin(last)).Unit, normal)
		local curve = 4 / 3 * math.tan(span / 4) * r
		slot.beam.CurveSize0, slot.beam.CurveSize1 = curve, curve
	end
	function painter.ring(centre, u, v, r, phase, gap, width, colour, opacity, count, front)
		local many = count or 4
		local span = 2 * math.pi / many
		for i = 0, many - 1 do
			painter.arc(centre, u, v, r, phase + i * span, span - gap, width, width, colour, opacity, front)
		end
	end
	function painter.finish()
		peak = math.max(peak, lines + arcs)
		for i = lines + 1, #straight do
			if straight[i].beam.Enabled then
				straight[i].beam.Enabled = false
			end
		end
		for i = arcs + 1, #curved do
			if curved[i].beam.Enabled then
				curved[i].beam.Enabled = false
			end
		end
	end
	function painter.peak()
		return peak
	end
	return painter
end

-- An anchored prop that never touches physics, clicks or shadows.
function HatchLines.part(parent: Instance, name: string, shape: Enum.PartType, colour: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Color = colour
	part.Material = material or Enum.Material.Neon
	part.Transparency = 1
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = parent
	return part
end

-- Lays a thin cylinder as a flat disc: `facing` is the way its face points.
function HatchLines.disc(part: Part, at: Vector3, facing: Vector3, radius: number, opacity: number)
	part.Transparency = 1 - math.clamp(opacity, 0, 1)
	if opacity > 0.02 then
		part.Size = Vector3.new(0.05, radius * 2, radius * 2)
		part.CFrame = CFrame.lookAlong(at, facing, if math.abs(facing.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0)
	end
end

return HatchLines
