--!strict
-- How each egg opens. Pure choreography: called once a frame with the seconds since the egg landed, it draws
-- through the pen and returns where the egg or creature should be. The species sets the movement and its rarity
-- the size of the burst; the mutation adds a layer on top. Nothing here is random or decides a reward.
-- Design by ChatGPT (Tasks/07D). Studs from the egg's middle: X right, Y up, Z toward the diver.
export type Pen = {
	line: (a: Vector3, b: Vector3, from: number, to: number, key: number, opacity: number) -> (),
	arc: (o: Vector3, u: Vector3, v: Vector3, r: number, phase: number, span: number, from: number, to: number, key: number, opacity: number) -> (),
	ring: (o: Vector3, u: Vector3, v: Vector3, r: number, phase: number, gap: number, width: number, key: number, opacity: number, count: number?) -> (),
	lite: boolean,
	floor: number, -- the sand, below the egg's middle
}
export type Plan = { egg: string, tier: number, mutation: string, hit: number, finish: number }
export type Pose = { at: Vector3, tilt: number, spin: number, squash: number, pop: number, swirl: number }

local V = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local TIER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythical = 6, Secret = 7, Divine = 8 }
local WINDUP = { 0.52, 0.67, 0.83, 1.02, 1.24, 1.5, 1.75, 1.98 }
local EXTRA: { [string]: number } = { Normal = 0, Silver = 0.1, Golden = 0.2, Diamond = 0.33, Rainbow = 0.5 }
local SHOWN = 1.6 -- seconds the creature is on stage, including its swim to the diver

local function sat(t: number): number
	return math.clamp(t, 0, 1)
end
local function ease(t: number): number
	t = sat(t)
	return t * t * (3 - 2 * t)
end
local function out(t: number): number
	return 1 - (1 - sat(t)) ^ 3
end
local function polar(a: number): Vector3
	return X * cos(a) + Y * sin(a)
end
local function flat(a: number): Vector3
	return X * cos(a) + Z * sin(a)
end

local HatchMoves = {}

function HatchMoves.plan(egg: string, rarity: string, mutation: string): Plan
	local tier = (TIER :: any)[rarity] or 1
	local hit = WINDUP[tier] + (EXTRA[mutation] or 0)
	return { egg = egg, tier = tier, mutation = mutation, hit = hit, finish = hit + SHOWN }
end

type Beat = { t: number, a: number, k: number, d: number, pop: number, force: number, fade: number }
type Move = (pen: Pen, b: Beat, pose: Pose) -> ()

local moves: { [string]: Move } = {}

-- Bounces twice, squashing on the sand, then a sunburst.
function moves.SunstripeEgg(pen, b, pose)
	local hop = math.abs(sin(b.a * pi * 2)) * (0.5 + 0.6 * b.a) * (if b.d < 0 then 1 else 0)
	pose.at += Y * hop
	pose.squash = if b.d < 0 then 0.17 * cos(b.a * pi * 4) * -ease(b.a * 6) else 0
	pose.tilt = 0.17 * sin(5 * pi * b.a)
	local r = 1.75 + 0.35 * b.k + b.pop * 2.7
	for i = 0, 11 do
		local way = polar(i * pi / 6 + 0.32 * b.k + b.pop * 0.35)
		local long = i % 2 == 0
		pen.line(pose.at + way * r - Z * 0.6, pose.at + way * (r + (if long then 2.3 else 1.2) * (0.4 + 0.6 * b.k + 0.5 * b.pop)) - Z * 0.6, if long then 0.95 else 0.6, 0.03, 1 + i % 2, b.force)
	end
	pen.ring(pose.at - Z * 0.65, X, Y, r - 0.16, b.k, 0.05, 0.13, 1, b.force)
end

-- Sways inside a ring of tentacles, which close over it and then throw it open.
function moves.AnemoneEgg(pen, b, pose)
	pose.tilt = 0.43 * sin(2 * pi * b.a)
	pose.at += X * (0.6 * sin(b.a * 2 * pi)) + Y * 0.3 * b.k
	local arms = if pen.lite then 6 else 9
	local steps = if pen.lite then 4 else 6
	for i = 1, arms do
		local way = flat(i * 2 * pi / arms + 0.35)
		local last: Vector3? = nil
		for j = 0, steps do
			local x = j / steps
			local lean = 1.5 + x * (0.35 + b.pop * 2.6) - 0.75 * x * x * b.k * (1 - b.pop)
			local p = Y * pen.floor + way * lean + (X * sin(5 * x + b.t * 6 + i) + Z * cos(4 * x + b.t * 5 + i * 2)) * 0.3 * x
				+ Y * x * (0.4 + 4.6 * b.k - 2.2 * b.pop)
			if last then
				pen.line(last, p, 0.36 * (1 - x + 1 / steps) + 0.06, 0.36 * (1 - x) + 0.06, 1 + i % 2, b.force)
			end
			last = p
		end
		pen.ring(last :: Vector3, X, Y, 0.11, 0, 0, 0.22, 2, b.force, 3)
	end
end

-- Trembles while coral climbs up both sides, a branch at a time.
function moves.CoralEgg(pen, b, pose)
	pose.tilt = 0.2 * sin(b.a * 5 * pi)
	pose.at += Y * 0.7 * b.k
	for s = 1, if pen.lite then 2 else 4 do
		local side = if s % 2 == 0 then 1 else -1
		local deep = if s > 2 then -1.5 else -0.2
		local p = V(side * (if s > 2 then 0.5 else 1.1), pen.floor, deep)
		for i = 1, 6 do
			local g = ease(6 * b.a - i + 1)
			local spread = 0.42 + 0.3 * sin(i * 4 + s) + 0.35 * b.pop
			local q = p + V(side * spread, 0.74, -0.04) * g
			pen.line(p, q, 0.42 - i * 0.045, 0.4 - (i + 1) * 0.045, 1, b.force * g)
			local tip = q + V(side * (if i % 2 == 0 then 1 else -0.8) * 0.72, 0.6, 0.1) * g
			pen.line(q, tip, 0.24, 0.12, if i % 2 == 0 then 2 else 1, g * b.force)
			if g > 0.6 then
				pen.ring(tip, X, Y, 0.08 + 0.05 * b.pop, 0, 0, 0.17, 2, b.force * g, 3)
			end
			p = q
		end
	end
end

-- Turns once under a scallop fan with a pearl on each rib.
function moves.ShellEgg(pen, b, pose)
	pose.spin = pi * 2 * b.k
	pose.at += Y * 0.75 * b.k
	pose.swirl = 1.2
	local half = if pen.lite then 3 else 5
	local base = V(0, pen.floor + 0.3, -1)
	local last: Vector3? = nil
	for j = -half, half do
		local turn = j / half
		local way = polar(pi / 2 + turn * 1.18 * (0.15 + 0.85 * b.k + 0.3 * b.pop))
		local tip = base + way * (6.3 - 1.7 * turn * turn) * (0.25 + 0.75 * b.k) * (1 + 0.12 * b.pop)
		pen.line(base, tip, 0.05, 0.3, 1 + (j % 2), b.force)
		if last then
			local mid = (last + tip) / 2 + way * 0.35
			pen.line(last, mid, 0.17, 0.2, 1, b.force)
			pen.line(mid, tip, 0.2, 0.17, 1, b.force)
		end
		last = tip
		pen.ring(tip, X, Y, 0.13, 0, 0, 0.27, 2, b.force, 3)
	end
end

-- Darts side to side on wings of lightning.
function moves.StingEgg(pen, b, pose)
	local dart = if b.d < 0 then ease(b.a * 4) else 0
	pose.tilt = 0.5 * sin(4 * pi * b.a) * dart
	pose.at += X * (sin(4 * pi * b.a) * 1 * dart) + Y * 1.1 * b.k
	local steps = if pen.lite then 6 else 10
	local jump = math.floor(b.t * 22)
	for side = -1, 1, 2 do
		for j = 1, 3 do
			local last = pose.at + V(side * 0.9, (j - 2) * 0.4, -0.5)
			for i = 1, steps do
				local x = i / steps
				local wing = (0.5 + 0.55 * sin(x * pi * 1.7 + b.t * 7)) * x * 3.1
				local jag = (if i % 2 == 0 then 0.42 else -0.42) * (0.6 + 0.4 * sin(jump * 7 + i * 3 + j))
				local p = pose.at + V(side * (0.9 + x * (3.6 + 2.2 * b.k + 1.6 * b.pop)), wing + (j - 2) * (0.4 + 0.7 * x) + jag, -0.5 - x * 0.8)
				pen.line(last, p, 0.3 * (1.12 - x), 0.3 * (1.02 - x), 1 + j % 2, b.force)
				last = p
			end
		end
	end
end

-- Spins up while a gold crown comes down over it, then wears it as a halo.
function moves.CrownEgg(pen, b, pose)
	pose.spin = 4 * pi * b.k
	pose.at += Y * 0.9 * b.k
	pose.swirl = 2
	local high = 6.2 - 3.1 * b.k + b.pop * 1.9 + pose.at.Y * 0.4
	local wide = 2.3 + b.pop * 0.9
	local points = if pen.lite then 5 else 7
	for i = 0, points * 2 - 1 do
		local function point(n: number): Vector3
			return Y * (high + (n % 2) * 1.35) + flat(n * pi / points + b.t * 1.6) * (wide + (n % 2) * 0.28)
		end
		pen.line(point(i), point(i + 1), 0.24, 0.24, 1, b.force)
		if i % 2 == 1 then
			pen.ring(point(i), X, Y, 0.1, 0, 0, 0.24, 2, b.force, 3)
		end
	end
	pen.ring(Y * high, X, Z, wide, 0, 0, 0.32, 2, b.force)
	pen.ring(Y * (high + 0.34), X, Z, wide + 0.04, 0, 0, 0.18, 1, b.force)
end

-- Six turning diamonds close in, feed light into it, then fly apart.
function moves.PrismEgg(pen, b, pose)
	pose.spin = pi * 4 * b.k
	pose.at += Y * 1.15 * b.k
	pose.swirl = 3
	for j = 0, 5 do
		local turn = b.t * 2 + j * pi / 3
		local way = polar(turn)
		local at = pose.at + way * (4.6 - 1.7 * b.k + 2.1 * b.pop) - Z * 0.5
		local u, v = polar(turn * 1.6) * 0.72, polar(turn * 1.6 + pi / 2) * 1.12
		local key = 1 + j % 2
		pen.line(at + u, at + v, 0.2, 0.2, key, b.force)
		pen.line(at + v, at - u, 0.2, 0.2, key, b.force)
		pen.line(at - u, at - v, 0.2, 0.2, key, b.force)
		pen.line(at - v, at + u, 0.2, 0.2, key, b.force)
		pen.line(at - u, at + u, 0.09, 0.09, 3, b.force)
		pen.line(at - way * 1, pose.at + way * 1.4 - Z * 0.5, 0.05, 0.3, key, b.force * ease((b.a - 0.55) / 0.4))
	end
end

-- The second beat grows with rarity. Secret and Divine are samples; no egg uses them.
local function burst(pen: Pen, n: number, b: Beat, at: Vector3)
	local f = 1 - ease(b.d / 0.84)
	local r = 0.45 + b.pop * 4
	for i = 1, math.min(1 + n // 2, 4) do -- waves over the sand
		local x = out((b.d - (i - 1) * 0.07) / (0.55 + 0.05 * n))
		if x > 0 then
			pen.ring(Y * (pen.floor + 0.12 + i * 0.02), X, Z, 1 + x * (2.6 + n * 0.85), i, 0.04, 0.5 * (1 - x) + 0.08, 1 + i % 2, 1 - x)
		end
	end
	if n <= 2 then
		for j = 1, 5 + n * 3 do -- bubbles
			local p = at + polar(j * 2.4) * r * (0.75 + 0.25 * sin(j * 5)) + Y * (b.pop * 0.8)
			pen.ring(p, X, Y, 0.12 + j % 3 * 0.09, 0, 0, 0.08, 1 + j % 2, f, 3)
		end
	elseif n == 3 then
		for j = 1, 10 do -- spray
			local way = polar(j * pi / 5 + 0.3)
			pen.line(at + way * r, at + way * (r + 1.1 * f), 0.3, 0.03, 2, f)
		end
	elseif n == 4 then
		for s = -1, 1, 2 do -- a cross-cut
			local behind = at - Z * 1.7
			pen.line(behind - V(r, s * r, 0) * 1.25, behind, 0.02, 0.6, 2, f)
			pen.line(behind, behind + V(r, s * r, 0) * 1.25, 0.6, 0.02, 2, f)
		end
		pen.ring(at - Z * 0.4, X, Y, r, b.t * 5, 0.5, 0.2, 1, f, 3)
	elseif n == 5 then
		for j = -4, 4 do -- pillars of light
			local p = V(j * 1.25, pen.floor, -1.6)
			pen.line(p, p + Y * b.pop * (9 - math.abs(j) * 0.9), 0.42, 0.14, 1 + j % 2, f)
		end
	elseif n == 6 then
		for j = 1, 3 do -- three crossed orbits
			pen.ring(at, X * cos(b.t * 2) + Z * sin(b.t * 2), Y * cos(j * 1.05) + Z * sin(j * 1.05), r * 0.95, b.t * 3, 0.12, 0.2, 1 + j % 2, f)
		end
		for j = 1, 12 do
			local way = polar(j * pi / 6)
			pen.line(at + way * r * 0.8 - Z, at + way * (r + 2.4) - Z, 0.34, 0.02, 1 + j % 2, f)
		end
	elseif n == 7 then
		for j = 1, 5 do
			pen.ring(at, X, Y, 5 * (1 - b.pop) + j * 0.5, b.t + j, 0.6, 0.16, 2, f, 3)
		end
	else
		for j = 1, 10 do
			local way = polar(j * pi / 5)
			pen.line(at + way * r * 0.6, at + way * 7, 0.4, 0.02, 2, f)
		end
	end
end

local layers: { [string]: (pen: Pen, b: Beat, at: Vector3, strength: number) -> () } = {
	Silver = function(pen, b, at, strength) -- two crescents circling
		for i = 0, 1 do
			local phase, r = b.t * 6 + i * pi, 2.5 + i * 0.22 + b.pop * 0.9
			pen.arc(at + Z * 0.2, X, Y, r, phase, pi * 0.42, 0, 0.55, 3, strength)
			pen.arc(at + Z * 0.2, X, Y, r, phase + pi * 0.42, pi * 0.42, 0.55, 0, 3, strength)
			local tip = at + polar(phase + pi * 0.84) * r
			pen.line(tip - Y * 0.55, tip + Y * 0.55, 0.02, 0.12, 3, strength)
			pen.line(tip - X * 0.4, tip + X * 0.4, 0.02, 0.12, 3, strength)
		end
	end,
	Golden = function(pen, b, _, strength) -- a shower of gold
		for i = 1, if pen.lite then 11 else 20 do
			local fall = (i * 1.69 - b.t * 7) % 7.4
			local p = V(4.4 * sin(i * 31), fall + pen.floor + 0.2, -1.1 - 1.5 * math.abs(sin(i * 17)))
			pen.line(p, p + Y * 1.15, 0.38, 0.03, if i % 3 == 0 then 10 else 3, strength * sat(fall * 1.5))
		end
	end,
	Diamond = function(pen, b, at, strength) -- two square frames turning against each other
		for j = 0, 1 do
			local turn = pi / 2 + (1 - 2 * j) * b.a * 1.5 * pi
			local r = 2.9 + j * 0.8 + b.pop * 0.9
			for i = 0, 3 do
				local p, q = at + polar(turn + i * pi / 2) * r, at + polar(turn + (i + 1) * pi / 2) * r
				pen.line(p - Z * 0.6, q - Z * 0.6, 0.24, 0.24, if j == 0 then 3 else 10, strength)
				pen.line(p - Z * 0.6 - polar(turn + i * pi / 2) * 0.3, p - Z * 0.6 + polar(turn + i * pi / 2) * 0.75, 0.34, 0.02, 3, strength)
			end
		end
	end,
	Rainbow = function(pen, b, _, strength) -- six ribbons wound into a cage
		local steps = if pen.lite then 4 else 7
		for j = 0, 5 do
			local last: Vector3? = nil
			for i = 0, steps do
				local x = i / steps
				local p = flat(x * 3.6 + b.t * 4 + j * pi / 3) * (2.45 + 0.35 * sin(x * pi) + b.pop * 1.3) + Y * (pen.floor + 0.2 + x * 5.6 * (0.3 + 0.7 * b.k))
				if last then
					-- Once the creature is out, the ribbons open at the front so they never cross its face.
					local front = sat((last.Z + p.Z) / 2) * sat(b.pop * 6)
					pen.line(last, p, 0.28 * sin((i - 1) / steps * pi) + 0.06, 0.28 * sin(x * pi) + 0.06, 4 + j, strength * (1 - front))
				end
				last = p
			end
		end
	end,
}

function HatchMoves.sample(plan: Plan, t: number, pen: Pen): Pose
	local d = t - plan.hit
	local a = sat(t / plan.hit)
	local fade = 1 - ease((d - 0.13) / 0.74)
	local b: Beat = { t = t, a = a, k = ease(a), d = d, pop = out(d / 0.72), force = ease(a * 3) * fade, fade = fade }
	local pose: Pose = { at = Vector3.zero, tilt = 0, spin = 0, squash = 0, pop = b.pop, swirl = 0 }
	local move = moves[plan.egg]
	if move then
		move(pen, b, pose)
	end
	if d >= 0 then
		burst(pen, plan.tier, b, pose.at + Y * b.pop)
	end
	local layer = layers[plan.mutation]
	if layer then
		layer(pen, b, pose.at + Y * b.pop, ease(a * 2.2) * (1 - ease((d - 0.35) / 0.75)))
	end
	return pose
end

return HatchMoves
