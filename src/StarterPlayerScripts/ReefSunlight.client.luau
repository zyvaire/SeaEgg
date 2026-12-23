--!strict
-- Cosmetic only, on this client: shafts of sunlight that come down through the surface. All lean the same way, as from one sun:
-- in each place one broad soft shaft and a few narrow ones of different lengths. They brighten and fade very slowly and fade out
-- before the camera swims through them. Phones and low graphics get the broad shafts only, over a shorter distance.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

type Spot = { x: number, z: number, wide: number, power: number, foot: number?, far: number?, colour: string? }
local SPOTS: { Spot } = {
	-- Home: between the plots and the cliffs, over the lane, and a pool of light on the Heartbloom
	{ x = -236, z = 356, wide = 58, power = 0.8, foot = 70, far = 620, colour = "gold" }, { x = -268, z = 182, wide = 48, power = 0.65, foot = 80, far = 620, colour = "gold" }, { x = -206, z = 292, wide = 34, power = 0.4, foot = 64, far = 620, colour = "gold" },
	{ x = -96, z = 128, wide = 22, power = 0.8 }, { x = 14, z = 236, wide = 30, power = 0.9 }, { x = 146, z = 176, wide = 24, power = 0.8 }, { x = -34, z = 392, wide = 26, power = 0.9 },
	{ x = 128, z = 402, wide = 30, power = 0.9 }, { x = -150, z = 452, wide = 24, power = 0.8 }, { x = 214, z = 268, wide = 34, power = 0.9 }, { x = 34, z = 74, wide = 20, power = 0.7 },
	-- The way out: beside the gate, through both sides of the arch, then the clearing behind it
	{ x = -48, z = 552, wide = 22, power = 1.1 }, { x = 30, z = 586, wide = 16, power = 1.1 }, { x = -22, z = 648, wide = 24, power = 1.3 }, { x = 22, z = 704, wide = 26, power = 1 }, { x = -10, z = 752, wide = 34, power = 1.1, colour = "gold" },
	-- The nests: gold, amber, moonlight
	{ x = -66, z = 730, wide = 32, power = 1.3, colour = "gold" }, { x = 84, z = 702, wide = 22, power = 0.7 }, { x = 80, z = 804, wide = 34, power = 1.2, colour = "moon" }, { x = -34, z = 826, wide = 30, power = 0.8 },
}
local LEAN = Vector3.new(-0.3, -1, 0.13) -- studs sideways for each stud down
local REACH, REACH_FEW = 340, 190
local CLEAR = NumberRange.new(24, 66) -- gone closer than this, all there from here on
local RATE, RATE_FEW = 0.1, 0.4 -- seconds between steps

local surface = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water"):WaitForChild("Surface") :: BasePart
local rng = Random.new(1526)
local key = NumberSequenceKeypoint.new
-- Strongest a little under the surface, then thinner and thinner. No end can be seen.
local BROAD = NumberSequence.new({ key(0, 1), key(0.08, 0.86), key(0.24, 0.74), key(0.55, 0.85), key(0.82, 0.95), key(1, 1) })
local NARROW = NumberSequence.new({ key(0, 1), key(0.1, 0.84), key(0.34, 0.77), key(0.68, 0.9), key(1, 1) })
local rgb = Color3.fromRGB
local COLOURS = {
	sea = ColorSequence.new(rgb(220, 255, 246), rgb(84, 206, 232)),
	gold = ColorSequence.new(rgb(255, 240, 186), rgb(150, 222, 206)),
	moon = ColorSequence.new(rgb(206, 226, 255), rgb(132, 140, 255)),
}

local TOP = surface.Position.Y - 3
local function attach(at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name = "SunRay"
	a.Position = surface.CFrame:PointToObjectSpace(at)
	a.Parent = surface
	return a
end

type Ray = { beam: Beam, top: Attachment, foot: Attachment, a: Vector3, b: Vector3, power: number, seed: number, broad: boolean }
local function newRay(spot: Spot, x: number, z: number, foot: number, wide: number, broad: boolean): Ray
	-- (x, z) is where the shaft would touch the sand.
	local ground = Vector3.new(x, 60, z)
	local from, to = ground - LEAN * (TOP - 60), ground - LEAN * (foot - 60)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = attach(from), attach(to)
	beam.Width0, beam.Width1 = wide * rng:NextNumber(0.55, 0.8), wide * rng:NextNumber(1.1, 1.5)
	beam.FaceCamera, beam.Segments, beam.Enabled = true, 10, false -- the fade needs the segments
	-- The middle of a soft mask, so a shaft has no hard edges.
	beam.Texture, beam.TextureMode = "rbxasset://textures/shadowblurmask.png", Enum.TextureMode.Stretch
	beam.TextureLength, beam.TextureSpeed = 0.02, 0
	beam:SetTextureOffset(0.5)
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Color = COLOURS[(spot.colour or "sea") :: any]
	beam.Transparency = if broad then BROAD else NARROW
	beam.Parent = surface
	return {
		beam = beam, top = beam.Attachment0 :: Attachment, foot = beam.Attachment1 :: Attachment,
		a = (beam.Attachment0 :: Attachment).Position, b = (beam.Attachment1 :: Attachment).Position,
		power = spot.power * (if broad then 1 else rng:NextNumber(0.6, 1)), seed = rng:NextNumber(0, 40), broad = broad,
	}
end

local groups: { { spot: Spot, a: Vector3, b: Vector3, rays: { Ray } } } = {}
for _, spot in SPOTS do
	local foot = spot.foot or 62
	local rays = { newRay(spot, spot.x, spot.z, foot, spot.wide, true) }
	for _ = 1, rng:NextInteger(2, 3) do
		local off = spot.wide * 0.7
		table.insert(rays, newRay(spot, spot.x + rng:NextNumber(-off, off), spot.z + rng:NextNumber(-off, off), foot + rng:NextNumber(0, 52), spot.wide * rng:NextNumber(0.3, 0.6), false))
	end
	local ground = Vector3.new(spot.x, 60, spot.z)
	table.insert(groups, { spot = spot, a = ground - LEAN * (TOP - 60), b = ground, rays = rays })
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local clock = 0
while true do
	local level = settings.SavedQualityLevel.Value
	local few = UserInputService.TouchEnabled or (level > 0 and level <= 3)
	local still = GuiService.ReducedMotionEnabled
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, g in groups do
		-- How near the camera comes to the middle line of this shaft.
		local line = g.b - g.a
		local t = math.clamp((eye - g.a):Dot(line) / line:Dot(line), 0, 1)
		local away = (eye - g.a - line * t).Magnitude
		local reach = g.spot.far or (if few then REACH_FEW else REACH)
		local seen = smooth((away - CLEAR.Min) / (CLEAR.Max - CLEAR.Min)) * smooth((reach - away) / (reach * 0.3))
		for i, r in g.rays do
			local much = if few and not r.broad then 0 else seen * r.power * (0.8 + 0.2 * math.sin(clock * 0.23 + r.seed) + 0.12 * math.sin(clock * 0.61 + r.seed * 2))
			local on = much > 0.03
			if r.beam.Enabled ~= on then
				r.beam.Enabled = on
			end
			if on then
				r.beam.Brightness = much * 2.6
				-- The foot wanders a few studs over a minute, the top hardly at all.
				local drift = Vector3.new(math.sin(clock * 0.09 + r.seed), 0, math.cos(clock * 0.07 + r.seed * 1.3))
				r.top.Position, r.foot.Position = r.a + drift * 1.5, r.b + drift * 5
			end
		end
	end
	local waited = task.wait(if few then RATE_FEW else RATE)
	if not still then
		clock += waited
	end
end
