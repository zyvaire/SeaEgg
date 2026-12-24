--!strict
-- The light show round a hatch: charge rings, a portal behind the creature, ribbons, crystals, lightning and
-- shockwaves over the sand. Local and cosmetic; the hatch, inventory and camera do not depend on it.
-- Design by ChatGPT (Tasks/07B). Beams are drawn in solid colour, not as added light: added light turns white
-- on this pale sand. Everything sits behind the creature, so its face is never covered.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

type Strip = { a: Attachment, b: Attachment, beam: Beam, shown: number }
export type Show = {
	draw: (seconds: number, centre: Vector3) -> (), -- seconds from the burst; negative while charging
	lift: number, -- how high the creature's middle should rise above the sand
}

local WHITE = Color3.new(1, 1, 1)
local TAU = 2 * math.pi
local CHARGE = 0.52 -- seconds of shaking and cracking before the burst
local rgb = Color3.fromRGB
local cos, sin = math.cos, math.sin

local RARITY_TIER = { Common = 0, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 4, Mythical = 5, Secret = 5, Divine = 5 }
local MUTATION_TIER = { Normal = 0, Silver = 1, Golden = 2, Diamond = 3, Rainbow = 4, Abyssal = 5 }
type Look = { main: Color3, accent: Color3, dark: Color3 }
local LOOKS: { [string]: Look } = {
	Normal = { main = rgb(0, 190, 230), accent = rgb(255, 176, 40), dark = rgb(12, 74, 120) },
	Silver = { main = rgb(96, 140, 220), accent = rgb(226, 238, 255), dark = rgb(38, 58, 110) },
	Golden = { main = rgb(255, 158, 0), accent = rgb(255, 226, 60), dark = rgb(120, 52, 0) },
	Diamond = { main = rgb(0, 200, 255), accent = rgb(120, 110, 255), dark = rgb(6, 40, 116) },
	Rainbow = { main = rgb(255, 40, 170), accent = rgb(0, 224, 200), dark = rgb(28, 14, 92) },
	Abyssal = { main = rgb(178, 28, 255), accent = rgb(0, 214, 255), dark = rgb(14, 2, 40) },
}
local RARITY_COLOUR: { [string]: Color3 } = {
	Uncommon = rgb(30, 214, 120), Rare = rgb(30, 130, 255), Epic = rgb(170, 60, 255), Legendary = rgb(255, 150, 20),
	Mythical = rgb(255, 60, 160), Secret = rgb(220, 20, 60), Divine = rgb(255, 214, 90),
}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function ease(t: number): number
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end
local function hue(at: number): Color3
	return Color3.fromHSV(at % 1, 0.86, 1)
end
local function pale(colour: Color3, much: number): Color3
	return colour:Lerp(WHITE, much)
end

------------------------------------------------------------------ pieces
local function newStrip(root: BasePart, colour: Color3, segments: number, front: number): Strip
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = root, root
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(colour)
	beam.LightEmission = 0
	beam.LightInfluence = 0
	beam.Segments = segments
	beam.ZOffset = front
	beam.Enabled = false
	beam.Parent = root
	return { a = a, b = b, beam = beam, shown = -1 }
end

local function show(strip: Strip, opacity: number, from: number, to: number): boolean
	local beam = strip.beam
	if opacity < 0.02 or from + to < 0.004 then
		if beam.Enabled then
			beam.Enabled = false
		end
		return false
	end
	opacity = math.min(opacity, 1)
	if math.abs(opacity - strip.shown) > 0.015 then
		strip.shown = opacity
		beam.Transparency = NumberSequence.new(1 - opacity)
	end
	beam.Width0, beam.Width1 = from, to
	beam.Enabled = true
	return true
end

local function line(strip: Strip, p: Vector3, q: Vector3, from: number, to: number, opacity: number)
	if show(strip, opacity, from, to) then
		strip.a.Position, strip.b.Position = p, q
	end
end

-- Part of a circle in the plane of u and v.
local function arc(strip: Strip, centre: Vector3, u: Vector3, v: Vector3, r: number, phase: number, span: number, from: number, to: number, opacity: number)
	if not show(strip, opacity, from, to) then
		return
	end
	local last = phase + span
	local normal = u:Cross(v).Unit
	strip.a.CFrame = CFrame.fromMatrix(centre + (u * cos(phase) + v * sin(phase)) * r, v * cos(phase) - u * sin(phase), normal)
	strip.b.CFrame = CFrame.fromMatrix(centre + (u * cos(last) + v * sin(last)) * r, v * cos(last) - u * sin(last), normal)
	local curve = 4 / 3 * math.tan(span / 4) * r
	strip.beam.CurveSize0, strip.beam.CurveSize1 = curve, curve
end

local function newRing(root: BasePart, colour: Color3, count: number, front: number): { Strip }
	local list = {}
	for i = 1, count do
		list[i] = newStrip(root, colour, math.ceil(40 / count), front)
	end
	return list
end

local function ring(list: { Strip }, centre: Vector3, u: Vector3, v: Vector3, r: number, phase: number, gap: number, width: number, opacity: number)
	local span = TAU / #list
	for i, strip in list do
		arc(strip, centre, u, v, r, phase + (i - 1) * span, span - gap, width, width, opacity)
	end
end

local function newDisc(root: BasePart, name: string, colour: Color3): Part
	local disc = Instance.new("Part")
	disc.Name = name
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon -- unlit, so the portal is equally dark from every side
	disc.Color = colour
	disc.Transparency = 1
	disc.Anchored = true
	disc.CanCollide, disc.CanTouch, disc.CanQuery, disc.CastShadow = false, false, false, false
	disc.Parent = root
	return disc
end

local function disc(part: Part, frame: CFrame, radius: number, opacity: number)
	part.Size = Vector3.new(0.05, radius * 2, radius * 2)
	part.CFrame = frame
	part.Transparency = 1 - opacity
end

------------------------------------------------------------------ one show
local MOST_OWN, MOST = 2, 3 -- shows at once: this player's own, and everyone's
local active: { [BasePart]: { own: boolean, tier: number } } = {}
local HatchSpectacle = {}

type Hatch = { at: CFrame, owner: number, mutation: string, rarity: string }
function HatchSpectacle.new(parent: Instance, hatch: Hatch, middle: Vector3, scale: number): Show?
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	local setting = player:GetAttribute("SeaEggHatchFX")
	local mine = hatch.owner == player.UserId
	if setting == "Off" or (not mine and (camera.CFrame.Position - middle).Magnitude > 95) then
		return nil
	end
	local tier = math.max(RARITY_TIER[hatch.rarity] or 0, MUTATION_TIER[hatch.mutation] or 0)
	local running, own, least: BasePart? = 0, 0, nil
	for old, info in active do
		if not old.Parent then
			active[old] = nil
			continue
		end
		running += 1
		if info.own then
			own += 1
			if not least or info.tier < active[least].tier then
				least = old
			end
		end
	end
	if not mine and running >= MOST then
		return nil
	elseif mine and own >= MOST_OWN and least then -- hatching in a hurry: the plainest show makes room
		if active[least].tier > tier then
			return nil
		end
		active[least] = nil
		least:Destroy()
	end

	local calm = GuiService.ReducedMotionEnabled or setting == "Reduced"
	local lite = not mine or running >= 1 or UserInputService.PreferredInput == Enum.PreferredInput.Touch or camera.ViewportSize.X < 850
	local look = LOOKS[hatch.mutation] or LOOKS.Normal
	local main, accent = look.main, look.accent
	if hatch.mutation == "Normal" then
		main = RARITY_COLOUR[hatch.rarity] or main
	end
	local rainbow = hatch.mutation == "Rainbow"
	local grand = tier >= 3
	local function tint(i: number, n: number): Color3
		return if rainbow then hue(i / n) elseif i % 2 == 0 then main else accent
	end

	local root = Instance.new("Part")
	root.Name = "SeaEggHatchVFX"
	root.Anchored = true
	root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = false, false, false, false
	root.Transparency = 1
	root.Size = Vector3.one * 0.1
	root.CFrame = CFrame.new(middle)
	root.Parent = parent
	Debris:AddItem(root, 4)
	active[root] = { own = mine, tier = tier }

	local unit = math.max(scale, 0.8) ^ 0.95 -- a touch under proportion, so a Titanic show still fits the screen
	local radius = unit * (2.7 + 0.3 * tier)
	local sand = hatch.at.Position - middle + Vector3.yAxis * 0.14
	local hold = 0.4 + 0.17 * tier -- before it fades

	local halo = newRing(root, main, 4, 0.3)
	local core: { Strip }?, dashes: { Strip }?, portal: Part?, aura: Part?, glow: Part?, pool: Part? = nil, nil, nil, nil, nil, nil
	local bands: { { Strip } }, waves: { { Strip } } = {}, {}
	local ribbons: { { Strip } } = {}
	local rays: { Strip } = {}
	local crystals: { { Strip } }, bolts: { { Strip } }, glints: { { Strip } } = {}, {}, {}
	if not calm then
		core = newRing(root, pale(accent, 0.75), 4, 0.5)
		if tier >= 2 then
			dashes = newRing(root, pale(main, 0.35), if lite then 6 else 10, 0.4)
		end
		if grand then
			aura = newDisc(root, "Aura", main:Lerp(look.dark, 0.35))
			portal = newDisc(root, "Portal", look.dark)
			-- Sets the creature off from the portal: light behind the dark Abyssal one, deep behind the bright ones.
			glow = newDisc(root, "Glow", if hatch.mutation == "Abyssal" then pale(main, 0.3) else main:Lerp(look.dark, 0.5))
			pool = newDisc(root, "Pool", main:Lerp(look.dark, 0.55)) -- stains the sand inside the first shockwave
		end
		if rainbow then
			for i = 1, if lite then 4 else 6 do
				bands[i] = newRing(root, hue((i - 1) / (if lite then 4.8 else 7.2)), 4, 0.35)
			end
		end
		for i = 1, if grand then (if lite then 2 else 4) else (if lite then 1 else 2) do
			waves[i] = newRing(root, tint(i, 4), 4, 0.2)
		end
		for i = 1, if grand then (if lite then 2 else 4) elseif tier >= 1 then 2 else 0 do
			local colour = tint(i, 4)
			ribbons[i] = {}
			for k, shade in { colour, colour, pale(colour, 0.7), pale(colour, 0.7) } do
				ribbons[i][k] = newStrip(root, shade, 10, if k > 2 then 0.5 else 0.3)
			end
		end
		local count = if lite then 8 + tier else 12 + 3 * tier
		for i = 1, count do
			rays[i] = newStrip(root, if i % 3 == 0 then pale(tint(i, count), 0.6) else tint(i, count), 1, 0.2)
		end
		if tier >= 1 then
			count = if lite then 2 + tier else 3 + 2 * tier
			for i = 1, count do -- a lit and a shaded half each
				local colour = tint(i, count)
				crystals[i] = {
					newStrip(root, colour, 1, 0.5), newStrip(root, colour, 1, 0.5),
					newStrip(root, pale(colour, 0.65), 1, 0.6), newStrip(root, pale(colour, 0.65), 1, 0.6),
				}
			end
		end
		if grand then
			for i = 1, if lite then 2 elseif tier >= 5 then 6 else 4 do
				bolts[i] = {}
				for k = 1, 5 do
					bolts[i][k] = newStrip(root, if k % 2 == 0 then pale(tint(i, 4), 0.8) else pale(tint(i, 4), 0.3), 1, 0.4)
				end
			end
		end
		for i = 1, if lite then 3 + tier else 5 + 2 * tier do
			glints[i] = {}
			for k = 1, 4 do
				glints[i][k] = newStrip(root, WHITE, 1, 0.7)
			end
		end
	end

	local function finish()
		root:Destroy()
		active[root] = nil
	end

	local function draw(seconds: number, centre: Vector3)
		if not root.Parent then
			return
		end
		local view = workspace.CurrentCamera.CFrame
		local gap = centre - view.Position
		if gap.Magnitude < 0.5 then
			return
		end
		local away = gap.Unit
		local up = view.RightVector:Cross(away)
		if up.Magnitude < 0.02 then
			return
		end
		up = up.Unit
		local right = away:Cross(up).Unit
		local charging = seconds < 0
		local s = math.max(0, seconds)
		local charge = smooth((seconds + CHARGE) / CHARGE)
		local fade = 1 - smooth((s - hold) / 0.45)
		local alpha = if charging then charge else fade
		if not charging and fade <= 0 then
			finish()
			return
		end
		local origin = centre - middle
		local back = origin + away * 2.1 * unit -- just behind the body
		if calm then
			ring(halo, back, right, up, radius, 0, 0, 0.12 * unit, 0.6 * alpha)
			return
		end

		-- Shrinks onto the egg while charging, snaps open at the burst, then breathes.
		local open = if charging then 1.75 - 1.15 * charge else 0.6 + 0.48 * ease(s / 0.2) - 0.08 * smooth((s - 0.2) / 0.3) + 0.015 * sin(s * 9)
		local r = radius * open
		local turn = seconds * 1.6
		ring(halo, back, right, up, r, 0, 0, unit * (0.14 + 0.28 * alpha), alpha)
		if core then
			ring(core, back, right, up, r, turn, if grand then 0.35 else 0, unit * 0.12, alpha)
		end
		if dashes then
			ring(dashes, back, right, up, r * 1.12, -turn * 1.3, 0.2, unit * 0.2, alpha * 0.95)
		end
		for i, band in bands do
			ring(band, back, right, up, r * (1.12 + 0.075 * i), 0, 0, r * 0.078, alpha * (if charging then charge else 1))
		end
		if portal and aura and glow and pool then
			local facing = CFrame.fromMatrix(middle + back + away * 0.3, away, up)
			local seen = if charging then charge * charge else fade
			disc(portal, facing, r, 0.94 * seen)
			disc(aura, facing + away * 0.2, r * (if rainbow then 1.64 else 1.26), 0.42 * seen)
			disc(glow, facing - away * 0.2, r * (0.8 + 0.03 * sin(seconds * 11)), 0.36 * seen)
			local wide = radius * (if charging then 0.4 * charge else 0.4 + (1.9 + 0.16 * tier) * ease(s / 0.85))
			disc(pool, CFrame.new(middle + sand - Vector3.yAxis * 0.02) * CFrame.Angles(0, 0, math.pi / 2), wide,
				if charging then 0.42 * charge else 0.42 * (1 - smooth((s - 0.25) / (0.35 + 0.1 * tier))))
		end

		-- Shockwaves over the sand.
		for i, wave in waves do
			local t = (s - (i - 1) * 0.11) / (0.75 + 0.1 * i)
			ring(wave, sand + Vector3.yAxis * 0.03 * i, Vector3.xAxis, Vector3.zAxis, radius * (0.4 + (1.9 + 0.16 * tier) * ease(t)), 0, 0,
				unit * (0.5 - 0.34 * math.clamp(t, 0, 1)), if t > 0 then 1 - smooth(t) else 0)
		end

		-- Ribbons of water whirling out of the portal: one end on its rim, the other flung wide. Thick in the
		-- middle and pointed at the ends.
		for i, ribbon in ribbons do
			local phase = TAU * i / #ribbons + 0.45 + (if charging then seconds * 7 else 2.1 * ease(s / 0.9) + 0.35 * s)
			local fling = if charging then 0.9 - 0.75 * charge else 0.15 + 0.4 * ease(s / 0.45)
			local wide = radius * (1.02 * open + fling * 0.6)
			local toward = phase + 1.75
			local from = back - away * 0.3 * unit + (right * cos(toward) + up * sin(toward)) * radius * fling
			local half, thick = 0.92, unit * (0.7 + 0.17 * tier)
			arc(ribbon[1], from, right, up, wide, phase, half, 0, thick, alpha * 0.94)
			arc(ribbon[2], from, right, up, wide, phase + half, half, thick, 0, alpha * 0.94)
			arc(ribbon[3], from, right, up, wide * 1.03, phase + 0.25, half - 0.25, 0, thick * 0.26, alpha)
			arc(ribbon[4], from, right, up, wide * 1.03, phase + half, half - 0.25, thick * 0.26, 0, alpha)
		end

		-- Rays: drawn in while charging, thrown out by the burst.
		local flight = math.clamp(s / (0.6 + 0.06 * tier), 0, 1)
		for i, ray in rays do
			local angle = TAU * i / #rays + 0.1 * sin(i * 34)
			local d = right * cos(angle) + up * sin(angle)
			local from = if charging then 2.5 - 1.6 * charge else 1.05 + (0.5 + 0.11 * tier + 0.3 * sin(i * 21)) * ease(flight)
			local long = if charging then 0.5 * (1 - charge) + 0.08 else (0.55 + 0.5 * (i % 3)) * (1 - flight)
			line(ray, back + d * from * radius, back + d * (from + long) * radius, unit * (if i % 3 == 0 then 0.42 else 0.2), 0,
				if charging then 0.8 * charge else 1 - flight * flight)
		end

		-- Crystals: fly out, slow down and hang in the water.
		for i, crystal in crystals do
			local angle = i * 2.39996 + 0.4
			local d = right * cos(angle) + up * sin(angle)
			local far = radius * (1.25 + 0.16 * (i % 4) + 0.3) * (0.45 + 0.55 * ease(s / 0.45)) + s * 0.5 * unit
			local size = unit * (0.75 + 0.3 * (i % 3)) * (1 + 0.08 * tier)
			local at = back + d * far
			local seen = if charging then 0 else math.min(1, s * 12) * fade
			local fat = size * 0.52
			line(crystal[1], at - d * size * 0.7, at, 0, fat, seen)
			line(crystal[2], at, at + d * size, fat, 0, seen)
			local lit = (up * cos(angle) - right * sin(angle)) * fat * 0.17
			line(crystal[3], at - d * size * 0.55, at + lit, 0, fat * 0.42, seen)
			line(crystal[4], at + lit, at + d * size * 0.85, fat * 0.42, 0, seen)
		end

		-- Lightning crackling off the rim.
		local beat = math.floor(seconds * 18)
		for i, bolt in bolts do
			local angle = TAU * i / #bolts + 0.4 + 0.5 * s
			local d = right * cos(angle) + up * sin(angle)
			local side = up * cos(angle) - right * sin(angle)
			local reach = if charging then 0.12 else 0.17 + 0.14 * ease(s / 0.25)
			local p = back + d * r * 1.1
			local seen = if charging then charge ^ 3 else (1 - smooth((s - 0.3 - 0.06 * tier) / 0.4)) * (if (beat + i) % 5 == 0 then 0.35 else 1)
			for k, piece in bolt do
				local q = back + (d * (1.1 * open + k * reach) + side * 0.13 * (sin(k * 12.1 + i * 9 + beat * 2.1) + (if k % 2 == 0 then 1 else -1))) * radius
				line(piece, p, q, unit * 0.24 * (1 - k * 0.14), unit * 0.24 * (0.86 - k * 0.14), seen)
				p = q
			end
		end

		for i, glint in glints do
			local angle = i * 2.39996 + 0.2 * s
			local at = back + (right * cos(angle) + up * sin(angle)) * radius * (0.8 + 0.2 * (i % 5) + 0.25 * s)
			local f = if charging then 0 else math.max(0, 1 - math.abs(s - 0.2 - 0.09 * (i % 9)) / 0.2)
			local tall = unit * f * 0.8
			for k, point in { up, -up, right * 0.65, right * -0.65 } do -- four points, widest in the middle
				line(glint[k], at, at + point * tall, tall * 0.34, 0, f)
			end
		end
	end
	return { draw = draw, lift = if calm or tier < 2 then 0 else radius * 0.86 }
end

return HatchSpectacle
