--!strict
-- How Riftfang moves as it hatches, and where its owner's camera stands. It rises out of the rift, turns its face to the
-- camera and holds there for its roar; only then does it swim off, in one gentle bend. The camera is
-- fitted to the real outline of its body and the shape of the screen, so every size fills the picture the same way.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local BaseLayout = require(shared:WaitForChild("BaseLayout"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local HatchStage = require(script.Parent:WaitForChild("HatchStage"))

export type Flight = {
	mouth: Vector3, -- where the sand opens
	leave: number, -- seconds after the burst when it turns away to swim, and when the show ends
	finish: number,
	pose: (since: number) -> (CFrame, number), -- and how fast it turns, in radians a second
	camera: (t: number, since: number, side: Vector3, quake: Vector3) -> (Vector3, Vector3, number),
	eye: Vector3, middle: Vector3, -- the camera and the body at the height of the reveal
	still: () -> CFrame, -- a place and a pose in the view as it is, for Reduced Motion
}

local RiftFlight = {}
local Y, Z = Vector3.yAxis, Vector3.zAxis
local FLAT = Vector3.new(1, 0, 1)
local smooth = HatchStage.smooth
local rad, sin, cos = math.rad, math.sin, math.cos

-- The outermost points of its body, in its own lengths from its pivot: nose, chin, horns, side fins and tail.
local REACH = {
	Vector3.new(0, 0.04, -0.47), Vector3.new(0, -0.09, -0.44), Vector3.new(0, 0.23, 0), Vector3.new(0, 0.29, 0.13),
	Vector3.new(0.36, -0.13, 0.17), Vector3.new(-0.36, -0.13, 0.17), Vector3.new(0, 0.22, 0.54), Vector3.new(0, -0.18, 0.52),
	Vector3.new(0.2, 0.1, 0.5), Vector3.new(-0.2, 0.1, 0.5),
}
local RISEN = 0.4 -- how high its middle holds above the sand, in its own lengths
local LEAVE = 1.85
local SWIM = 2.35 -- seconds it swims before it has gone to its owner
local PACE = 0.42 -- of its lengths a second
local SIDE = rad(34) -- how far the camera stands to the side of where it faces
local WIDE, CLOSE = 62, 52 -- fields of view

local function level(way: Vector3, other: Vector3): Vector3
	way *= FLAT
	return if way.Magnitude > 0.5 then way.Unit else other
end

-- From standing in the rift to facing the camera. `front` is the way it will swim off.
local function risen(mouth: Vector3, front: Vector3, turn: number, studs: number, s: number): CFrame
	local rise = 1 - (1 - math.clamp(s / 1.05, 0, 1)) ^ 2.6 -- the water holds it back
	local nose = rad(90) * (1 - smooth((s - 0.12) / 0.85)) + rad(9) * (1 - smooth((s - 0.9) / 1))
	local look = turn * rad(13) * smooth((s - 0.45) / 0.6) * (1 - smooth((s - LEAVE + 0.35) / 0.8)) -- a glance at the camera
	local roar = smooth((s - 0.45) / 0.2) * (1 - smooth((s - 1.5) / 0.3))
	local at = mouth + Y * studs * (-0.52 + (0.52 + RISEN) * rise) + front * studs * 0.12 * smooth((s - 0.3) / 1.5)
	return CFrame.lookAlong(at, front) * CFrame.Angles(0, look + 0.012 * roar * sin(s * 31), 0) * CFrame.Angles(nose + 0.014 * roar * sin(s * 27), 0, 0)
end

-- Whether a place is inside the clam or the trainer, which stand tall at the back of the reef.
local function within(origin: CFrame, at: Vector3, room: number): boolean
	local x, z = PlacementRules.toLocal(origin, at)
	if at.Y - origin.Y > 24 then
		return false
	end
	for _, r in BaseLayout.Blocked do
		if r.z0 > 90 and x > r.x0 - room and x < r.x1 + room and z > r.z0 - room and z < r.z1 + room then
			return true
		end
	end
	return false
end

-- The nearest a camera that way from `middle` can stand and still see all of these points. The foot of the picture is left
-- free for the hotbar.
local function fit(points: { Vector3 }, middle: Vector3, way: Vector3, view: Vector2, fov: number, least: number): number
	local tall = math.tan(rad(fov / 2))
	local wide = tall * view.X / math.max(1, view.Y)
	local far = least
	for _ = 1, 5 do -- the whole camera moves back by what the worst point is short of
		local eye = CFrame.lookAt(middle + way * far, middle)
		local short = 0
		for _, p in points do
			local q = eye:PointToObjectSpace(p)
			short = math.max(short, math.abs(q.X) / (wide * 0.92) + q.Z, q.Y / (tall * 0.88) + q.Z, -q.Y / (tall * 0.7) + q.Z)
		end
		far += short
		if short < 0.1 then
			break
		end
	end
	return far
end

type Try = { cost: number, mouth: Vector3, front: Vector3, turn: number }
type Way = { try: Try, bend: number }

-- Swimming off after its roar: it gathers speed and turns by `bend` in all, both gently, so nothing about it can jerk.
local function swum(try: Try, studs: number, bend: number, s: number): CFrame
	local at = risen(try.mouth, try.front, try.turn, studs, LEAVE).Position
	local STEPS = 12
	for i = 1, STEPS do
		local u = (i - 0.5) / STEPS * s
		local front = CFrame.Angles(0, bend * smooth(u / SWIM), 0):VectorToWorldSpace(try.front)
		at += (front + Y * 0.12 * smooth(u)) * PACE * studs * (1 - math.exp(-u / 0.6)) * s / STEPS
	end
	local front = CFrame.Angles(0, bend * smooth(s / SWIM), 0):VectorToWorldSpace(try.front)
	return CFrame.new(at) * risen(try.mouth, front, try.turn, studs, LEAVE + s).Rotation * CFrame.Angles(0.1 * smooth(s), 0, 0)
end

-- A place and a pose for Reduced Motion: where most of it, and above all its head, the first two points of `reach`, is in the
-- view the diver has already. Close to a fence only its side fits, so it may turn further away; all of it stays over its own
-- reef. `highs`: how high its middle may be, in its own lengths, the best first.
function RiftFlight.rest(stage: HatchStage.Stage, reach: { Vector3 }, side: number, highs: { number }): CFrame
	local studs, ground = stage.studs, stage.ground
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local cf = camera.CFrame
	local ahead = level(cf.LookVector, Z)
	local best, most = CFrame.new(ground + Y * studs * highs[1]), -math.huge
	local function try(spot: Vector3, turn: number, cost: number)
		local pose = CFrame.lookAlong(spot, CFrame.Angles(0, turn, 0):VectorToWorldSpace(level(cf.Position - spot, -ahead)))
		local score, over = -cost, 0
		for i, p in reach do
			local at = pose * (p * studs)
			over = math.max(over, stage.past(at))
			local q = camera:WorldToViewportPoint(at)
			local x, y = q.X / view.X, q.Y / view.Y
			if q.Z > 0 and x > 0.03 and x < 0.86 and y > 0.05 and y < 0.8 then
				score += if i <= 2 then 3 else 1
			end
		end
		if score - over > most then
			best, most = pose, score - over
		end
	end
	for step = 0, 7 do
		for sway = -1, 1 do
			local way = CFrame.Angles(0, sway * 0.22, 0):VectorToWorldSpace(ahead)
			for _, room in { 0.5, 0.25 } do
				local at = stage.inside(cf.Position + way * studs * (0.6 + 0.28 * step), math.min(studs * room, 50))
				for _, high in highs do
					for turned = 0, 2 do
						local cost = 0.24 * step + 0.1 * math.abs(sway) + 0.35 * turned + (if high < highs[1] then 0.3 else 0)
						local spot = Vector3.new(at.X, ground.Y + studs * high, at.Z)
						try(spot, side + turned * 0.45, cost)
						try(spot, -side - turned * 0.45, cost)
					end
				end
			end
		end
	end
	return best
end

RiftFlight.level, RiftFlight.within, RiftFlight.fit = level, within, fit

function RiftFlight.new(stage: HatchStage.Stage, hit: number, shell: number): Flight
	local studs, ground, origin = stage.studs, stage.ground, stage.origin
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local margin = 3 + studs * 0.06 -- to the fence; its tail swings wider than its outline
	local toward = level(stage.view() - ground, Z)

	-- How far back the camera must stand is the same whichever way it faces.
	local outline = {}
	for _, s in { 0.8, 1.1, 1.5, LEAVE } do
		local body = risen(Vector3.zero, -Z, 1, studs, s)
		for _, p in REACH do
			table.insert(outline, body * (p * studs))
		end
	end
	local target = Vector3.new(0, RISEN * 0.95, -0.1) * studs
	local slope = Vector3.new(-sin(SIDE), -0.2, -cos(SIDE)).Unit -- from a little below, so that it towers
	local far = math.clamp(fit(outline, target, slope, view, WIDE, studs * 0.5), 20, 170)

	local function stand(mouth: Vector3, front: Vector3, turn: number): (Vector3, Vector3)
		local middle = mouth + Y * target.Y + front * studs * 0.1
		local way = CFrame.Angles(0, turn * SIDE, 0):VectorToWorldSpace(front)
		local eye = middle + way * far * cos(math.asin(-slope.Y)) + Y * far * slope.Y
		return Vector3.new(eye.X, math.max(eye.Y, ground.Y + 3.5), eye.Z), middle
	end

	-- Which way to face: all of it inside the fence first, then a camera with a clear view, near where the diver looks from.
	local tries: { Try } = {}
	for _, room in { 0.32, 0.42, 0.52 } do
		local mouth = stage.clear(stage.inside(ground, math.min(room * studs, 50)), studs * 0.2 + 2)
		for i = 0, 15 do
			local front = CFrame.Angles(0, i * math.pi / 8, 0).LookVector
			local over = -math.huge
			for _, s in { 0.5, 0.8, 1.2, LEAVE } do
				local body = risen(mouth, front, 1, studs, s)
				for _, p in REACH do
					over = math.max(over, stage.past(body * (p * studs)))
				end
			end
			for turn = -1, 1, 2 do
				local eye, middle = stand(mouth, front, turn)
				local cost = math.max(0, over + margin) * 12 + room * 5 + math.max(0, stage.past(eye) + 3) * 0.35
				for k = 0, 3 do
					cost += if within(origin, eye:Lerp(middle, k * 0.22), 3) then 4 else 0
				end
				cost += (1 - level(eye - middle, Z):Dot(toward)) * 1.5
				local hidden = workspace:Raycast(middle, eye - middle, stage.solid)
				cost += if hidden then 12 else 0
				table.insert(tries, { cost = cost, mouth = mouth, front = front, turn = turn })
			end
		end
	end
	table.sort(tries, function(a, b)
		return a.cost < b.cost
	end)

	-- Then the way out: straight past the camera or in one long bend, inside the fence and never over the camera.
	local way: Way? = nil
	local least = math.huge
	for _, try in tries do
		if try.cost >= least then
			break -- they are in order: no later one can do better
		end
		local eye = stand(try.mouth, try.front, try.turn)
		for i = -2.5, 2.5 do
			local bend = rad(i * 50)
			local cost = try.cost + math.abs(i) * 0.5
			if cost >= least then
				continue
			end
			local over, near = -math.huge, math.huge
			for k = 8, 1, -1 do -- from its end, where a bad one shows first
				local body = swum(try, studs, bend, k * SWIM / 8)
				for _, p in REACH do
					local at = body * (p * studs)
					over = math.max(over, stage.past(at))
					near = math.min(near, (at - eye).Magnitude)
				end
				if cost + math.max(0, over + margin) * 12 >= least then
					break
				end
			end
			cost += math.max(0, over + margin) * 12 + math.max(0, 0.3 - near / studs) * 60
			if cost < least then
				way, least = { try = try, bend = bend }, cost
			end
		end
	end
	if not way then
		error("no way out of the rift")
	end
	local try, bend = way.try, way.bend
	local mouth = try.mouth
	local eye, middle = stand(mouth, try.front, try.turn)
	local function place(s: number): CFrame
		return if s <= LEAVE then risen(mouth, try.front, try.turn, studs, s) else swum(try, studs, bend, s - LEAVE)
	end

	-- The camera makes way as it swims by, as far as the reef has room.
	local gap = (eye - middle) * FLAT
	local aside = Vector3.zero
	for step = 1, 4 do
		local wider = (gap - try.front * gap:Dot(try.front)).Unit * studs * 0.1 * step
		if stage.past(eye + wider) > -2 or within(origin, eye + wider, 3) then
			break
		end
		aside = wider
	end

	local shift = mouth - ground
	local flight: Flight = {
		mouth = mouth, leave = LEAVE, finish = LEAVE + SWIM - 0.6, eye = eye, middle = middle,
		pose = function(s)
			local at = place(s)
			if s < LEAVE then
				return at, 0
			end
			return at, bend * (smooth((s - LEAVE + 0.05) / SWIM) - smooth((s - LEAVE - 0.05) / SWIM)) * 10
		end,
		camera = function(t, s, side, quake)
			-- Close to the egg on the diver's own side, then round and back to where the reveal is seen from.
			local move = shift * smooth((t - 1) / 1.7)
			local round = smooth((t - 0.9) / (hit - 1))
			local back = smooth((t - hit + 0.65) / 1.05)
			local goal = eye - mouth
			local a, b = math.atan2(side.X, side.Z), math.atan2(goal.X, goal.Z)
			a += ((b - a + math.pi) % (2 * math.pi) - math.pi) * round
			local near = 5.5 + 4.6 * shell
			local away = near + ((goal * FLAT).Magnitude - near) * back
			local high = (2.2 + 1.1 * shell) * (1 - back) + goal.Y * back
			local spot = move + Vector3.new(sin(a) * away, high, cos(a) * away)
			local look = (move + Y * 1.35 * shell):Lerp(middle - ground, back)
			-- In to its face while it roars, and out again as it leaves.
			local head = place(math.max(0, s)) * CFrame.new(0, studs * 0.05, -studs * 0.3)
			local push = smooth((s - 0.75) / 0.95) * (1 - smooth((s - LEAVE + 0.1) / 1))
			local follow = smooth((s - LEAVE + 0.15) / 1.3)
			spot += (middle - eye) * 0.09 * push + (gap * 0.12 + aside) * follow + Y * studs * 0.1 * follow
			look = look:Lerp(head.Position - ground, math.max(0.42 * push, 0.72 * follow))
			local fov = CLOSE + (WIDE - CLOSE) * back - 5 * push
			return Vector3.new(spot.X, math.max(spot.Y, 2.6), spot.Z) + quake, look, fov
		end,
		still = function()
			return RiftFlight.rest(stage, REACH, SIDE, { 0.27, 0.2 })
		end,
	}
	return flight
end

return RiftFlight
