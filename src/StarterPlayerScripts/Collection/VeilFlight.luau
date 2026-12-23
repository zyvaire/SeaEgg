--!strict
-- How Veilwing moves as it hatches, and where its owner's camera stands. It comes out of the rift behind its egg with folded
-- wings, holds there while they open to their full width, and swims off in one gentle bend. The camera is fitted to the real
-- reach of its wings at every moment of that, and to the shape of the screen. RiftFlight has the parts the two share.
local HatchStage = require(script.Parent:WaitForChild("HatchStage"))
local RiftFlight = require(script.Parent:WaitForChild("RiftFlight"))

export type Flight = RiftFlight.Flight & {
	rift: CFrame, -- the middle of the rift, facing the way it comes out
	across: number, tall: number, -- half the size of the open rift
}

local VeilFlight = {}
local Y, Z = Vector3.yAxis, Vector3.zAxis
local FLAT = Vector3.new(1, 0, 1)
local smooth = HatchStage.smooth
local rad, sin, cos = math.rad, math.sin, math.cos
local level = RiftFlight.level

-- Everything below is in its own wingspans, from its pivot.
local RISEN = 0.31 -- how high it holds above the sand
local DEEP = 0.92 -- how far back in the rift it starts, where its reef has the room
local LEAST = 0.2 -- and where it has not: its tail never sticks out through the fence behind it
local TAIL = Vector3.new(0, -0.013, 0.45) -- the point of the star on its tail, at the widest of its swing
local PLANE = 0.5 -- where the rift stands, behind the place it holds
local ACROSS, TALL = 0.3, 0.4 -- half the open rift
local LEAVE = 2.7
local SWIM = 1.9 -- seconds it swims before it has gone to its owner
local FINISH = 3.7
local PACE = 0.44 -- of its spans a second
local SIDE = rad(25) -- how far the camera stands to the side of where it faces
local WIDE, CLOSE = 60, 52 -- fields of view

local BODY = { -- nose, chin, crown, tail and tail fins
	TAIL,
	Vector3.new(0, 0.02, -0.335), Vector3.new(0, -0.05, -0.3), Vector3.new(0.05, 0.13, -0.14), Vector3.new(-0.05, 0.13, -0.14),
	Vector3.new(0.08, -0.05, 0.43), Vector3.new(-0.08, -0.05, 0.43), Vector3.new(0.14, -0.05, 0.24), Vector3.new(-0.14, -0.05, 0.24),
}
-- Where its wingtips are, every half second of its hatching movement: out and up. Measured from the supplied clip.
local TIPS = { { 0.17, 0.43 }, { 0.13, 0.43 }, { 0.33, 0.37 }, { 0.46, 0.25 }, { 0.52, 0.13 }, { 0.535, 0.045 }, { 0.535, -0.02 }, { 0.53, -0.08 }, { 0.53, -0.105 }, { 0.535, -0.09 }, { 0.54, -0.05 } }
local LEAD = 0.4 -- of that movement gone by as it bursts out

function VeilFlight.reach(since: number): { Vector3 }
	local k = math.clamp((since + LEAD) * 2, 0, #TIPS - 1.001)
	local i = math.floor(k)
	local from, to = TIPS[i + 1], TIPS[i + 2]
	local out, up = from[1] + (to[1] - from[1]) * (k - i), from[2] + (to[2] - from[2]) * (k - i)
	local points = table.clone(BODY)
	for side = -1, 1, 2 do
		table.insert(points, Vector3.new(side * out, up, -0.02))
		table.insert(points, Vector3.new(side * out * 0.7, up * 0.35, 0.24))
	end
	return points
end

local function held(mouth: Vector3, front: Vector3, turn: number, studs: number, s: number, deep: number): CFrame
	local gone = (1 - math.clamp((s + 0.4) / 2.05, 0, 1)) ^ 2.4 -- fast out of the rift, and slower as its wings catch the water
	local at = mouth + Y * studs * RISEN + front * studs * (0.05 * smooth((s - 1) / 1.7) - deep * gone)
	local nose = rad(7) * (1 - smooth((s - 0.2) / 1.2))
	local look = turn * rad(9) * smooth((s - 0.7) / 0.7) * (1 - smooth((s - LEAVE + 0.3) / 0.8))
	return CFrame.lookAlong(at, front) * CFrame.Angles(0, look, 0) * CFrame.Angles(nose, 0, 0)
end

type Try = { cost: number, mouth: Vector3, front: Vector3, turn: number, deep: number }

local function swum(try: Try, studs: number, bend: number, s: number): CFrame
	local at = held(try.mouth, try.front, try.turn, studs, LEAVE, try.deep).Position
	local STEPS = 10
	for i = 1, STEPS do
		local u = (i - 0.5) / STEPS * s
		local front = CFrame.Angles(0, bend * smooth(u / SWIM), 0):VectorToWorldSpace(try.front)
		at += (front + Y * 0.45 * smooth(u)) * PACE * studs * (1 - math.exp(-u / 0.6)) * s / STEPS
	end
	local front = CFrame.Angles(0, bend * smooth(s / SWIM), 0):VectorToWorldSpace(try.front)
	return CFrame.new(at) * held(try.mouth, front, try.turn, studs, LEAVE + s, try.deep).Rotation * CFrame.Angles(0.12 * smooth(s), 0, 0)
end

function VeilFlight.new(stage: HatchStage.Stage, hit: number, shell: number): Flight
	local studs, ground, origin = stage.studs, stage.ground, stage.origin
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local margin = 1.5 + studs * 0.02 -- to the fence
	local toward = level(stage.view() - ground, Z)

	-- How far back the camera must stand is the same whichever way it faces.
	local outline = {}
	for _, s in { 0.5, 1, 1.6, 2.1, LEAVE } do
		local body = held(Vector3.zero, -Z, 1, studs, s, DEEP)
		for _, p in VeilFlight.reach(s) do
			table.insert(outline, body * (p * studs))
		end
	end
	local target = Vector3.new(0, RISEN + 0.03, -0.02) * studs
	local slope = Vector3.new(-sin(SIDE), 0.09, -cos(SIDE)).Unit -- level with its face, which it holds up as it calls
	local far = math.clamp(RiftFlight.fit(outline, target, slope, view, WIDE, studs * 0.62), 22, 190)

	local function stand(mouth: Vector3, front: Vector3, turn: number): (Vector3, Vector3)
		local middle = mouth + Y * target.Y + front * studs * 0.02
		local way = CFrame.Angles(0, turn * SIDE, 0):VectorToWorldSpace(front)
		local eye = middle + way * far * cos(math.asin(-slope.Y)) + Y * far * slope.Y
		return Vector3.new(eye.X, math.max(eye.Y, ground.Y + 3.5), eye.Z), middle
	end

	-- Which way to face: every wingtip inside the fence first, then a camera with a clear view, near where the diver looks from.
	local tries: { Try } = {}
	for _, room in { 0.34, 0.44, 0.54, 0.66 } do
		local mouth = stage.clear(stage.inside(ground, math.min(room * studs, 50)), studs * 0.2 + 2)
		for i = 0, 15 do
			local front = CFrame.Angles(0, i * math.pi / 8, 0).LookVector
			local right = front:Cross(Y)
			local over = -math.huge
			-- At the first instant all of it is still behind the rift. It starts only as deep as its tail has water behind it.
			local deep, tail = DEEP, 0
			while true do
				tail = math.max(0, stage.past(held(mouth, front, 1, studs, 0, deep) * (TAIL * studs)) + 1)
				if tail == 0 or deep <= LEAST then
					break
				end
				deep = math.max(LEAST, deep - 0.09)
			end
			for _, s in { 0.12, 0.4, 1, 1.6, 2.1, LEAVE } do
				local body = held(mouth, front, 1, studs, s, deep)
				for _, p in VeilFlight.reach(s) do
					over = math.max(over, stage.past(body * (p * studs)))
				end
			end
			for side = -1, 1, 2 do
				over = math.max(over, stage.past(mouth + (right * side * ACROSS - front * PLANE) * studs))
			end
			for turn = -1, 1, 2 do
				local eye, middle = stand(mouth, front, turn)
				local cost = math.max(0, over + margin) * 12 + tail * 12 + (DEEP - deep) * 9 + room * 5 + math.max(0, stage.past(eye) + 3) * 0.35
				for k = 0, 3 do
					cost += if RiftFlight.within(origin, eye:Lerp(middle, k * 0.22), 3) then 4 else 0
				end
				cost += (1 - level(eye - middle, Z):Dot(toward)) * 1.5
				cost += if workspace:Raycast(middle, eye - middle, stage.solid) then 12 else 0
				table.insert(tries, { cost = cost, mouth = mouth, front = front, turn = turn, deep = deep })
			end
		end
	end
	table.sort(tries, function(a, b)
		return a.cost < b.cost
	end)

	-- Then the way out: past the camera or in one long bend, inside the fence and never through the camera.
	local try, bend, least = tries[1], 0, math.huge
	for _, one in tries do
		if one.cost >= least then
			break -- they are in order: no later one can do better
		end
		local eye = stand(one.mouth, one.front, one.turn)
		for i = -2.5, 2.5 do
			local turned = rad(i * 46)
			local cost = one.cost + math.abs(i) ^ 1.5
			if cost >= least then
				continue
			end
			local over, near = -math.huge, math.huge
			for k = 6, 1, -1 do -- from its end, where a bad one shows first
				local s = k * SWIM / 6
				local body = swum(one, studs, turned, s)
				for _, p in VeilFlight.reach(LEAVE + s) do
					local at = body * (p * studs)
					over = math.max(over, stage.past(at))
					near = math.min(near, (at - eye).Magnitude)
				end
				if cost + math.max(0, over + margin) * 12 >= least then
					break
				end
			end
			cost += math.max(0, over + margin) * 12 + math.max(0, 0.22 - near / studs) * 60
			if cost < least then
				try, bend, least = one, turned, cost
			end
		end
	end
	local mouth, front = try.mouth, try.front
	local eye, middle = stand(mouth, front, try.turn)
	local function place(s: number): CFrame
		return if s <= LEAVE then held(mouth, front, try.turn, studs, s, try.deep) else swum(try, studs, bend, s - LEAVE)
	end

	local shift = mouth - ground
	local gap = (eye - middle) * FLAT
	return {
		mouth = mouth, leave = LEAVE, finish = FINISH, eye = eye, middle = middle,
		rift = CFrame.lookAlong(mouth + (Y * (RISEN + 0.12) - front * PLANE) * studs, front), across = ACROSS * studs, tall = TALL * studs,
		pose = function(s)
			local at = place(s)
			if s < LEAVE then
				return at, 0
			end
			return at, bend * (smooth((s - LEAVE + 0.05) / SWIM) - smooth((s - LEAVE - 0.05) / SWIM)) * 10
		end,
		camera = function(t, s, side, quake)
			-- Close to the egg on the diver's own side, then round and back to where the whole of its wings can be seen.
			local move = shift * smooth((t - 1) / 1.6)
			local round = smooth((t - 0.9) / 1.7)
			local back = smooth((t - 1.75) / 1.15)
			local goal = eye - mouth
			local a, b = math.atan2(side.X, side.Z), math.atan2(goal.X, goal.Z)
			a += ((b - a + math.pi) % (2 * math.pi) - math.pi) * round
			local near = 5.5 + 4.6 * shell
			local away = near + ((goal * FLAT).Magnitude - near) * back
			local high = (2.2 + 1.1 * shell) * (1 - back) + goal.Y * back
			local spot = move + Vector3.new(sin(a) * away, high, cos(a) * away)
			local look = (move + Y * 1.5 * shell):Lerp(middle - ground, back)
			-- In to its face as it comes through, back again before its wings are open, and after it as it leaves.
			local head = place(math.max(0, s)) * CFrame.new(0, studs * 0.03, -studs * 0.25)
			local push = smooth((s + 0.35) / 0.8) * (1 - smooth((s - 0.45) / 0.95))
			local follow = smooth((s - LEAVE + 0.1) / 1.2)
			spot += (middle - eye) * 0.2 * push + gap * 0.1 * follow + Y * studs * 0.05 * follow
			look = look:Lerp(head.Position - ground, math.max(0.5 * push, 0.7 * follow))
			return Vector3.new(spot.X, math.max(spot.Y, 2.6), spot.Z) + quake, look, CLOSE + (WIDE - CLOSE) * back
		end,
		still = function()
			return RiftFlight.rest(stage, VeilFlight.reach(1.95), SIDE, { 0.31, 0.24 })
		end,
	}
end

return VeilFlight
