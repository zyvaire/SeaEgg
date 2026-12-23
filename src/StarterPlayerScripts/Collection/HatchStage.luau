--!strict
-- What the hatch shows of giants work with, shared by HatchExotic, which runs them, HatchRift and HatchVeil.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local FilmSet = require(script.Parent:WaitForChild("FilmSet"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local HatchSupernova = require(script.Parent:WaitForChild("HatchSupernova"))

export type Hatch = HatchSupernova.Hatch
export type Colours = { main: Color3, second: Color3, bright: Color3, dark: Color3 }
-- What both shows work with. Positions given to `pen` are from the spot on the sand, with the world's axes.
export type Stage = {
	hatch: Hatch, scale: number, studs: number, ground: Vector3, lite: boolean, calm: boolean, root: Part,
	pen: HatchLines.Painter, colours: Colours, random: Random,
	light: PointLight, pool: Part, back: Part,
	plan: ExoticRoute.Plan, ring: ExoticRoute.Path, -- where it will swim, in the world
	inside: (at: Vector3, room: number) -> Vector3, -- the nearest spot with that much room to the fence
	clear: (at: Vector3, room: number) -> Vector3, -- the same, brought out in front of the clam or the trainer
	past: (at: Vector3) -> number, -- how far a place is beyond the water of the reef; less than 0 inside it
	view: () -> Vector3,
	origin: CFrame, -- of the reef it is in
	solid: RaycastParams, -- rock and sea bed, for finding a clear view
}
export type Show = {
	length: number, hit: number,
	egg: (t: number) -> CFrame, -- the egg before it bursts
	draw: (t: number, since: number) -> (), -- light, before and after
	path: ExoticRoute.Path, along: (since: number) -> (number, number), -- the creature's way, how far along it is and its speed
	seen: (since: number) -> number, -- how much of it can be seen
	camera: (t: number, since: number, side: Vector3) -> (Vector3, Vector3, number?), -- from where, at what, and the field of view
	reveal: (since: number) -> number,
	keep: ((t: number, since: number) -> { FilmSet.Shot }?)?, -- what other creatures may not cover on its owner's screen
	still: Still?, -- its own show for Reduced Motion, with nothing that moves
	title: { number }?, -- from when to when, after the burst, its owner reads its name
}
export type Still = { length: number, hit: number, at: CFrame, draw: (t: number, since: number) -> () }

local Stage = {}
local Y = Vector3.yAxis

function Stage.smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
function Stage.out(t: number): number
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end

-- A sound of the show, heard from where it is.
function Stage.sound(stage: Stage, id: string, speed: number, volume: number, open: boolean?): AudioPlayer
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [60] = 0.8, [150] = 0.25, [260] = 0 })
	emitter.Parent = stage.root
	local low = Instance.new("AudioEqualizer") -- through the water, only the depth of it is heard; more of a voice
	low.LowGain, low.MidGain, low.HighGain = 4, if open then 0 else -4, if open then -9 else -18
	low.Parent = stage.root
	local player = Instance.new("AudioPlayer")
	player.Asset, player.PlaybackSpeed, player.Volume = id, speed, volume
	player.Parent = stage.root
	for from, to in { [player] = low, [low] = emitter } :: { [Instance]: Instance } do
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance = from, to
		wire.Parent = to
	end
	return player
end

-- Particles that leave the top of `base`. Off until they are given a rate.
function Stage.puffs(base: BasePart, picture: string, colour: Color3, glow: number): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Texture = picture
	new.Color = ColorSequence.new(colour)
	new.LightInfluence, new.LightEmission = 0, glow
	new.EmissionDirection = Enum.NormalId.Top
	new.Rate = 0
	new.Parent = base
	return new
end

-- A smooth way from `from`, leaving straight up, onto the ring at `join`. Before its start it is straight down.
function Stage.rising(from: Vector3, ring: ExoticRoute.Path, join: number, pull: number): (ExoticRoute.Path, number)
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

return Stage
