--!nonstrict
-- Optional local 07C adapter. Returns false to let HatchView.play run the original path.
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local Tags=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Items=require(shared:WaitForChild("ItemModels"))
local Sizes=require(shared:WaitForChild("SizeConfig"))
local Moves=require(script.Parent:WaitForChild("HatchMoves"))
local Effects=require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local RGB=Color3.fromRGB
local themes={
 SunstripeEgg={RGB(255,140,22),RGB(255,239,129)},
 AnemoneEgg={RGB(255,64,143),RGB(255,176,116)},
 CoralEgg={RGB(255,105,121),RGB(92,255,182)},
 ShellEgg={RGB(60,130,255),RGB(136,255,249)},
 StingEgg={RGB(170,68,255),RGB(95,235,255)},
 CrownEgg={RGB(255,148,12),RGB(255,239,119)},
 PrismEgg={RGB(255,85,180),RGB(121,236,255)}
}
local finish={Silver=RGB(216,243,255),Golden=RGB(255,193,44),Diamond=RGB(107,224,255)}
local current
local D={}
function D.play(h)
 local player=Players.LocalPlayer
 if h.owner~=player.UserId then return false end
 if current then current:Destroy() current=nil end
 local mode=player:GetAttribute("SeaEggHatchFX")
 if mode=="Off" or mode=="Reduced" or Gui.ReducedMotionEnabled or not themes[h.egg] then return false end
 local plan=Moves.plan(h.egg,h.rarity,h.mutation)
 plan.lite=game:GetService("UserInputService").TouchEnabled
 if plan.supernova then return false end -- retain 07C's special route
 local root=Instance.new("Part")
 root.Name="SeaEggHatchDirector"
 root.Transparency=1
 root.Anchored=true
 root.CanCollide,root.CanTouch,root.CanQuery,root.CastShadow=false,false,false,false
 root.Size=Vector3.one*.1
 root.Parent=workspace
 current=root
 game:GetService("Debris"):AddItem(root,6)
 local ok,err=pcall(function()
  local scale=Sizes.ById[h.size].scale
  local egg=Items.egg(h.egg,h.size)
  local pet=Items.creature(h.species,h.size,h.mutation)
  local eggSize,petSize=egg:GetScale(),pet:GetScale()
  local eye=workspace.CurrentCamera.CFrame.Position
  local center=h.at.Position+Vector3.yAxis*1.5*scale
  local facing=Vector3.new(eye.X-center.X,0,eye.Z-center.Z)
  local frame=CFrame.lookAt(center,center+(facing.Magnitude>.1 and facing.Unit or Vector3.zAxis))
  root.CFrame=frame
  local pool={}
  local theme=themes[h.egg]
  local colors={theme[1],theme[2],finish[h.mutation] or Color3.new(1,1,1)}
  for i=0,5 do colors[i+4]=Color3.fromHSV(i/6,.83,1) end
  local used=0
  local function line(a,b,width,key,p)
   if p<.05 or (a-b).Magnitude<.001 then return end
   used=used+1
   local beam=pool[used]
   if not beam then
    beam=Instance.new("Beam")
    beam.Attachment0=Instance.new("Attachment",root)
    beam.Attachment1=Instance.new("Attachment",root)
    beam.FaceCamera=true
    beam.LightEmission=.9
    beam.LightInfluence=0
    beam.Segments=1
    beam.Parent=root
    pool[used]=beam
   end
   beam.Attachment0.Position=a*scale
   beam.Attachment1.Position=b*scale
   beam.Width0=width*scale
   beam.Width1=width*scale
   beam.Color=ColorSequence.new(colors[key])
   beam.Transparency=NumberSequence.new(1-math.clamp(p,0,1))
   beam.Enabled=true
  end
  local existing={}
  for _,part in ipairs(Tags:GetTagged("SeaEggCreature")) do existing[part]=true end
  local start=os.clock()
  local nextCheck=.8
  local revealed=false
  local cracked=false
  egg.Parent=root
  while current==root and root.Parent do
   local t=os.clock()-start
   if t>=plan.finish then break end
   if t>=nextCheck then
    nextCheck=t+.1
    for _,part in ipairs(Tags:GetTagged("SeaEggCreature")) do
     if not existing[part] and part:IsA("BasePart") and (part.Position-h.at.Position).Magnitude<5*scale then return end
    end
   end
   used=0
   local pos,tilt,spin,pop=Moves.sample(plan,t,line)
   for j=used+1,#pool do pool[j].Enabled=false end
   local point=frame:PointToWorldSpace(pos*scale)
   if not cracked and t>=plan.hit-.23 then cracked=true Effects.play("Crack",root) end
   if pop<.37 then
    egg:ScaleTo(eggSize*math.max(.04,1-pop*2.7))
    local cf=CFrame.new(point)*frame.Rotation*CFrame.Angles(0,spin,tilt)
    egg:PivotTo(cf*egg.PrimaryPart.CFrame:ToObjectSpace(egg:GetPivot()))
   elseif egg.Parent then egg:Destroy() end
   if t>=plan.hit then
    if not revealed then
     pet.Parent=root
     revealed=true
     Effects.play("Hatch",root)
    end
    local exit=math.clamp((t-plan.finish+.25)/.25,0,1)
    if player.Character then point=point:Lerp(player.Character:GetPivot().Position,exit*exit) end
    pet:ScaleTo(petSize*math.max(.025,(math.min(1,pop*1.77)+.21*math.sin(pop*math.pi))*(1-exit)))
    pet:PivotTo(CFrame.new(point)*h.at.Rotation*CFrame.Angles(0,.22*math.sin(t*4.56),0))
   end
   Run.PreRender:Wait()
  end
 end)
 if current==root then current=nil end
 root:Destroy()
 if not ok then warn("HatchDirector failed",err) end
 return ok
end
return D
