--!strict
-- Riftfang's hatch, a volcano under the sea bed. The egg beats like a heart, orange cracks run up its shell and out across the
-- sand, black rock lifts and the water is drawn in. For a moment everything holds its breath. Then it bursts: magma and steam,
-- one round wave along the sand, and Riftfang up out of the rift, face to face with its owner for one great roar before it
-- swims away. RiftFlight says where it moves and where the camera stands; HatchExotic runs the show, with the shell, the
-- clean-up and the camera's way home.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("RiftfangConfig"))
local EggConfig = require(shared:WaitForChild("EggConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local HatchStage = require(script.Parent:WaitForChild("HatchStage"))
local RiftFlight = require(script.Parent:WaitForChild("RiftFlight"))

type Rock = { part: BasePart, a: number, r: number, after: number, size: number, high: number, spin: Vector3, force: number }

local HatchRift = {}
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local TAU = 2 * math.pi
local HIT = 3.4
local LOUD = Config.Hatch.Loud
local HUSH = 0.36 -- how long it holds its breath before it bursts
local TICKS = { 0.7, 1.35, 1.9, 2.35, 2.7 } -- when the shell is heard to crack
local WATER = Color3.fromRGB(196, 238, 255)
local smooth, out = HatchStage.smooth, HatchStage.out
local sin, cos, exp = math.sin, math.cos, math.exp

-- A crack up the shell: heights 0 to 1 and turns, on the surface its artist gave it.
local function onShell(u: number, a: number, size: number): Vector3
	local c = cos(math.pi * u)
	local r = 1.03 * sin(math.pi * u) * (1 + 0.17 * c) * size
	return Vector3.new(cos(a) * r, 1.25 * (1 - c) * size, sin(a) * r)
end

-- Two beats close together and a rest, quicker and quicker: 0 to 1.
local function heart(t: number): number
	local p = (0.8 * t + 0.3 * t * t) % 1
	return math.min(1, exp(-p * 7) + 0.7 * (if p > 0.3 then exp(-(p - 0.3) * 8) else 0))
end

local function sound(stage: HatchStage.Stage, id: string, speed: number, volume: number, open: boolean?): AudioPlayer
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

local function puffs(base: BasePart, picture: string, colour: Color3, glow: number): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Texture = picture
	new.Color = ColorSequence.new(colour)
	new.LightInfluence, new.LightEmission = 0, glow
	new.EmissionDirection = Enum.NormalId.Top
	new.Rate = 0
	new.Parent = base
	return new
end

function HatchRift.new(stage: HatchStage.Stage): HatchStage.Show
	local pen, colours, scale, studs, random, lite = stage.pen, stage.colours, stage.scale, stage.studs, stage.random, stage.lite
	-- A pale glow lights the sand far more than a red one does, so the paler it is the dimmer it burns.
	local dim = 1 - 0.7 * math.min(colours.main.R, colours.main.G, colours.main.B)
	local ground = stage.ground
	local shell = EggConfig.EggScale * scale
	local flight = RiftFlight.new(stage, HIT, shell)
	local mouth = flight.mouth
	local shift = mouth - ground
	local turn = stage.hatch.at.Rotation
	local rift = 2.5 * scale + studs * 0.07 -- how far the cracks reach across the sand
	local wave = math.clamp(-stage.past(mouth) - 1, 6, studs * 0.62) -- the round wave stays in its owner's reef
	local tall = 8 + studs * 0.42

	-- What magma looks like as it cools, from 0, nearly dark, to 10, white hot.
	local heat: { Color3 } = {}
	local ash = colours.main:Lerp(Color3.fromRGB(60, 4, 2), 0.7)
	for i = 0, 10 do
		heat[i] = if i < 4 then ash:Lerp(colours.main, i / 4) elseif i < 8 then colours.main:Lerp(colours.second, (i - 4) / 4) else colours.second:Lerp(colours.bright, (i - 7) / 3)
	end
	local function hot(k: number): Color3
		return heat[math.clamp(math.round(k * 10), 0, 10)]
	end

	local shellCracks: { { Vector3 } } = {}
	for i = 1, if lite then 5 else 8 do
		local a = i / (if lite then 5 else 8) * TAU
		local line = {}
		for k = 0, 6 do
			line[k + 1] = onShell(0.1 + k * 0.105, a + random:NextNumber(-0.2, 0.2), shell)
		end
		shellCracks[i] = line
	end
	local sandCracks: { { Vector3 } } = {}
	for i = 1, if lite then 6 else 9 do
		local a, far = i / (if lite then 6 else 9) * TAU + random:NextNumber(-0.25, 0.25), rift * random:NextNumber(0.7, 1.15)
		local line = {}
		for k = 0, 4 do
			local bent = a + (if k == 0 then 0 else random:NextNumber(-0.22, 0.22))
			line[k + 1] = Vector3.new(cos(bent), 0, sin(bent)) * far * k / 4 + Y * 0.14
		end
		sandCracks[i] = line
	end
	local rocks: { Rock } = {}
	for i = 1, if lite then 9 else 20 do
		local size = random:NextNumber(0.35, 1) * (0.5 + 0.35 * scale)
		local part = HatchLines.part(stage.root, "Basalt", Enum.PartType.Block, Color3.fromRGB(22, 20, 26), Enum.Material.Basalt)
		part.Size = Vector3.new(random:NextNumber(0.6, 1.3), random:NextNumber(0.35, 0.8), random:NextNumber(0.7, 1.4)) * size
		rocks[i] = {
			part = part, a = i * 2.4, r = rift * random:NextNumber(0.45, 0.95), after = 1.1 + 1.4 * i / 20, size = size, force = random:NextNumber(0.6, 1.2),
			high = random:NextNumber(1.2, 5) * (0.6 + 0.4 * scale) + studs * 0.03, spin = random:NextUnitVector() * random:NextNumber(0.8, 2.4),
		}
	end
	-- The water itself, pushed out in one round swell.
	local swell = HatchLines.part(stage.root, "Swell", Enum.PartType.Ball, colours.second:Lerp(WATER, 0.35), Enum.Material.ForceField)

	-- Bubbles seep from the cracks, then steam and embers burst from the rift.
	local vent = HatchLines.part(stage.root, "Vent", Enum.PartType.Block, colours.main)
	vent.Size = Vector3.new(rift * 1.4, 0.3, rift * 1.4)
	vent.CFrame = CFrame.new(ground + Y * 0.3)
	local bubbles = puffs(vent, Config.Pictures.Bubble, colours.bright, 0.3)
	bubbles.Lifetime = NumberRange.new(1.1, 2.4)
	bubbles.Speed = NumberRange.new(5, 12)
	bubbles.SpreadAngle = Vector2.new(14, 14)
	bubbles.Drag = 0.6
	bubbles.Acceleration = Y * 5
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2, 0.1), NumberSequenceKeypoint.new(1, 0.6 * scale, 0.3 * scale) })
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 1) })
	local steam = puffs(vent, Config.Pictures.Steam, Color3.fromRGB(226, 232, 240), 0.1)
	steam.Lifetime = NumberRange.new(1.2, 2.3)
	steam.Speed = NumberRange.new(2, 6)
	steam.SpreadAngle = Vector2.new(30, 30)
	steam.Drag = 1.6
	steam.RotSpeed = NumberRange.new(-50, 50)
	steam.Rotation = NumberRange.new(0, 360)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 + scale * 0.6), NumberSequenceKeypoint.new(1, 3 + scale * 1.6, 1) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.72), NumberSequenceKeypoint.new(1, 1) })
	local embers = puffs(vent, Config.Pictures.Ember, colours.second, 0.5)
	embers.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, colours.bright), ColorSequenceKeypoint.new(0.25, colours.second), ColorSequenceKeypoint.new(0.6, colours.main), ColorSequenceKeypoint.new(1, ash) })
	embers.Lifetime = NumberRange.new(1.2, 3.2)
	embers.Speed = NumberRange.new(3, 9)
	embers.SpreadAngle = Vector2.new(46, 46)
	embers.Drag = 1.7
	embers.Acceleration = Vector3.new(0, -2, 0)
	embers.Orientation = Enum.ParticleOrientation.VelocityParallel
	embers.Squash = NumberSequence.new(Config.EmberDraw, 0)
	embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05 + 0.03 * scale, 0.03), NumberSequenceKeypoint.new(1, 0) })

	local rumble = sound(stage, Config.Hatch.Rumble, 0.6, 0)
	rumble.Looping = true
	local boom, rush = sound(stage, Config.Hatch.Boom, 0.8, 0), sound(stage, Config.Hatch.Wave, 0.9, 0)
	local roars: { AudioPlayer } = {}
	for i, voice in Config.Hatch.Roar do
		roars[i] = sound(stage, voice.id, voice.speed * (1.1 - studs * 0.002), voice.volume, true) -- a bigger one is deeper
	end
	local burst, roared, ticked = false, false, 0
	local function voices(since: number, loudness: number)
		if since >= Config.Roar.From and not roared then
			roared = true
			for _, roar in roars do
				roar:Play()
			end
		end
		if roared then -- it dies away before the show ends, and is never cut off
			for i, voice in Config.Hatch.Roar do
				roars[i].Volume = LOUD * voice.volume * loudness * (1 - smooth((since - 2.4) / 1.1))
			end
		end
	end

	-- Both recordings run on evenly for twelve seconds; this gives them a blow and an end.
	local function blast(since: number, loudness: number)
		if not burst then
			burst = true
			rush.TimePosition = 3.8 -- it takes that long to swell
			boom:Play()
			rush:Play()
		end
		boom.Volume = LOUD * loudness * 1.3 * exp(-since / 1.1) * (1 - smooth((since - 2.6) / 0.8))
		rush.Volume = LOUD * loudness * 2.4 * smooth(since / 0.15) * (1 - smooth((since - 0.7) / 1.2))
	end

	local function pace(since: number): number
		return math.max(1, studs * (0.9 * (1 - smooth(since / 1.1)) + 0.36 * smooth((since - flight.leave) / 1)))
	end
	local function seat(t: number): CFrame
		local hold = smooth((t - HIT + HUSH) / 0.12)
		local move = smooth((t - 1) / 1.7)
		local shake = (0.015 + 0.16 * smooth(t / HIT) ^ 2) * (1 - hold)
		local jolt = heart(t) * (1 - hold) -- it knocks from inside
		return CFrame.new(shift * move + Y * (0.22 * shell * jolt * smooth(t / 1.2) + (0.4 + studs * 0.02) * smooth((t - 2.3) / 1) - 0.12 * shell * hold))
			* CFrame.Angles(sin(t * 37) * shake, sin(t * 23) * shake * 0.5, cos(t * 31) * shake)
	end

	local function cracksInSand(move: Vector3, t: number, width: number, warm: number, seen: number, whole: boolean?)
		for i, line in sandCracks do
			local grown = if whole then 4 else smooth((t - 0.8 - i * 0.07) / 1.7) * 4
			for k = 1, 4 do
				local part = math.clamp(grown - k + 1, 0, 1)
				if part > 0 then
					local p, q = move + line[k], move + line[k]:Lerp(line[k + 1], part)
					local a, b = width * (1.15 - k * 0.22), width * (0.93 - k * 0.22)
					pen.line(p, q, a * 3, b * 3, hot(warm * 0.45), 0.85 * seen)
					pen.line(p, q, a * 1.5, b * 1.5, hot(warm * 0.75), 0.85 * seen, 0.1)
					pen.line(p, q, a * 0.5, b * 0.5, hot(warm), 0.9 * seen, 0.2)
				end
			end
		end
	end
	local function cracksInShell(frame: CFrame, t: number, build: number, beat: number, whole: boolean?)
		for i, line in shellCracks do
			local grown = if whole then 6 else smooth((t - 0.35 - (i * 0.618 % 1) * 1) / 1.5) * 6
			local width = 0.05 * shell * (0.6 + 1.2 * build) * (0.8 + 0.5 * beat)
			for k = 1, 6 do
				local part = math.clamp(grown - k + 1, 0, 1)
				if part > 0 then
					local p, q = frame * line[k], frame * line[k]:Lerp(line[k + 1], part)
					pen.line(p, q, width * 3, width * 3, colours.main, (0.4 + 0.45 * beat) * math.min(1, build * 2 + 0.3), 0.1)
					pen.line(p, q, width, width, hot(0.6 + 0.4 * math.max(beat, build ^ 2)), math.min(1, build * 2 + 0.4), 0.2)
				end
			end
		end
	end

	return {
		length = HIT + flight.finish + 0.3, hit = HIT,
		path = function(s)
			local at, turned = flight.pose(s)
			return at, turned / pace(s)
		end,
		along = function(since)
			return since, pace(since)
		end,
		egg = seat,
		draw = function(t, since)
			local move = shift * smooth((t - 1) / 1.7)
			local build = smooth((t - 0.6) / 2.4)
			local hold = if since < 0 then smooth((since + HUSH) / 0.12) else 0
			local cool = 1 - smooth((since - 0.7) / 2.4) -- the magma sinks back and goes dark
			local beat = if since < 0 then heart(t) * (1 - hold) else 0.75 + 0.25 * sin(t * 13)
			local width = (0.14 + 0.1 * scale + studs * 0.004) * (0.35 + 0.65 * build) * (1 + 0.25 * beat + 0.8 * out(since / 0.3)) * (1 - 0.45 * hold)

			-- Magma under the sand, and the rift that lets it out.
			HatchLines.disc(stage.pool, ground + move + Y * 0.06, Y, rift * 0.8 * build, 0.92 * smooth((t - 0.8) / 0.7) * cool)
			HatchLines.disc(stage.back, ground + move + Y * 0.1, Y, rift * (0.12 + 0.36 * build + 0.07 * beat + 0.22 * out(since / 0.4)) * (1 - 0.4 * hold), 0.9 * smooth((t - 1.3) / 1.6) * cool)
			stage.back.Color = if since < 0 then hot(0.35 + 0.3 * build + 0.2 * beat) else hot(0.95 - 0.8 * smooth(since / 2.4))
			cracksInSand(move, t, width, if since < 0 then 0.65 + 0.35 * math.max(beat, build ^ 3) else 1 - 0.85 * smooth((since - 0.2) / 2.2), cool)

			if since < 0 then
				local frame = seat(t) * turn
				cracksInShell(frame, t, build, beat)
				-- Light leaks out of the cracks, in thin shafts that come and go with its heart.
				local leak = smooth((t - 1.6) / 1.2) * (0.3 + 0.7 * beat) * (1 - hold)
				for i, line in shellCracks do
					local from = line[3 + i % 3]
					local way = ((from - Y * 1.25 * shell) * Vector3.new(1, 0.5, 1)).Unit
					pen.line(frame * from, frame * (from + way * shell * (1.2 + 1.6 * (i * 0.618 % 1)) * (0.6 + 0.4 * beat)), 0.1 * shell, 0.42 * shell, hot(0.85), 0.3 * leak, -0.1)
				end
				-- The sea is drawn in: threads of water spiral down to the egg, faster and faster.
				local press = smooth((t - 1) / 1.8) * (1 - hold)
				local far = 2.2 * shell + rift * 2.2
				for i = 1, if lite then 7 else 16 do
					local k = (0.3 * t + 0.09 * t * t + i * 0.618) % 1
					local high = (0.25 + 1.5 * (i * 0.382 % 1)) * shell
					local function at(u: number): Vector3
						u = math.clamp(u, 0, 1)
						local a, r = i * 2.4 + 1.9 * u, far * (1 - u) ^ 1.3 + 1.1 * shell
						return move + Vector3.new(cos(a) * r, high + 1.2 * shell * (1 - u) * (i % 3 - 0.6), sin(a) * r)
					end
					local seen = sin(k * math.pi) * press
					local thick = 0.03 + 0.016 * scale
					local a, b, c = at(k), at(k - 0.05), at(k - 0.1)
					pen.line(a, b, thick * 1.6, thick * 1.2, WATER, 0.5 * seen)
					pen.line(b, c, thick * 1.2, 0.02, WATER, 0.25 * seen)
				end
			else
				local glow = 1 - smooth((since - 0.2) / 0.95)
				-- Magma bursts up round the rift and falls back, white hot at the foot and red where it cools.
				local height = tall * out(since / 0.4) * (1 - 0.55 * smooth((since - 0.35) / 0.9))
				for i = 1, if lite then 6 else 11 do
					local a = i * 2.4
					local way = Vector3.new(cos(a), 0, sin(a))
					local own = height * (0.5 + 0.5 * (i * 0.618 % 1))
					local function at(u: number): Vector3
						return shift + way * (rift * (0.42 + 0.06 * (i % 3)) + own * 0.42 * u * u) + Y * own * (u - 0.22 * u * u)
					end
					for k = 1, 3 do
						local u, v = (k - 1) / 3, k / 3
						local wide = rift * 0.34
						local warm = 1 - 0.7 * smooth(since / 0.9)
						pen.line(at(u), at(v), wide * (1 - 0.8 * u), wide * (1 - 0.8 * v), hot(warm * (0.55 - 0.3 * u)), 0.62 * glow * (1 - 0.6 * u), -0.6)
						pen.line(at(u), at(v), wide * 0.4 * (1 - u), wide * 0.4 * (1 - v), hot(warm * (1 - 0.35 * u)), 0.9 * glow * (1 - 0.7 * u), -0.5)
					end
				end
				for i = 1, if lite then 9 else 20 do
					local a, k = i * 2.4 + 0.5, 0.65 + 0.35 * sin(i * 7)
					local way = Vector3.new(cos(a), 0, sin(a))
					local function at(s: number): Vector3 -- the water stops them, then they sink
						return shift + way * (rift * 0.4 + wave * 0.75 * k * out(s / 1.6)) + Y * studs * math.max(0, 0.42 * k * (1 - exp(-2.6 * s)) - 0.14 * s * s)
					end
					local seen = 1 - smooth((since - 0.9) / 0.9)
					local warm = 1 - 0.85 * smooth(since / 1.3)
					pen.line(at(since), at(math.max(0, since - 0.14)), 0.5 + studs * 0.012, 0.15, hot(warm * 0.5), 0.9 * seen)
					pen.line(at(since), at(math.max(0, since - 0.09)), 0.25 + studs * 0.005, 0.05, hot(warm), seen, 0.1)
				end
				-- One round wave along the sand: a bright edge, and pressed water behind it.
				local go = out(since / 1.25)
				local fade = 1 - smooth((since - 0.35) / 1)
				local r = 2 + (wave - 2) * go
				pen.ring(shift + Y * (0.6 + studs * 0.015), X, Z, r, 0, 0, 0.5 + studs * 0.04 * (1 - go), hot(0.75 - 0.4 * go), 0.9 * fade, 8)
				pen.ring(shift + Y * (0.7 + studs * 0.03 * go), X, Z, r * 0.95, 0.3, 0, 0.25 + studs * 0.01, colours.bright, 0.95 * fade, 8, 0.1)
				pen.ring(shift + Y * (0.6 + studs * 0.07 * go), X, Z, r * 0.84, 0.6, 0, 0.5 + studs * 0.05 * (1 - go), WATER, 0.4 * fade, 8, -0.2)
				local round = 2 * (shell + (wave * 1.05 - shell) * out(since / 0.9))
				swell.Transparency = math.min(1, 0.1 + since / 0.75)
				swell.Size = Vector3.one * round
				swell.CFrame = CFrame.new(mouth)
				if not burst then
					steam.Speed = NumberRange.new(studs * 0.12, studs * 0.42)
					steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, studs * 0.05), NumberSequenceKeypoint.new(1, studs * 0.2, studs * 0.05) })
					steam:Emit(if lite then 10 else 24)
					embers.Speed = NumberRange.new(studs * 0.15, studs * 0.8)
					embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12 + studs * 0.004, 0.1), NumberSequenceKeypoint.new(1, 0) })
					embers:Emit(if lite then 35 else 90)
					bubbles.Speed = NumberRange.new(studs * 0.2, studs * 0.75)
					bubbles.SpreadAngle = Vector2.new(38, 38)
					bubbles:Emit(if lite then 16 else 45)
				end
				blast(since, 1)
			end

			-- Black rock lifts out of the sand and hangs there, is thrown aside, and comes to rest on the sand.
			for _, rock in rocks do
				local rise = smooth((math.min(t, HIT) - rock.after) / 1.5)
				local s = math.max(0, since)
				local slowed = 0.5 * (1 - exp(-s / 0.5))
				local far = rock.r * (1 - 0.2 * rise) + wave * 0.8 * rock.force / 1.2 * (1 - exp(-1.8 * s))
				local a = rock.a + 0.35 * math.min(t, HIT) + 0.3 * slowed
				local bob = 0.25 * sin(t * 3 + rock.a) * (if since < 0 then 1 else math.max(0, 1 - s))
				local lift = -rock.size * 1.2 + rise * rock.high + bob * rise + rise * (studs * 0.75 * rock.force * slowed - (4 + studs * 0.09) * (s - slowed))
				local spot = move + Vector3.new(cos(a) * far, if since < 0 then lift else math.max(rock.size * 0.12, lift), sin(a) * far)
				local turned = math.min(t, HIT) + 5 * slowed
				rock.part.Transparency = if rise <= 0 then 1 else smooth((since - 2.7) / 0.9)
				rock.part.CFrame = CFrame.new(ground + spot) * CFrame.Angles(rock.spin.X * turned, rock.spin.Y * turned, rock.spin.Z * turned)
				if rise > 0 and since < 1 then -- a thread of fire hangs under it
					pen.line(spot - Y * rock.size * 0.35, spot - Y * (rock.size * 0.35 + 1.1 * rise * rock.size), 0.28 * rock.size, 0.02, colours.main, 0.8 * rise * (1 - s))
				end
			end

			vent.CFrame = CFrame.new(ground + move + Y * 0.3)
			local thin = if lite then 0.4 else 1
			bubbles.Rate = if since < 0 then 55 * build * thin * (1 - hold) elseif since < 2.6 then 30 * thin * (1 - since / 2.6) else 0
			steam.Rate = if since < 0 then 12 * build ^ 2 * thin * (1 - hold) else 0
			embers.Rate = if since < 0 then 14 * build * thin * (1 - hold) elseif since < 2 then 26 * thin * (1 - since / 2) else 0

			while TICKS[ticked + 1] and t >= TICKS[ticked + 1] do
				ticked += 1
				EggEffects.play("Crack", stage.root)
			end
			if not rumble.IsPlaying then
				rumble:Play()
			end
			rumble.PlaybackSpeed = 0.55 + 0.3 * build
			rumble.Volume = LOUD * (0.15 + 0.85 * smooth(t / HIT)) * smooth(t / 0.4) * (1 - 0.75 * hold) * cool
			voices(since, 1)
			stage.light.Color = hot(0.5 + 0.25 * beat)
			stage.light.Brightness = dim * (2.6 * build * (0.35 + 0.65 * beat) * (1 - hold) + 2 * math.max(0, 1 - math.abs(since - 0.05) / 0.35) + (if since > 0 then 1.4 else 0)) * cool
		end,
		seen = function()
			return 1
		end,
		reveal = function(since)
			return math.max(0, since)
		end,
		camera = function(t, since, side)
			local quake = if since < 0 then 0.1 * smooth((t - 1) / 2.2) * (1 - smooth((since + HUSH) / 0.12)) else 0
			return flight.camera(t, since, side, Vector3.new(sin(t * 61), sin(t * 73 + 1), sin(t * 67 + 2)) * quake)
		end,
		keep = function(t, since)
			local eye = workspace.CurrentCamera.CFrame.Position
			local shots = { { eye = eye, middle = ground + shift * smooth((t - 1) / 1.7) + Y * 1.3 * shell, radius = 2.5 * shell } }
			if t > HIT - 1.2 then
				table.insert(shots, { eye = flight.eye, middle = flight.middle, radius = studs * 0.5 })
				if since > 0 then
					shots[1] = { eye = eye, middle = (flight.pose(since)).Position, radius = studs * 0.5 }
				end
			end
			return shots
		end,
		still = if stage.calm then {
			length = 5.4, hit = 1.7, at = flight.still(),
			draw = function(t, since)
				-- The same light and the same roar, but nothing moves: it only brightens and fades.
				local lit = smooth(t / 1.6)
				local cool = 1 - smooth((since - 1.6) / 1.6)
				HatchLines.disc(stage.pool, ground + Y * 0.06, Y, rift * 0.8, 0.92 * lit * cool)
				HatchLines.disc(stage.back, ground + Y * 0.1, Y, rift * 0.5, 0.85 * lit * cool)
				stage.back.Color = colours.main
				cracksInSand(Vector3.zero, t, (0.14 + 0.1 * scale + studs * 0.004), 0.8, lit * cool, true)
				if since < 0 then
					cracksInShell(turn, t, lit, 0.6, true)
				else
					pen.ring(Y * 0.5, X, Z, wave * 0.8, 0, 0, 0.6 + studs * 0.01, colours.second, 0.7 * smooth(since / 0.3) * (1 - smooth((since - 0.5) / 1)), 8)
					blast(since, 0.6)
				end
				if not rumble.IsPlaying then
					rumble:Play()
				end
				rumble.Volume = LOUD * 0.5 * lit * cool
				voices(since, 0.75)
				stage.light.Color = colours.main
				stage.light.Brightness = dim * 2 * lit * cool
			end,
		} else nil,
	}
end

return HatchRift
