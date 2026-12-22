--!strict
-- The imported rig is anchored. The same server Body drives both designs.
local Pose = {}
function Pose.bind(model: Model)
	local pieces: {[string]: MeshPart} = {}
	for _, name in {"Body","Eyes","Bite","Tail","WingL","WingR","Lids"} do
		local part = model:FindFirstChild(name,true)
		assert(part and part:IsA("MeshPart"), name)
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false,false,false
		pieces[name] = part
	end
	local manta = model.Name == "MoonManta"
	local origin = pieces.Body.Position
	local front = (pieces.Eyes.Position-pieces.Tail.Position)*Vector3.new(1,0,1)
	assert(front.Magnitude > 0.01, "Import rig with separate mesh centres")
	local frame = CFrame.lookAt(origin,origin+front)
	local base: {[string]: CFrame} = {}
	for key, part in pieces do base[key] = frame:ToObjectSpace(part.CFrame) end
	local unit = pieces.Body.Size.X / (if manta then 2.86 else 3.82)
	-- The server body rests 7.9 studs above the sand to suit King Puffer. Asleep, these two lie lower.
	local rest = unit * (if manta then 1.42 else 0.72)
	local sunk, drawn = rest, os.clock()
	return function(at: CFrame,t: number,alert: number,open: boolean,lunge: number)
		local a = math.clamp(alert,0,1)
		local surge = math.sin(t*math.pi*4)
		local wave = math.sin(t*math.pi)
		local now = os.clock()
		sunk += (rest*(1-a)^2-sunk)*(1-math.exp(-5*(now-drawn)))
		drawn = now
		local body = at*CFrame.new(0,0.26*wave-sunk,-lunge*1.6)*CFrame.Angles(0.036*wave,0,0.039*wave)
		for key, part in pieces do
			local offset = base[key]
			local hidden = (key=="Eyes" and a<=0.22) or (key=="Lids" and a>0.22) or (key=="Bite" and not open)
			part.LocalTransparencyModifier = if hidden then 1 else 0
			if hidden then continue end
			if key=="WingL" or key=="WingR" then
				local side = math.sign(offset.X)
				local hinge = Vector3.new(side*unit*0.92,0,0)
				local flap = if manta then (0.07+0.14*a)*wave+0.23*a*surge else 0.05*wave+0.22*a
				local fold = if manta then 0 else (1-a)*0.53+0.1*surge
				offset = CFrame.new(hinge)*CFrame.Angles(0,-side*fold,side*flap)*CFrame.new(-hinge)*offset
			elseif key=="Tail" then
				local hinge = Vector3.new(0,0,unit*1.2)
				offset = CFrame.new(hinge)*CFrame.Angles(0,0.14*wave+0.28*a*surge,0)*CFrame.new(-hinge)*offset
			end
			part.CFrame = body*offset
		end
	end
end
return Pose
