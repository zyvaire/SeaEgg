--!strict
-- Riftfang's hatch, a volcano under the sea bed. The egg shakes, orange cracks run up its shell and out across the sand, black
-- rock lifts out of them and the water presses in. Then it all bursts: magma and steam, one round wave along the sand, and
-- Riftfang straight up out of the rift with its jaws open, which snap shut as it turns away to swim. HatchExotic runs it,
-- with the shell, the clean-up, Reduced Motion and the camera's way home.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("RiftfangConfig"))
local EggConfig = require(shared:WaitForChild("EggConfig"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local HatchStage = require(script.Parent:WaitForChild("HatchStage"))

type Rock = { part: BasePart, a: number, r: number, after: number, size: number, high: number, spin: Vector3 }

local HatchRift = {}
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local FLAT = Vector3.new(1, 0, 1)
local TAU = 2 * math.pi
local HIT = 3.4
local smooth, out = HatchStage.smooth, HatchStage.out
local sin, cos = math.sin, math.cos

-- The outermost points of its body, in its own lengths from its pivot: nose, dorsal fin, side fins and tail.
local REACH = {
	Vector3.new(0, 0, -0.47), Vector3.new(0, 0.29, 0.13), Vector3.new(0.36, -0.13, 0.17), Vector3.new(-0.36, -0.13, 0.17),
	Vector3.new(0, 0.22, 0.54), Vector3.new(0, -0.18, 0.52), Vector3.new(0.2, 0.1, 0.5), Vector3.new(-0.2, 0.1, 0.5),
}

-- Where it comes out of the sand, and the way from there onto its round that keeps all of it farthest inside the fence.
local function launch(stage: HatchStage.Stage): (Vector3, (number) -> (CFrame, number), number)
	local studs = stage.studs
	local eye = (stage.view() - stage.ground) * FLAT
	eye = if eye.Magnitude > 1 then eye.Unit else Z
	local best, least = nil, math.huge
	for _, room in { 0.36, 0.44, 0.52, 0.6 } do
		local mouth = stage.clear(stage.inside(stage.ground, math.min(room * studs, 50)), studs * 0.2 + 2)
		for i = 0, 23 do
			local join = i / 24 * math.max(1, stage.plan.round)
			local at = stage.ring(join)
			local gap = (at.Position - mouth) * FLAT
			if gap.Magnitude < 12 and stage.plan.round > 0 then
				continue
			end
			local climb, long = HatchStage.rising(mouth, stage.ring, join, 1.15)
			local over = -math.huge
			for k = 0, 10 do
				local body = climb(long * (0.1 + k * 0.1))
				for _, p in REACH do
					over = math.max(over, stage.past(body * (p * studs)))
				end
			end
			-- Inside the fence first. Then near the egg, straight onto its round, and a little toward whoever is watching.
			local way = if gap.Magnitude > 1 then gap.Unit else at.LookVector
			local cost = math.max(0, over + 3) * 4 + room * 6 + math.abs(gap.Magnitude - math.max(24, studs * 0.7)) / 20
				- way:Dot(at.LookVector) * 1.3 + math.abs(way:Dot(eye) - 0.35) * 0.8
			if cost < least then
				best, least = { mouth = mouth, path = climb, long = long }, cost
			end
		end
	end
	local found = best :: any
	return found.mouth, found.path, found.long
end

-- A crack up the shell: heights 0 to 1 and turns, on the surface its artist gave it.
local function onShell(u: number, a: number, size: number): Vector3
	local c = cos(math.pi * u)
	local r = 1.03 * sin(math.pi * u) * (1 + 0.17 * c) * size
	return Vector3.new(cos(a) * r, 1.25 * (1 - c) * size, sin(a) * r)
end

local function sound(stage: HatchStage.Stage, id: string, speed: number, volume: number): AudioPlayer
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [60] = 0.8, [150] = 0.25, [260] = 0 })
	emitter.Parent = stage.root
	local low = Instance.new("AudioEqualizer") -- through the water, only the depth of it is heard
	low.LowGain, low.MidGain, low.HighGain = 4, -4, -18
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
	local pen, colours, scale, studs, random = stage.pen, stage.colours, stage.scale, stage.studs, stage.random
	local ground = stage.ground
	local mouth, path, long = launch(stage)
	local shift = mouth - ground
	local turn = stage.hatch.at.Rotation
	local shell = EggConfig.EggScale * scale
	local rift = 2.5 * scale + studs * 0.07 -- how far the cracks reach across the sand
	local wave = math.clamp(-stage.past(mouth) - 1, 6, studs * 0.62) -- the round wave stays in its owner's reef
	local tall = 10 + studs * 0.5

	local shellCracks: { { Vector3 } } = {}
	for i = 1, if stage.lite then 5 else 8 do
		local a = i / (if stage.lite then 5 else 8) * TAU
		local line = {}
		for k = 0, 6 do
			line[k + 1] = onShell(0.1 + k * 0.105, a + random:NextNumber(-0.2, 0.2), shell)
		end
		shellCracks[i] = line
	end
	local sandCracks: { { Vector3 } } = {}
	for i = 1, if stage.lite then 6 else 9 do
		local a, far = i / (if stage.lite then 6 else 9) * TAU + random:NextNumber(-0.25, 0.25), rift * random:NextNumber(0.7, 1.15)
		local line = {}
		for k = 0, 4 do
			local bent = a + (if k == 0 then 0 else random:NextNumber(-0.22, 0.22))
			line[k + 1] = Vector3.new(cos(bent), 0, sin(bent)) * far * k / 4 + Y * 0.14
		end
		sandCracks[i] = line
	end
	local rocks: { Rock } = {}
	for i = 1, if stage.lite then 9 else 20 do
		local size = random:NextNumber(0.35, 1) * (0.5 + 0.35 * scale)
		local part = HatchLines.part(stage.root, "Basalt", Enum.PartType.Block, Color3.fromRGB(22, 20, 26), Enum.Material.Basalt)
		part.Size = Vector3.new(random:NextNumber(0.6, 1.3), random:NextNumber(0.35, 0.8), random:NextNumber(0.7, 1.4)) * size
		rocks[i] = {
			part = part, a = i * 2.4, r = rift * random:NextNumber(0.3, 0.95), after = 1.1 + 1.4 * i / 20, size = size,
			high = random:NextNumber(1.5, 6) * (0.6 + 0.4 * scale) + studs * 0.04, spin = random:NextUnitVector() * random:NextNumber(0.8, 2.4),
		}
	end

	-- Bubbles seep from the cracks, then steam and embers burst from the rift.
	local vent = HatchLines.part(stage.root, "Vent", Enum.PartType.Block, colours.main)
	vent.Size = Vector3.new(rift * 1.4, 0.3, rift * 1.4)
	vent.CFrame = CFrame.new(ground + Y * 0.3)
	local bubbles = puffs(vent, Config.Pictures.Bubble, colours.bright, 0.3)
	bubbles.Lifetime = NumberRange.new(0.9, 1.7)
	bubbles.Speed = NumberRange.new(5, 11)
	bubbles.SpreadAngle = Vector2.new(12, 12)
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2, 0.1), NumberSequenceKeypoint.new(1, 0.6 * scale, 0.3 * scale) })
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 1) })
	local steam = puffs(vent, Config.Pictures.Steam, Color3.fromRGB(226, 232, 240), 0.1)
	steam.Lifetime = NumberRange.new(1.2, 2.3)
	steam.Speed = NumberRange.new(studs * 0.12, studs * 0.45)
	steam.SpreadAngle = Vector2.new(34, 34)
	steam.Drag = 1.6
	steam.RotSpeed = NumberRange.new(-50, 50)
	steam.Rotation = NumberRange.new(0, 360)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, studs * 0.05), NumberSequenceKeypoint.new(1, studs * 0.2, studs * 0.05) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.4, 0.75), NumberSequenceKeypoint.new(1, 1) })
	local embers = puffs(vent, Config.Pictures.Ember, colours.second, 0.5)
	embers.Color = ColorSequence.new(colours.second, colours.main)
	embers.Lifetime = NumberRange.new(1.2, 3.2)
	embers.Speed = NumberRange.new(studs * 0.15, studs * 0.8)
	embers.SpreadAngle = Vector2.new(40, 40)
	embers.Drag = 1.5
	embers.Acceleration = Vector3.new(0, -2, 0)
	embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + studs * 0.007, 0.15), NumberSequenceKeypoint.new(1, 0) })

	local rumble, boom = sound(stage, Config.Hatch.Rumble, 0.7, 0), sound(stage, Config.Hatch.Boom, 0.8, 0.9)
	rumble.Looping = true
	local burst = false

	-- Fast out of the rift, easing to the pace it swims at.
	local quick, slow, ease = studs / 0.75, math.max(stage.plan.speed, studs / 3), 0.8
	local function along(since: number): (number, number)
		local fade = math.exp(-math.max(0, since) / ease)
		return slow * since + (quick - slow) * ease * (1 - fade) - studs * 0.5, slow + (quick - slow) * fade
	end
	local finish = 2.6
	while finish < 5.5 and (along(finish)) < long do
		finish += 0.1
	end

	local function seat(t: number): CFrame
		local move = smooth((t - 1) / 1.7)
		local shake = 0.02 + 0.17 * smooth(t / HIT) ^ 2
		local jolt = math.max(0, sin(t * 5.2)) ^ 8 -- it knocks from inside
		return CFrame.new(shift * move + Y * (0.35 * shell * jolt * smooth(t / 1.5) + (0.4 + studs * 0.02) * smooth((t - 2.3) / 1)))
			* CFrame.Angles(sin(t * 37) * shake, sin(t * 23) * shake * 0.5, cos(t * 31) * shake)
	end

	return {
		length = HIT + finish + 0.5, hit = HIT, path = path, along = along,
		egg = seat,
		draw = function(t, since)
			local move = shift * smooth((t - 1) / 1.7)
			local build = smooth((t - 0.7) / 2.4)
			local cool = 1 - smooth((since - 0.7) / 2.2) -- the magma sinks back and goes dark
			local beat = 0.75 + 0.25 * sin(t * (5 + 9 * build))

			-- Magma under the sand, and the rift that lets it out.
			HatchLines.disc(stage.pool, ground + move + Y * 0.06, Y, rift * 1.25 * build, 0.88 * build * cool)
			HatchLines.disc(stage.back, ground + move + Y * 0.1, Y, rift * (0.12 + 0.42 * build + 0.2 * out(since / 0.4)) * beat, 0.9 * smooth((t - 1.3) / 1.6) * cool)
			stage.back.Color = colours.main:Lerp(colours.second, 0.5 * build * beat)
			for i, line in sandCracks do
				local grown = smooth((t - 0.8 - i * 0.07) / 1.7) * 4
				local width = (0.2 + 0.16 * scale + studs * 0.006) * (0.35 + 0.65 * build) * (1 + 0.8 * out(since / 0.3))
				for k = 1, 4 do
					local part = math.clamp(grown - k + 1, 0, 1)
					if part > 0 then
						local p, q = move + line[k], move + line[k]:Lerp(line[k + 1], part)
						local a, b = width * (1.15 - k * 0.22), width * (0.93 - k * 0.22)
						pen.line(p, q, a * 3, b * 3, colours.main, 0.85 * beat * cool)
						pen.line(p, q, a * 1.5, b * 1.5, colours.second, 0.85 * cool, 0.1)
						pen.line(p, q, a * 0.5, b * 0.5, colours.bright, 0.9 * cool, 0.2)
					end
				end
			end

			if since < 0 then
				-- Cracks run up the shell and glow through it.
				local frame = seat(t) * turn
				for i, line in shellCracks do
					local grown = smooth((t - 0.35 - (i * 0.618 % 1) * 1) / 1.5) * 6
					local width = 0.05 * shell * (0.6 + 1.2 * build)
					for k = 1, 6 do
						local part = math.clamp(grown - k + 1, 0, 1)
						if part > 0 then
							local p, q = frame * line[k], frame * line[k]:Lerp(line[k + 1], part)
							pen.line(p, q, width * 3, width * 3, colours.main, 0.75 * beat, 0.1)
							pen.line(p, q, width, width, colours.second:Lerp(colours.bright, 0.5 * build), 1, 0.2)
						end
					end
				end
				-- The sea presses in: hoops close on the egg, faster and faster.
				local press = smooth((t - 1.2) / 2)
				local middle = move + Y * 1.5 * shell
				for i = 0, 2 do
					local k = (t * (0.45 + 0.5 * press) + i / 3) % 1
					local r = (1.5 * shell + rift * 1.7) * (1 - k) + 1.4 * shell
					local seen = sin(k * math.pi) * 0.5 * press
					local lean = CFrame.Angles(0.5 * sin(i * 2 + t), i * 1.05, 0)
					pen.ring(middle, lean.RightVector, lean.UpVector, r, 0, 0, 0.16 + 0.1 * scale, Color3.fromRGB(190, 236, 255), seen, 6)
					pen.ring(move + Y * 0.3, X, Z, r * 1.3, i, 0.25, 0.2 + 0.12 * scale, colours.second, seen, 5)
				end
			else
				local glow = 1 - smooth((since - 0.15) / 1.1)
				-- Jets of magma, and gouts of it thrown out of the rift.
				local height = tall * out(since / 0.45)
				for i = 1, if stage.lite then 5 else 9 do
					local a = i * 2.4
					local way = Vector3.new(cos(a), 0, sin(a))
					local foot = mouth - ground + way * rift * (0.25 + 0.06 * i)
					local top = foot + way * height * 0.12 + Y * height * (0.55 + 0.45 * sin(i * 5))
					pen.line(foot, top, rift * 0.42, rift * 0.05, colours.main, 0.6 * glow, -0.6)
					pen.line(foot, foot:Lerp(top, 0.8), rift * 0.17, rift * 0.02, colours.second, 0.85 * glow, -0.5)
				end
				for i = 1, if stage.lite then 9 else 18 do
					local a, k = i * 2.4, 0.65 + 0.35 * sin(i * 7)
					local way = Vector3.new(cos(a), 0, sin(a))
					local function at(s: number): Vector3
						return shift + way * (rift * 0.4 + wave * 0.75 * k * out(s / 1.6)) + Y * studs * math.max(0, 0.75 * k * s - 0.5 * s * s)
					end
					local seen = 1 - smooth((since - 0.7) / 0.8)
					pen.line(at(since), at(math.max(0, since - 0.14)), 0.5 + studs * 0.012, 0.15, colours.main, 0.9 * seen)
					pen.line(at(since), at(math.max(0, since - 0.09)), 0.25 + studs * 0.005, 0.05, colours.bright, seen, 0.1)
				end
				-- One round wave along the sand: a bright edge, and pressed water before and behind it.
				local go = out(since / 1.3)
				local fade = 1 - smooth((since - 0.35) / 1.1)
				local r = 2 + (wave - 2) * go
				pen.ring(shift + Y * (0.6 + studs * 0.02), X, Z, r, 0, 0, 0.6 + studs * 0.035 * (1 - go), colours.second, 0.95 * fade, 8)
				pen.ring(shift + Y * (0.7 + studs * 0.05 * go), X, Z, r * 0.94, 0.3, 0, 0.3 + studs * 0.012, colours.bright, 0.9 * fade, 8, 0.1)
				pen.ring(shift + Y * (0.6 + studs * 0.12 * go), X, Z, r * 0.84, 0.6, 0, 0.5 + studs * 0.05 * (1 - go), Color3.fromRGB(186, 232, 255), 0.45 * fade, 8, -0.2)
				pen.ring(shift + Y * tall * 0.32, X, Z, 1 + wave * 0.5 * out(since / 0.9), 0, 0, 0.4 + studs * 0.02 * (1 - go), Color3.fromRGB(230, 240, 248), 0.6 * fade, 6)
				if not burst then
					burst = true
					boom:Play()
					steam:Emit(if stage.lite then 16 else 34)
					embers:Emit(if stage.lite then 35 else 90)
				end
			end

			-- Black rock lifts out of the sand, hangs there and is thrown aside.
			for _, rock in rocks do
				local rise = smooth((math.min(t, HIT) - rock.after) / 1.5)
				local s = math.max(0, since)
				local far = rock.r * (1 - 0.25 * rise) + wave * 0.8 * (1 - math.exp(-1.8 * s))
				local a = rock.a + 0.35 * t
				local lift = -rock.size * 1.2 + rise * rock.high + 0.25 * sin(t * 3 + rock.a) * rise + s * studs * 0.16 - 7 * s * s
				local spot = move + Vector3.new(cos(a) * far, math.max(-3, lift), sin(a) * far)
				rock.part.Transparency = if rise <= 0 then 1 else smooth((since - 0.9) / 0.9)
				rock.part.CFrame = CFrame.new(ground + spot) * CFrame.Angles(rock.spin.X * (t + s * 3), rock.spin.Y * (t + s * 3), rock.spin.Z * (t + s * 3))
				if rise > 0 and since < 1.2 then -- a thread of fire hangs under it
					pen.line(spot - Y * rock.size * 0.35, spot - Y * (rock.size * 0.35 + 1.1 * rise * rock.size), 0.28 * rock.size, 0.02, colours.main, 0.8 * rise * (1 - s))
				end
			end

			vent.CFrame = CFrame.new(ground + move + Y * 0.3)
			local thin = if stage.lite then 0.4 else 1
			bubbles.Rate = if since < 1.4 then 55 * build * thin else 0
			embers.Rate = if since < 0 then 14 * build * thin elseif since < 1.6 then 30 * thin else 0
			if not rumble.IsPlaying then
				rumble:Play()
			end
			rumble.Volume = 0.9 * smooth(t / HIT) * cool
			stage.light.Color = colours.main:Lerp(colours.second, 0.4 * beat)
			stage.light.Brightness = (2.4 * build * beat + 4 * math.max(0, 1 - math.abs(since) / 0.35)) * cool
		end,
		seen = function()
			return 1
		end,
		reveal = function(since)
			return math.max(0, since)
		end,
		camera = function(t, since, side)
			local move = shift * smooth((t - 1) / 1.7)
			local back = smooth((t - 2.3) / 1.2)
			local follow = smooth((since - 0.1) / 1.2)
			local away = (7 + 7 * scale) * (1 - back) + math.clamp(studs * 1.12, 36, 80) * back * (1 + 0.4 * smooth((since - 0.9) / 1.6))
			local quake = 0.13 * smooth((t - 1) / 2.2) * (if since < 0 then 1 else 0)
			local tremble = Vector3.new(sin(t * 61), sin(t * 73 + 1), sin(t * 67 + 2)) * quake
			local head = path(math.max(0, (along(since))))
			local target = (move + Y * (1.6 * shell * (1 - back) + studs * 0.2 * back)):Lerp(head.Position - ground, follow * 0.7)
			return move + side * away + Y * (3 + 1.2 * scale + studs * 0.05 * back + studs * 0.1 * follow) + tremble, target
		end,
	}
end

return HatchRift
