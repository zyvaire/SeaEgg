--!strict
-- Pure visual transforms. root is the GLB Body node origin BEFORE any recentering.
-- Supply a -Z facing world frame. Return values use raw GLB local coordinates.
-- Cache each part's rest offset from its node origin once. Multiply the posed
-- node by that offset to recover a recentered imported MeshPart's CFrame.
local Pose = {}
local TAU = math.pi * 2
local function step(x: number, y: number, z: number, scale: number)
	return CFrame.new(x*scale,y*scale,z*scale)
end

function Pose.sample(root: CFrame, width: number, seconds: number, strength: number, out: {[string]:CFrame})
	local scale = width / 30
	local a = seconds * TAU / 4
	local w = math.clamp(strength, 0, 1)
	local body = root * CFrame.Angles(0,math.pi,0) * step(0,.29*math.sin(a)*w,0,scale)
	out.Body = body
	for _, side in {"L","R"} do
		local sign = if side == "L" then -1 else 1
		local wing = body * step(3*sign,-.05,-.05,scale) * CFrame.Angles(0,0,sign*.14*math.sin(a)*w)
		out[side.."Wing"] = wing
		out[side.."Tip"] = wing * step(5.88*sign,.586964,-1.29213,scale) * CFrame.Angles(0,0,sign*.20*math.sin(a-.82)*w)
	end
	local tail = body
	for i, height in {0,.183333,.55} do
		tail = tail * step(0,height,if i==1 then -5.05 else -4,scale) * CFrame.Angles(0,.145*math.sin(a-i*1.1)*w,0)
		out["Tail"..i] = tail
	end
	out.MoonHalo = body * step(-2.5,2.72,-8,scale) * CFrame.Angles(0,0,.55)
	out.LeftWake = out.LTip * step(-6.12,4.66304,-2.00787,scale)
	out.RightWake = out.RTip * step(6.12,4.66304,-2.00787,scale)
end

-- Orbit centers for six crystals and three arc paths. Pass 0, -1 or 1 for strand.
function Pose.orbit(body: CFrame, width: number, angle: number, strand: number): CFrame
	local y = 1.89+3.94*math.sin(angle)+1.45*math.cos(angle)+strand*.48*math.sin(4*angle)
	return body * step(18.1*math.cos(angle),y,-9*math.sin(angle),width/30) * CFrame.Angles(0,6*angle,0)
end
return Pose
