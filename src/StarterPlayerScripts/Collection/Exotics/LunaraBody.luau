--!strict
-- The eight body sections and how they swim. The stroke itself is ChatGPT's LunaraPose; this adds what it leaves to us:
-- slower strokes for bigger bodies, turning with a lean, a lazy tail, and now and then a great spreading of the wings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("LunaraConfig"))
local Pose = require(shared:WaitForChild("LunaraPose"))

local Body = {}
local HALF = CFrame.Angles(0, math.pi, 0)
local NAMES = { "Body", "LWing", "LTip", "RWing", "RTip", "Tail1", "Tail2", "Tail3" }

export type Rig = {
	width: number, scale: number,
	parts: { BasePart }, rests: { CFrame }, names: { string },
	skins: { SurfaceAppearance },
	frames: { [string]: CFrame },
	middle: CFrame, -- where the aura circles: the body without the pitch of a flare
}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Body.part(template: Instance, name: string, scale: number, skin: SurfaceAppearance?, folder: Instance): (BasePart, SurfaceAppearance?)
	local part = (template:WaitForChild(name) :: BasePart):Clone()
	part.Size *= scale
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	local own = skin and skin:Clone()
	if own then
		own.Parent = part
	end
	part.Parent = folder
	return part, own
end

-- Colours, glow and shine of a look, made by tools/PlaceLunara.luau.
function Body.skin(template: Instance, look: string): SurfaceAppearance?
	return template:WaitForChild("Skins"):FindFirstChild(look) :: SurfaceAppearance?
end

function Body.rest(name: string, scale: number): CFrame
	return CFrame.new(Config.Rest[name] * scale) * HALF
end

-- `lighter` has the same eight sections with fewer triangles. The skins are always the template's.
function Body.new(template: Instance, look: string, width: number, folder: Instance, lighter: Instance?): Rig
	local scale = width / Config.Mesh
	local skin = Body.skin(template, look)
	local rig: Rig = { width = width, scale = scale, parts = {}, rests = {}, names = NAMES, skins = {}, frames = {}, middle = CFrame.identity }
	for i, name in NAMES do
		local part, own = Body.part(lighter or template, name, scale, skin, folder)
		part.CastShadow = not name:find("Tip")
		rig.parts[i], rig.rests[i] = part, Body.rest(name, scale)
		if own then
			table.insert(rig.skins, own)
		end
	end
	return rig
end

-- When the flare of this moment began, in seconds, and which one it is. Every client works out the same times.
local Motion = Config.Motion
local function startOf(k: number): number
	return k * Motion.Every + Random.new(k % 100000):NextNumber() * Motion.Jitter
end
local lastK, lastStart = -1, 0
function Body.sinceFlare(t: number): (number, number)
	local k = t // Motion.Every
	if k ~= lastK then
		lastK, lastStart = k, startOf(k)
	end
	if t >= lastStart then
		return t - lastStart, k
	end
	return t - startOf(k - 1), k - 1
end

local function lift(frames: { [string]: CFrame }, scale: number, wing: number, tip: number, twist: number)
	for _, side in { "L", "R" } do
		local sign = if side == "L" then -1 else 1
		local shoulder = frames[side .. "Wing"]
		local wrist = shoulder:ToObjectSpace(frames[side .. "Tip"])
		shoulder *= CFrame.Angles(twist * 0.5, 0, sign * wing)
		local hand = wrist * CFrame.Angles(twist, 0, sign * tip)
		-- Bending up, a tip turns about its belly and not its back, or a gap opens underneath the joint.
		local bend = math.max(0, sign * math.asin(math.clamp(hand.RightVector.Y, -1, 1)))
		hand = shoulder * CFrame.new(-sign * scale * (0.05 + 2.2 * math.sin(bend)), -2.2 * scale * (1 - math.cos(bend)), 0) * hand
		frames[side .. "Wing"], frames[side .. "Tip"] = shoulder, hand
		local at = Config.WakeAt
		frames[if side == "L" then "LeftWake" else "RightWake"] = hand * CFrame.new(at.X * sign * scale, at.Y * scale, at.Z * scale)
	end
end

-- `root` faces -Z at the resting height. `turning` is radians a second, for the lean. `flare` is the seconds since a flare
-- began, for a reveal that has its own. Returns how open the wings are, 0 to 1.
function Body.pose(rig: Rig, root: CFrame, t: number, turning: number, calm: boolean, flare: number?): number
	local frames, scale = rig.frames, rig.scale
	if calm then
		Pose.sample(root, rig.width, 0, 0, frames)
		rig.middle = root * HALF
		return 0
	end
	local pace = math.sqrt(1 / scale) -- a 90 stud creature takes 7 seconds for a stroke, a 30 stud one 4
	local beat = t * pace * math.pi / 2
	local since = flare or Body.sinceFlare(t) * (0.45 + 0.55 * pace)
	local gather = smooth(0, 1.3, since) * smooth(2.3, 1.3, since)
	local open = smooth(1.4, 2.5, since) * smooth(6.2, 4, since)
	local lean = math.clamp(turning * 1.4, -0.4, 0.4)
	local nose = 0.035 * math.sin(beat - 1.1) + 0.13 * open - 0.07 * gather
	rig.middle = root * CFrame.new(0, 0.12 * scale * math.sin(beat), 0) * CFrame.Angles(0, 0, lean * 0.35) * HALF
	Pose.sample(root * CFrame.new(0, 1.1 * scale * open, 0) * CFrame.Angles(nose, 0, lean), rig.width, t * pace, 1 - 0.7 * open - 0.4 * gather, frames)
	-- Gathering folds the wings up and in. Opening lays the curled tips out flat, so the span grows.
	lift(frames, scale, 0.13 * gather - 0.07 * open, 0.12 * gather - 0.34 * open, 0.045 * math.cos(beat - 0.5))
	local joint = frames.Body
	local before = frames.Body
	for i = 1, 3 do
		local name = "Tail" .. i
		local own = before:ToObjectSpace(frames[name])
		before = frames[name]
		joint = joint * own * CFrame.Angles(0.07 * math.sin(beat - 0.7 - i * 0.9) - 0.05 * open, turning * 0.35, 0)
		frames[name] = joint
	end
	return open
end

return Body
