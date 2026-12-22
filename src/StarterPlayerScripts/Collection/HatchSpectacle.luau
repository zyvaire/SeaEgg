--!nonstrict
-- All-local, world-space VFX. Neither inventory nor the camera depends on this module.
-- One invisible anchor per hatch. Beams use cubic arcs, no external texture IDs.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local white = Color3.new(1,1,1)
local rgb = Color3.fromRGB
local tau = 2*math.pi
local cos,sin,clamp = math.cos,math.sin,math.clamp
local X,Y,Z = Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local tiers = {Common=0,Uncommon=1,Rare=2,Epic=3,Legendary=4,Mythical=5,Secret=5,Divine=5}
local rank = {Normal=0,Silver=1,Golden=2,Diamond=3,Rainbow=4,Abyssal=5}
local colours = {
 Normal={rgb(69,238,255),rgb(255,205,86)}, Silver={rgb(210,242,255),rgb(105,152,255)},
 Golden={rgb(255,177,20),rgb(255,239,120)}, Diamond={rgb(45,239,255),rgb(123,141,255)},
 Rainbow={rgb(255,61,189),rgb(38,255,222)}, Abyssal={rgb(192,55,255),rgb(26,238,255)}
}
local rarityColour = {Uncommon=rgb(65,255,167),Rare=rgb(51,154,255),Epic=rgb(191,90,255),
 Legendary=rgb(255,192,45),Mythical=rgb(255,81,178),Secret=rgb(255,55,101),Divine=rgb(255,239,151)}
local function smooth(t)
 t=clamp(t,0,1)
 return t*t*(3-2*t)
end
local function ease(t) return 1-(1-clamp(t,0,1))^3 end
local function solid(name, parent)
 local p=Instance.new("Part")
 p.Name=name
 p.Anchored=true
 p.CastShadow=false
 p.CanQuery=false
 p.CanTouch=false
 p.CanCollide=false
 p.Transparency=1
 p.Size=Vector3.one*.1
 p.Parent=parent
 return p
end
local function strip(root, tint, segments)
 local a,b=Instance.new("Attachment"),Instance.new("Attachment")
 a.Parent=root
 b.Parent=root
 local beam=Instance.new("Beam")
 beam.Attachment0=a
 beam.Attachment1=b
 beam.FaceCamera=true
 beam.Color=ColorSequence.new(tint)
 beam.LightEmission=.88
 beam.LightInfluence=0
 beam.Brightness=2
 beam.Segments=segments or 1
 beam.Enabled=false
 beam.Parent=root
 return {a=a,b=b,beam=beam}
end
local function line(s,p,q,w,v,opacity)
 local b=s.beam
 if opacity<.02 or w+v<.002 then b.Enabled=false return end
 s.a.Position=p
 s.b.Position=q
 b.Width0=w
 b.Width1=v
 b.Transparency=NumberSequence.new(1-clamp(opacity,0,1))
 b.Enabled=true
end
-- Exact end tangents for circular arcs. u and v span the plane of the ring.
local function arc(s,center,u,v,r,phase,span,w,vw,opacity)
 if opacity<.02 or r<.005 then s.beam.Enabled=false return end
 local h=phase+span
 local p=center+(u*cos(phase)+v*sin(phase))*r
 local q=center+(u*cos(h)+v*sin(h))*r
 local n=u:Cross(v).Unit
 s.a.CFrame=CFrame.fromMatrix(p,-u*sin(phase)+v*cos(phase),n)
 s.b.CFrame=CFrame.fromMatrix(q,-u*sin(h)+v*cos(h),n)
 local k=4/3*math.tan(span/4)*r
 local b=s.beam
 b.CurveSize0=k
 b.CurveSize1=k
 b.Width0=w
 b.Width1=vw
 b.Transparency=NumberSequence.new(1-clamp(opacity,0,1))
 b.Enabled=true
end
local function ring(root,c,n)
 local list={}
 for i=1,n do list[i]=strip(root,c,10) end
 return list
end
local function drawRing(list,center,u,v,r,phase,gap,width,alpha)
 for i,s in ipairs(list) do
  arc(s,center,u,v,r,phase+(i-1)*tau/#list,tau/#list-gap,width,width,alpha)
 end
end
-- Abyssal timeline is relative to the release. Fold the shell into a moving accretion disc.
-- Use the same pooled beams for infall and for the final ejecta.
local function singularity(root,orb,halo,orbit,streams,rays,bolts,rings,glints,floor,r,lite)
 local violet=rgb(131,42,255)
 local magenta=rgb(255,67,195)
 local disk={}
 for i=1,(lite and 2 or 5) do
  disk[i]=ring(root,({rgb(255,200,255),magenta,violet,rgb(114,83,255),rgb(238,87,255)})[i],4)
 end
 local rim=ring(root,white,4)
 local cracks={}
 for i=1,(lite and 4 or 8) do
  local c={}
  for k=1,4 do c[k]=strip(root,k==1 and white or (i%2==0 and magenta or violet)) end
  cracks[i]=c
 end
 local function floorFx(t,amount)
  for i,c in ipairs(cracks) do
   local angle=i*tau/#cracks+.15*sin(i*94)
   local d=X*cos(angle)+Z*sin(angle)
   local v=Z*cos(angle)-X*sin(angle)
   local p=floor
   for j,seg in ipairs(c) do
    local q=floor+(d*(j*.49+.14*sin(i*34+j*54))+v*(.26*sin(i*45+j*93)))*r
    local a=amount*(.81+.19*sin(i*3+j*2+t*12))
    line(seg,p,q,r*(5-j)*.009,r*(4-j)*.009,a)
    p=q
   end
  end
 end
 return function(seconds,right,up,dir)
  local t=seconds+2.45
  local load=smooth(t/.55)
  local grow=smooth((t-.36)/.44)
  local collapse=smooth((t-1.96)/.42)
  local s=(1-collapse)*grow
  local hold=1-smooth((t-2.25)/.18)
  local turn=t*4.6+collapse*3
  local origin=floor+Y*r*(.58+.94*grow+.068*sin(t*5)*s)
  local rad=r*(.03+.65*s+.06*sin(t*8)*s)
  local tilt=.37+.14*sin(t*3.3)
  local u=right*cos(tilt)+up*sin(tilt)
  local v=(-right*sin(tilt)+up*cos(tilt))*.34+dir*.940425
  local active=seconds<0
  local pulse=1-smooth((seconds-.12)/.55)
  floorFx(t,grow*pulse)
  local power=hold*grow
  for i,loop in ipairs(disk) do
   local rr=rad*(1.27+.22*i+.045*sin(t*6+i))
   drawRing(loop,origin,u,v,rr,turn*(.48+.2*i)+i,.05*i,r*(.098-.012*i),power*(1.04-.095*i))
  end
  drawRing(rim,origin,right,up,rad*1.015,0,0,r*.045,power)
  if not active then return end
  orb.Size=Vector3.one*math.max(.03,2*rad)
  orb.Position=root.Position+origin
  orb.Transparency=1-power
  drawRing(halo,origin,right,up,rad*1.075,0,0,r*.115,power*.77)
  drawRing(orbit,origin,u,v,rad*1.85,-turn*.47,.07,r*.025,power*.94)
  for i,pair in ipairs(streams) do
   local phase=turn*(.8+.06*i)+i*1.65
   local n=cos(.17*i+.34*sin(2*t+i))
   local rr=r*(.14+s*(1.45+.31*i))
   local v2=v*n+u:Cross(v)*math.sqrt(math.max(0,1-n*n))
   local mid=origin-Y*(r*.2*(i-1)*s)
   arc(pair[1],mid,u,v2,rr,phase,3,.001,r*.106,power*.85)
   arc(pair[2],mid,u,v2,rr*.975,phase+.18,2.82,.002,r*.023,power)
  end
  for i,ray in ipairs(rays) do
   local progress=(t*(.84+.07*(i%7))+i*.618)%1
   local phase=2.4*i+progress*2.55+t*.5
   local reach=(1-progress)^1.55*(2.55+.7*sin(i*57))+.14+.52*grow
   local angle=phase-.13
   local q=origin+(right*cos(phase)+up*sin(phase)*.74+dir*.38*sin(i*39))*reach*r
   local p=origin+(right*cos(angle)+up*sin(angle)*.74+dir*.38*sin(i*39))*(reach+.26)*r
   line(ray,p,q,.002,r*.028,load*hold*sin(progress*math.pi))
  end
  for i,bolt in ipairs(bolts) do
   local a=i*tau/#bolts+turn*.47
   local p=floor+(X*cos(a)+Z*sin(a))*r*(1+.27*sin(a*3))
   local start=p
   for j,seg in ipairs(bolt) do
    local f=j/#bolt
    local angle=a+f*3.8
    local q=start*(1-f)+origin*f+(X*cos(angle)+Z*sin(angle))*(r*.39*sin(f*math.pi))
        +right*(r*.091*sin(j*63+i*17+t*16)*sin(f*math.pi))
    line(seg,p,q,r*.019,r*.046,power*(.69+.27*cos(t*5+i)))
    p=q
   end
  end
  for i,list in ipairs(rings) do
   local f=(t*.78+i/#rings)%1
   drawRing(list,floor+Y*(i*.042),X,Z,r*(.3+2.65*(1-f)),turn,.045,r*.02,power*.56*sin(f*math.pi))
  end
  for i,pair in ipairs(glints) do
   local a=turn*.52+2.4*i
   local mid=origin+(u*cos(a)+v*sin(a))*r*(1.3+.28*(i%4))
   local h=power*r*(.05+.055*sin(turn*2+i))
   line(pair[1],mid-up*h,mid+up*h,r*.015,r*.015,power)
   line(pair[2],mid-right*h,mid+right*h,r*.015,r*.015,power)
  end
 end
end

local active={}
local FX={}
function FX.new(parent,hatch,middle,scale)
 local cam=workspace.CurrentCamera
 local mine=hatch.owner==Players.LocalPlayer.UserId
 local dist=(cam.CFrame.Position-middle).Magnitude
 local calm=GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("SeaEggHatchFX")=="Reduced"
 local quiet=not mine and dist>95
 if quiet or Players.LocalPlayer:GetAttribute("SeaEggHatchFX")=="Off" then return nil end
 for root in pairs(active) do if not root.Parent then active[root]=nil end end
 local count=0
 for root,owner in pairs(active) do
  count=count+1
  if mine and owner then root:Destroy() active[root]=nil count=count-1 end
 end
 if count>=3 and not mine then return nil end
 local tier=math.max(tiers[hatch.rarity] or 0,rank[hatch.mutation] or 0)
 local pair=colours[hatch.mutation] or colours.Normal
 local primary,accent=pair[1],pair[2]
 if hatch.mutation=="Normal" then primary=rarityColour[hatch.rarity] or primary end
 local mobile=UIS.TouchEnabled or cam.ViewportSize.X<850
 local lite=mobile or not mine or count>=2
 local abyss=hatch.mutation=="Abyssal"
 local rainbow=hatch.mutation=="Rainbow"
 local root=solid("SeaEggHatchVFX",parent)
 root.CFrame=CFrame.new(middle)
 Debris:AddItem(root,6)
 active[root]=mine
 local floor=hatch.at.Position-middle+Y*.13
 local unit=math.clamp(scale,.78,2.3)
 local radius=unit*(2.7+.17*tier)
 local rings,streamers,rays,bolts,glints={},{},{},{},{}
 local eclipse=nil
 local orbit=nil
 local halo=ring(root,primary,4)
 if not calm then
  for i=1,(lite and 1 or (tier>=3 and 3 or 2)) do rings[i]=ring(root,i%2==0 and accent or primary,4) end
  if tier>=2 then orbit=ring(root,accent,8) end
  if abyss then
   eclipse=solid("DeepSeaEclipse",root)
   eclipse.Shape=Enum.PartType.Ball
   eclipse.Material=Enum.Material.SmoothPlastic
   eclipse.Color=rgb(16,4,43)
  end
  for i=1,(lite and 2 or (tier>=3 and 4 or 2)) do
   local c=i%2==0 and primary or accent
   streamers[i]={strip(root,c,15),strip(root,white,15)}
  end
  local n=lite and 8 or 12+4*tier
  for i=1,n do
   local tint=rainbow and Color3.fromHSV(i/n,.78,1) or (i%3==0 and white or (i%2==0 and primary or accent))
   rays[i]=strip(root,tint)
  end
  if tier>=3 then
   local nbolt=lite and 2 or (abyss and 6 or 3)
   for i=1,nbolt do
    local bolt={}
    for k=1,5 do bolt[k]=strip(root,k%2==0 and white or primary) end
    bolts[i]=bolt
   end
  end
  for i=1,(lite and 3 or 5+tier) do
   glints[i]={strip(root,white),strip(root,i%2==0 and accent or primary)}
  end
 end
 local vortex=nil
 if abyss and eclipse then
  vortex=singularity(root,eclipse,halo,orbit,streamers,rays,bolts,rings,glints,floor,radius,lite)
 end
 local function render(seconds,center)
  if not root.Parent then return end
  local camera=workspace.CurrentCamera
  if not camera then return end
  local delta=center-camera.CFrame.Position
  if delta.Magnitude<.25 then root:Destroy() active[root]=nil return end
  local dir=delta.Unit
  local right=camera.CFrame.RightVector
  local up=right:Cross(dir)
  if up.Magnitude<.02 then return end
  up=up.Unit
  right=dir:Cross(up).Unit
  if vortex then
   vortex(seconds,right,up,dir)
   if seconds<0 then return end
  end
  local r=radius
  local origin=center-middle
  local pre=seconds<0
  local s=math.max(0,seconds)
  local charge=smooth((seconds+.52)/.52)
  local punch=ease(s/.27)
  local fade=1-smooth((s-.33-.095*tier)/.42)
  local a=pre and charge or fade
  if a<.001 and not pre then root:Destroy() active[root]=nil return end
  local back=origin+dir*r*.84
  if calm then
   drawRing(halo,back,right,up,r,0,0,.036*unit,.38*a)
   return
  end
  local size=vortex and (.08+1.27*punch-.13*smooth((s-.22)/.36)) or pre and (1.7-1.05*charge) or (.65+.68*punch-.13*smooth((s-.22)/.36))
  drawRing(halo,back,right,up,r*size,0,.008,unit*(.055+.12*a),a)
  if orbit then
   drawRing(orbit,back,right,up,r*(size+.16),seconds*1.8,.125,.09*unit,.93*a)
  end
  if eclipse then
   local er=r*size*.94
   eclipse.Size=Vector3.one*(er*2)
   eclipse.Position=center+dir*(er+r*.76)
   eclipse.Transparency=1-.86*a*punch
  end
  for i,list in ipairs(rings) do
   local t=(s-(i-1)*.078)/(.64+.05*i)
   drawRing(list,floor+Y*(i*.045),X,Z,r*(.36+(2.2+.25*tier)*ease(t)),0,0,unit*(.14-.085*clamp(t,0,1)),t>0 and (1-smooth(t))*.95 or 0)
  end
  for i,pair in ipairs(streamers) do
   local side=i%2==0 and 1 or -1
   local phase=side*(seconds*4.9+.6)+(i>2 and math.pi or 0)
   local tilt=side*.46
   local u=right*cos(tilt)+up*sin(tilt)
   local v=(-right*sin(tilt)+up*cos(tilt))*.56+dir*.82849
   local rr=r*(pre and (2.05-1.16*charge) or (.89+1.31*ease(s/.57)))
   local originArc=origin+dir*(rr*.85+r*.48)
   arc(pair[1],originArc,u,v,rr,phase,2.65,.018,.36*unit,a*.86)
   arc(pair[2],originArc,u,v,rr*.985,phase+.16,2.49,.008,.075*unit,a)
  end
  local n=#rays
  for i,ray in ipairs(rays) do
   local angle=tau*i/n+.08*sin(i*34)
   local d=right*cos(angle)+up*sin(angle)
   local t=clamp((s-.019*(i%4))/.68,0,1)
   local reach=1.52+.17*tier+.42*sin(i*21)
   local from=pre and 2.35-1.65*charge or .85+(reach-.85)*(t*(2-t))
   local length=pre and .44*(1-charge) or (.42+.83*(i%3)/2)*(1-t)
   local w=(i%3==0 and .24 or .086)*unit
   line(ray,back+d*from*r,back+d*(from+length)*r,w,.005,pre and .6*charge or (1-t)*.97)
  end
  for i,bolt in ipairs(bolts) do
   local u=tau*i/#bolts+.38+s*.54
   local d=right*cos(u)+up*sin(u)
   local side=-right*sin(u)+up*cos(u)
   local p=back+d*(size+.14)*r
   local alpha=pre and charge^4*.6 or 1-smooth((s-.14)/.39)
   for k,seg in ipairs(bolt) do
    local q=back+(d*(size+.14+k*(.19+.21*punch))+side*(.17*sin(k*12.1+i*9+seconds*12)+.09*(-1)^k))*r
    line(seg,p,q,.093*unit,.045*unit,alpha)
    p=q
   end
  end
  for i,g in ipairs(glints) do
   local angle=i*2.39996+.26*s
   local p=back+(right*cos(angle)+up*sin(angle))*r*(1.28+.18*(i%5)+.3*s)+up*s*unit
   local f=pre and 0 or math.max(0,1-math.abs(s-.22-.073*(i%6))/.24)*fade
   local h=unit*f*.53
   line(g[1],p-up*h,p+up*h,.085*h,.085*h,f)
   line(g[2],p-right*h*.62,p+right*h*.62,.12*h,.12*h,f)
  end
 end
 return render
end
return FX
