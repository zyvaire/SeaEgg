--!strict
-- Cosmetic only, on this client: bundles of thin sun rays under the surface, from Art/Habitats-03/Sunshafts.client.luau.
-- They take the place of the wide shafts that used to be placed parts, so there is only one set. Beams the camera is far
-- from are off. Phones and low graphics get one ray of each bundle, close by.
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

-- x, z of each bundle: beside the lane at home, then along the route.
local SPOTS = {
	{ -116, 95 }, { 102, 200 }, { -84, 310 }, { 86, 437 }, { -54, 502 }, { 32, 574 }, { -35, 629 }, { 59, 679 }, { -67, 716 }, { 72, 797 },
	{ 128, 62 }, { -30, 164 }, { -150, 226 }, { 148, 322 }, { 26, 372 }, { -142, 424 }, { -18, 772 }, { 112, 724 },
}
-- Wide fans of light high ahead: two over home, one over the deep end. From, where to, and the z from which the camera sees it.
local FANS = {
	{ from = Vector3.new(-10, 182, 330), to = 236, wide = 190, seen = NumberRange.new(-60, 176) },
	{ from = Vector3.new(12, 182, 610), to = 530, wide = 200, seen = NumberRange.new(176, 440) },
	{ from = Vector3.new(10, 182, 900), to = 820, wide = 170, seen = NumberRange.new(500, 800) },
}
local REACH, REACH_FEW, CLEAR = 230, 110, 62 -- studs. Closer than CLEAR a ray would fill the view
local CHECK = 0.35 -- seconds

local surface = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water"):WaitForChild("Surface") :: BasePart
local rng = Random.new(1526)
local key = NumberSequenceKeypoint.new
local FADE = NumberSequence.new({ key(0, 1), key(0.12, 0.62), key(0.47, 0.76), key(0.82, 0.92), key(1, 1) })
local SOFT = NumberSequence.new({ key(0, 1), key(0.1, 0.86), key(0.32, 0.62), key(0.62, 0.8), key(1, 1) })
local COLOUR = ColorSequence.new(Color3.fromRGB(255, 251, 204), Color3.fromRGB(127, 246, 255))
local GOLD = ColorSequence.new(Color3.fromRGB(255, 232, 150), Color3.fromRGB(196, 240, 214))

local function point(x: number, y: number, z: number): Attachment
	local a = Instance.new("Attachment")
	a.Name = "SunRay"
	a.Position = surface.CFrame:PointToObjectSpace(Vector3.new(x, y, z))
	a.Parent = surface
	return a
end

local function ray(from: Attachment, to: Attachment, wide: number, spread: number): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = from, to
	beam.Width0, beam.Width1 = wide, wide * spread
	beam.FaceCamera, beam.Segments, beam.Enabled = true, 10, false -- the fade needs the segments
	-- The middle of a soft mask, so a ray has no hard edges.
	beam.Texture, beam.TextureMode = "rbxasset://textures/shadowblurmask.png", Enum.TextureMode.Stretch
	beam.TextureLength, beam.TextureSpeed = 0.02, 0
	beam:SetTextureOffset(0.5)
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 2.2
	beam.Color, beam.Transparency = COLOUR, FADE
	beam.Parent = surface
	return beam
end

local groups: { { at: Vector3, rays: { Beam } } } = {}
for _, p in SPOTS do
	local rays = {}
	for i = 1, 4 do
		local x, z = p[1] + rng:NextNumber(-13, 13), p[2] + rng:NextNumber(-12, 12)
		local beam = ray(point(x + 19, surface.Position.Y - 2, z - 10), point(x - 12, 60 + rng:NextNumber(0, 14), z + 4), rng:NextNumber(3, 8), 3.4)
		beam.Brightness = 1.1
		rays[i] = beam
	end
	table.insert(groups, { at = Vector3.new(p[1], 80, p[2]), rays = rays })
end

local fans: { { seen: NumberRange, rays: { Beam } } } = {}
for _, f in FANS do
	local rays = {}
	for i = 1, 11 do
		local across = (i - 6) / 5 + rng:NextNumber(-0.06, 0.06)
		local beam = ray(point(f.from.X + across * 130, f.from.Y, f.from.Z), point(f.from.X + across * f.wide, 62 + rng:NextNumber(0, 40), f.to), rng:NextNumber(4, 15), 3.6)
		beam.Color, beam.Transparency = GOLD, SOFT
		rays[i] = beam
	end
	table.insert(fans, { seen = f.seen, rays = rays })
end

while true do
	local level = settings.SavedQualityLevel.Value
	local few = UserInputService.TouchEnabled or (level > 0 and level <= 3)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, group in groups do
		local away = (eye - group.at).Magnitude
		local near = away > CLEAR and away < (if few then REACH_FEW else REACH)
		for i, beam in group.rays do
			beam.Enabled = near and (i == 1 or not few)
		end
	end
	for _, fan in fans do
		local seen = eye.Z > fan.seen.Min and eye.Z < fan.seen.Max
		for i, beam in fan.rays do
			beam.Enabled = seen and (not few or i % 2 == 0)
		end
	end
	task.wait(CHECK)
end
