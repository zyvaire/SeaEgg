--!nonstrict
-- Client-only choreography. No writes to the diver's assembly, item welds, inventory or remotes.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Gui = game:GetService("GuiService")
local Prompts = game:GetService("ProximityPromptService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Models = require(shared:WaitForChild("ItemModels"))
local Sizes = require(shared:WaitForChild("SizeConfig"))
local Motion = require(script.Parent.EggMotion)
local H = {}
local states, snapshots, gestures, spent = {}, {}, {}, {}
local reach
local function quiet()
	local mode = Players.LocalPlayer:GetAttribute("SeaEggHatchFX")
	return Gui.ReducedMotionEnabled or mode=="Reduced" or mode=="Off"
end
Prompts.PromptButtonHoldBegan:Connect(function(prompt, player)
	if player and player~=Players.LocalPlayer then return end
	local model = prompt:FindFirstAncestorOfClass("Model")
	if model and model:HasTag("SeaEggWildEgg") then
		reach = {prompt=prompt, model=model, start=os.clock()}
	end
end)
local function stop(prompt)
	local old=reach
	if old and old.prompt==prompt and not old.ended then
		old.ended=os.clock()
		task.delay(0.18,function() if reach==old then reach=nil end end)
	end
end
Prompts.PromptButtonHoldEnded:Connect(stop)
Prompts.PromptHidden:Connect(stop)

-- Solve each R15 arm from its actual shoulder, elbow and wrist frames. Keep the
-- elbow outboard. A distant target only changes reach direction, never limb length.
local function frames(joint)
	if not joint or not joint.Parent then return end
	if joint:IsA("Motor6D") then return joint.C0, joint.C1 end
	if joint.Attachment0 and joint.Attachment1 then
		return joint.Attachment0.CFrame, joint.Attachment1.CFrame
	end
end
local function align(a,b)
	local u,v=a.Unit,b.Unit
	local axis=u:Cross(v)
	if axis.Magnitude<0.0001 then
		return if u:Dot(v)>0 then CFrame.identity else CFrame.fromAxisAngle(u:Cross(if math.abs(u.X)<0.9 then Vector3.xAxis else Vector3.yAxis).Unit,math.pi)
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(u:Dot(v),-1,1)))
end
local function arm(joints,side,sign,target,amount,open)
	local shoulder,elbow,wrist=joints[side.."Shoulder"],joints[side.."Elbow"],joints[side.."Wrist"]
	local a,b=frames(shoulder)
	local c,d=frames(elbow)
	local e=frames(wrist)
	if not a or not c or not e then return end
	if shoulder:IsA("AnimationConstraint") and elbow:IsA("AnimationConstraint") and wrist:IsA("AnimationConstraint") then
		if shoulder.Attachment1.Parent~=elbow.Attachment0.Parent or elbow.Attachment1.Parent~=wrist.Attachment0.Parent then return end
	end
	-- A streamed-in avatar may still have only part of its R15 chain.
	if shoulder:IsA("Motor6D") and elbow:IsA("Motor6D") and wrist:IsA("Motor6D") and (not shoulder.Part1 or shoulder.Part1~=elbow.Part0 or elbow.Part1~=wrist.Part0) then return end
	local upper=b:Inverse()*c
	local lower=d:Inverse()*e
	local l1,l2=upper.Position.Magnitude,lower.Position.Magnitude
	local delta=target-a.Position
	if math.min(l1,l2,delta.Magnitude)<0.02 then return end
	local axis=delta.Unit
	local pole=Vector3.new(sign,-0.35,0.68)
	local bend=pole-axis*axis:Dot(pole)
	if bend.Magnitude<0.001 then return end
	local dist=math.clamp(delta.Magnitude,math.abs(l1-l2)+0.005,l1+l2-0.005)
	local along=(dist*dist+l1*l1-l2*l2)/(2*dist)
	local toElbow=axis*along+bend.Unit*math.sqrt(math.max(0,l1*l1-along*along))
	local rot=align(upper.Position,a:VectorToObjectSpace(toElbow))
	local joint=a*rot*upper
	local flex=align(lower.Position,joint:VectorToObjectSpace(axis*dist-toElbow))
	shoulder.Transform=shoulder.Transform:Lerp(rot,amount)
	elbow.Transform=elbow.Transform:Lerp(flex,amount)
	wrist.Transform=wrist.Transform:Lerp(CFrame.Angles(0.12,sign*(0.24+open*0.32),sign*0.15),amount)
end
local function hands(joints,point,height,amount,open)
	local width=math.min(1.53,height*0.355)+0.26*open
	for side,sign in pairs({Left=-1,Right=1}) do
		local wrist=point+Vector3.new(sign*width,-height*0.19,height*0.14)
		arm(joints,side,sign,wrist,amount,open)
	end
end
local function remember(s)
	if not s.copy.Parent then return end
	local record={pivot=s.copy:GetPivot(), scale=s.copy:GetScale()}
	snapshots[s.key]=record
	task.delay(0.6,function()
		if snapshots[s.key]==record then snapshots[s.key]=nil end
	end)
end
function H.clear(character)
	local s=states[character]
	if s then
		remember(s)
		s.copy:Destroy()
		for part,old in pairs(s.hidden) do
			if part.Parent then part.LocalTransparencyModifier=old end
		end
		states[character]=nil
	end
end
function H.released(model)
	local key=model and model:GetAttribute("EggKey")
	return key~=nil and spent[key]~=nil
end
local function mask(model,old)
	for _,part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			if old then old[part]=part.LocalTransparencyModifier end
			part.LocalTransparencyModifier=1
		end
	end
end
local function start(character,model,key,torso)
	local kind,size=model:GetAttribute("EggKind"),model:GetAttribute("EggSize")
	if not kind or not size or not model.PrimaryPart then return end
	local copy=Models.egg(kind,size)
	copy.Name="LocalSwimEgg"
	local full=copy:GetScale()
	local height=Sizes.ById[size].carryHeight
	local carry=full*height/copy:GetExtentsSize().Y
	local source=model:GetAttribute("EggSource")
	local elapsed=workspace:GetServerTimeNow()-(model:GetAttribute("LiftTime") or 0)
	local age=if source and elapsed<0.8 then math.clamp(elapsed,0,0.1) else 1
	local previous=snapshots[key]
	if previous and not source then age=1 end
	local s={model=model,key=key,copy=copy,height=height,full=full,carry=carry,
		age=age,source=source,lean=0,climb=0,amount=if (previous or (source and character==Players.LocalPlayer.Character)) then 1 else 0,
		hidden={},hum=character:FindFirstChildOfClass("Humanoid"),torso=torso,localGrip=Motion.grip(height,0,0,0,0)}
	states[character]=s
	mask(model,s.hidden)
	return s
end
local function draw(s)
	local progress=Motion.ease(s.age/0.36)
	local copy=s.copy
	local scale=s.full+(s.carry-s.full)*progress
	if math.abs(copy:GetScale()-scale)>0.0001 then copy:ScaleTo(scale) end
	local center=s.torso.CFrame*s.localGrip
	if s.source and progress<1 then
		local initial=s.source*CFrame.new(0,copy.PrimaryPart.Size.Y/2*s.full/scale,0)
		center=Motion.arc(initial,center,s.age/0.36,0.38)
	end
	copy:PivotTo(center*CFrame.new(0,-copy.PrimaryPart.Size.Y/2,0))
	copy.Parent=workspace
end
-- Follow the rendered torso after joint transforms have been applied.
Run:BindToRenderStep("SeaEggCarryVisual",Enum.RenderPriority.Character.Value+2,function()
	for character,s in pairs(states) do
		if s.torso.Parent and s.model.Parent and s.copy.PrimaryPart and s.hum and s.hum.Health>0 then
			draw(s)
			for part in pairs(s.hidden) do
				if part.Parent then part.LocalTransparencyModifier=1 end
			end
		else
			H.clear(character)
		end
	end
end)
function H.pose(character,held,joints,dt,phase,effort)
	local torso=character:FindFirstChild("UpperTorso")
	local s=states[character]
	local key=held and held:GetAttribute("EggKey")
	if s and s.model~=held then H.clear(character) s=nil end
	if not torso or quiet() or not workspace.CurrentCamera or
		(torso.Position-workspace.CurrentCamera.CFrame.Position).Magnitude>155 then
		if s then H.clear(character) end
		return
	end
	if key and not spent[key] then
		if not s then s=start(character,held,key,torso) end
		if not s then return end
		s.age+=dt
		local f=1-math.exp(-dt*8)
		local v=torso.CFrame:VectorToObjectSpace(torso.AssemblyLinearVelocity)
		s.lean+=(math.clamp(-v.X/22-torso.AssemblyAngularVelocity.Y*0.14,-1,1)-s.lean)*f
		s.climb+=(math.clamp(torso.AssemblyLinearVelocity.Y/15,-1,1)-s.climb)*f
		s.amount=math.min(1,s.amount+dt*6)
		local target=Motion.grip(s.height,phase,effort,s.lean,s.climb)
		s.localGrip=s.localGrip:Lerp(target,1-math.exp(-dt*13))
		local point=s.localGrip.Position
		if s.source and s.age<0.36 then
			local from=torso.CFrame:PointToObjectSpace(s.source.Position+Vector3.yAxis*s.height*0.5)
			point=from:Lerp(point,Motion.ease(s.age/0.36))
		end
		hands(joints,point,s.height,s.amount,1-Motion.ease(s.age/0.31))
		if joints.Waist then joints.Waist.Transform*=CFrame.Angles(-0.04*(s.height-2),0,s.lean*0.065) end
		return
	end
	if held and not spent[key] then return end
	local g=gestures[character]
	if g then
		local u=(os.clock()-g.start)/g.duration
		local out=Motion.ease(u/0.52)
		local to=torso.CFrame:PointToObjectSpace(g.goal)
		local from=Motion.grip(g.height,phase,effort,0,0).Position
		hands(joints,from:Lerp(to,out),g.height,1-Motion.ease((u-.38)/.69),out)
	elseif character==Players.LocalPlayer.Character and reach and reach.model.Parent then
		local part=reach.model.PrimaryPart
		if part then
			local amount=Motion.ease((os.clock()-reach.start)/0.38)
			if reach.ended then amount*=1-Motion.ease((os.clock()-reach.ended)/0.18) end
			hands(joints,torso.CFrame:PointToObjectSpace(part.Position),2.5,amount,1)
			if joints.Waist then joints.Waist.Transform*=CFrame.Angles(-0.21*amount,0,0) end
		end
	end
end
function H.land(h)
	local key=h.eggKey
	if not key or quiet() then return end
	local player=Players:GetPlayerByUserId(h.owner)
	local char=player and player.Character
	local state=char and states[char]
	local original=char and char:FindFirstChild("HeldItem")
	if state and state.key==key then H.clear(char) end
	local last=snapshots[key]
	local match=original and original:GetAttribute("EggKey")==key
	if not last and not match then return end
	local from=if last then last.pivot else original:GetPivot()
	local scale=if last then last.scale else original:GetScale()
	local egg=Models.egg(h.egg,h.size)
	game:GetService("Debris"):AddItem(egg,1.5)
	local full=egg:GetScale()
	local height=Sizes.ById[h.size].carryHeight
	local duration=Motion.duration((from.Position-h.at.Position).Magnitude,height)
	local token={start=os.clock(),duration=duration,height=height,goal=h.at.Position+Vector3.yAxis*height/2}
	spent[key]=token
	task.delay(2,function() if spent[key]==token then spent[key]=nil end end)
	if match then mask(original,nil) end
	if char then
		gestures[char]=token
		task.delay(duration*1.1,function() if gestures[char]==token then gestures[char]=nil end end)
	end
	local half=egg.PrimaryPart.Size.Y*0.5
	local a=from*CFrame.new(0,half*scale/full,0)
	local b=h.at*CFrame.new(0,half,0)
	local distance=(a.Position-b.Position).Magnitude
	local lift=math.clamp(distance*0.055,0.1,1.25)
	-- A long placement is a buoyant pass. Give the eye a short wake to follow.
	if distance>10 then
		local body=egg.PrimaryPart
		local left=Instance.new("Attachment",body)
		local right=Instance.new("Attachment",body)
		left.Position=Vector3.new(-0.13,0,0)
		right.Position=Vector3.new(0.13,0,0)
		local wake=Instance.new("Trail")
		wake.Attachment0,wake.Attachment1=left,right
		wake.Color=ColorSequence.new(Color3.fromRGB(174,242,255))
		wake.Transparency=NumberSequence.new(0.45,1)
		wake.WidthScale=NumberSequence.new(1,0)
		wake.Lifetime=0.11
		wake.FaceCamera=true
		wake.Parent=body
	end
	while true do
		local u=(os.clock()-token.start)/duration
		if u>=1 or not egg.PrimaryPart then break end
		local k=Motion.ease(u)
		egg:ScaleTo(scale+(full-scale)*k)
		local center=Motion.arc(a,b,u,lift)
		egg:PivotTo(center*CFrame.new(0,-egg.PrimaryPart.Size.Y/2,0))
		egg.Parent=workspace
		Run.PreRender:Wait()
	end
	egg:Destroy() -- HatchView creates the full-size egg at h.at in this same frame.
end
return H
