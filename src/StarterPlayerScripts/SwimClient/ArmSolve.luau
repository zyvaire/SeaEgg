--!strict
-- Puts a palm on a surface with an R15 arm. Everything is in the UpperTorso's space, read from the avatar's own
-- joints, so any body scale works. Bones never stretch: a point out of reach only points the arm at it.
export type Arm = {
	shoulder: any, -- AnimationConstraint or Motor6D; both expose Transform
	elbow: any,
	wrist: any,
	sign: number, -- 1 right, -1 left
	a: CFrame, b: CFrame, -- shoulder: on the torso, on the upper arm
	c: CFrame, d: CFrame, -- elbow
	e: CFrame, g: CFrame, -- wrist: on the forearm, on the hand
	upper: Vector3, -- shoulder to elbow, straight arm
	lower: Vector3, -- elbow to wrist
	thick: number, -- half the forearm's width
	flat: boolean, -- blocky hands touch with their end, long hands with their inner side
	palm: Vector3, -- wrist to palm, on the hand
	reach: number,
}
export type Pose = {
	shoulder: CFrame, elbow: CFrame, wrist: CFrame,
	elbowAt: Vector3, wristAt: Vector3, palmAt: Vector3,
	short: number, -- studs the palm misses by
	bend: number, -- radians the wrist is bent
	flex: number, -- radians the elbow is bent
}

local ArmSolve = {}

-- Where a joint sits on its two parts.
function ArmSolve.frames(joint: any): (CFrame?, CFrame?)
	if not joint or not joint.Parent then
		return nil, nil
	elseif joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	elseif joint.Attachment0 and joint.Attachment1 then
		return joint.Attachment0.CFrame, joint.Attachment1.CFrame
	end
	return nil, nil
end

local frames = ArmSolve.frames

local function handOf(wrist: any): BasePart?
	local part = if wrist:IsA("Motor6D") then wrist.Part1 else wrist.Attachment1.Parent
	return if part and part:IsA("BasePart") then part else nil
end

-- Nil while the avatar is still streaming in, or for a rig without elbows.
function ArmSolve.read(joints: { [string]: any }, side: string): Arm?
	local shoulder, elbow, wrist = joints[side .. "Shoulder"], joints[side .. "Elbow"], joints[side .. "Wrist"]
	local a, b = frames(shoulder)
	local c, d = frames(elbow)
	local e, g = frames(wrist)
	if not (a and b and c and d and e and g) then
		return nil
	end
	local hand = handOf(wrist)
	if not hand then
		return nil
	end
	local sign = if side == "Right" then 1 else -1
	local upper, lower = (b:Inverse() * c).Position, (d:Inverse() * e).Position
	if upper.Magnitude < 0.05 or lower.Magnitude < 0.05 then
		return nil
	end
	local size = hand.Size
	local flat = size.Y < 0.7 * math.max(size.X, size.Z)
	local face = if flat then Vector3.new(0, -size.Y / 2, 0) else Vector3.new(-sign * size.X / 2, -size.Y * 0.12, 0)
	return {
		shoulder = shoulder, elbow = elbow, wrist = wrist, sign = sign,
		a = a, b = b, c = c, d = d, e = e, g = g,
		upper = upper, lower = lower,
		thick = math.min(size.X, size.Z) / 2,
		flat = flat, palm = face - g.Position,
		reach = upper.Magnitude + lower.Magnitude,
	}
end

local function align(from: Vector3, to: Vector3): CFrame
	local u, v = from.Unit, to.Unit
	local axis = u:Cross(v)
	if axis.Magnitude < 1e-4 then
		if u:Dot(v) > 0 then
			return CFrame.identity
		end
		return CFrame.fromAxisAngle(u:Cross(if math.abs(u.X) < 0.9 then Vector3.xAxis else Vector3.yAxis).Unit, math.pi)
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(u:Dot(v), -1, 1)))
end

local function basis(first: Vector3, second: Vector3): CFrame
	local x = first.Unit
	local z = x:Cross(second).Unit
	return CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
end

-- `point` is on the surface and `normal` points out of it, toward the hand.
function ArmSolve.solve(arm: Arm, point: Vector3, normal: Vector3): Pose
	local from = arm.a.Position
	local l1, l2 = arm.upper.Magnitude, arm.lower.Magnitude
	-- Where the wrist must be, and where the elbow would like to be so the wrist hardly bends.
	local wrist: Vector3, wish: Vector3
	local held = CFrame.identity
	if arm.flat then
		wrist = point + normal * arm.palm.Magnitude
		wish = wrist + normal * l2
	else
		local along = point - from
		along -= normal * along:Dot(normal)
		local fingers = if along.Magnitude > 0.05 then along.Unit else normal:Cross(Vector3.xAxis).Unit
		local x = normal * arm.sign
		held = CFrame.fromMatrix(Vector3.zero, x, -fingers, x:Cross(-fingers))
		wrist = point - held * arm.palm
		wish = wrist - fingers * l2 + normal * 0.3
	end
	local delta = wrist - from
	local far = math.max(delta.Magnitude, 1e-3)
	local axis = delta / far
	local dist = math.clamp(far, math.abs(l1 - l2) + 0.02, (l1 + l2) * 0.965) -- never quite straight
	local side = (wish - from) - axis * (wish - from):Dot(axis)
	-- Out to the side and a little back, never across the chest.
	local out = Vector3.new(arm.sign, -0.3, 0.35)
	out -= axis * out:Dot(axis)
	side = (if side.Magnitude > 1e-3 then side.Unit else Vector3.zero) + out * 0.35
	side = if side.Magnitude > 1e-3 then side.Unit else out.Unit
	local along = (dist * dist + l1 * l1 - l2 * l2) / (2 * dist)
	local first = axis * along + side * math.sqrt(math.max(0, l1 * l1 - along * along))
	local second = axis * dist - first

	-- The elbow is a hinge: find how far it closes, then roll the upper arm so that it closes toward the hand.
	local turn = (arm.b:Inverse() * arm.c).Rotation
	local u = turn:Inverse() * arm.upper.Unit
	local l = arm.lower.Unit
	local B, C = u.Y * l.Y + u.Z * l.Z, u.Z * l.Y - u.Y * l.Z
	local size = math.max(1e-4, math.sqrt(B * B + C * C))
	local want = first.Unit:Dot(second.Unit) - u.X * l.X
	local angle = math.atan2(C, B) + math.acos(math.clamp(want / size, -1, 1))
	local hinge = CFrame.Angles(angle, 0, 0)
	local inTorso = arm.a.Rotation:Inverse()
	local shoulder = basis(inTorso * first, inTorso * second) * basis(arm.upper, turn * hinge * l):Inverse()
	local need = turn:Inverse() * (shoulder:Inverse() * (inTorso * second))
	local elbow = align(hinge * l, need) * hinge

	local forearm = arm.a.Rotation * shoulder * turn * elbow * arm.d.Rotation:Inverse() * arm.e.Rotation
	local rest = forearm * arm.g.Rotation:Inverse()
	local hand = if arm.flat then align(rest * -Vector3.yAxis, -normal) * rest else held
	local bend = math.acos(math.clamp((rest * -Vector3.yAxis):Dot(hand * -Vector3.yAxis), -1, 1))
	local wristAt = from + first + second
	return {
		shoulder = shoulder,
		elbow = elbow,
		wrist = forearm:Inverse() * hand * arm.g.Rotation,
		elbowAt = from + first,
		wristAt = wristAt,
		palmAt = wristAt + hand * arm.palm,
		short = math.abs(far - dist),
		bend = bend,
		flex = math.acos(math.clamp(first.Unit:Dot(second.Unit), -1, 1)),
	}
end

function ArmSolve.apply(arm: Arm, pose: Pose, amount: number)
	arm.shoulder.Transform = arm.shoulder.Transform:Lerp(pose.shoulder, amount)
	arm.elbow.Transform = arm.elbow.Transform:Lerp(pose.elbow, amount)
	arm.wrist.Transform = arm.wrist.Transform:Lerp(pose.wrist, amount)
end

return ArmSolve
