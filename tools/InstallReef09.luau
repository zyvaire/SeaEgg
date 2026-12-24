-- Studio Edit mode. Run once after import. All checks come before workspace changes.
local Run = game:GetService("RunService")
assert(Run:IsStudio() and not Run:IsRunning(),"Use Studio Edit mode")
local root = game.ReplicatedStorage.SeaEgg
local models = root.Models
local region = workspace.SeaEggCoralReef
local staged = game.ServerStorage:FindFirstChild("Reef09Imports")
assert(staged and not root:GetAttribute("CoralReef09Ready"),"Stage imports first or inspect the installed version")
local pending = {}
local function queue(parent,model)
	assert(not parent:FindFirstChild(model.Name),"Existing asset: "..model.Name)
	table.insert(pending,{parent,model})
end
local function import(name,grouped)
	local original = assert(staged:FindFirstChild(name),"Missing "..name)
	local model=Instance.new("Model")
	model.Name=name
	local function copy(o)
		if not o:IsA("MeshPart") then return end
		assert(o.MeshId~="",name.." needs an uploaded mesh")
		local p=o:Clone()
		for _,child in p:GetChildren() do if not child:IsA("SurfaceAppearance") then child:Destroy() end end
		local skin=p:FindFirstChildOfClass("SurfaceAppearance")
		if skin and skin.ColorMap~="" then p.TextureID=skin.ColorMap end
		if skin then skin:Destroy() end
		assert(p.TextureID~="",name.." needs its palette texture")
		p.Color=Color3.new(1,1,1)
		p.Material=Enum.Material.SmoothPlastic
		p.Anchored=true
		p.CanTouch,p.CanQuery,p.CanCollide=false,false,false
		p.PivotOffset=CFrame.identity
		p.Parent=model
	end
	copy(original)
	for _,o in original:GetDescendants() do copy(o) end
	if grouped then
		assert(#model:GetChildren()==7,name.." requires seven meshes")
		for _,key in {"Body","Eyes","Bite","Lids","WingL","WingR","Tail"} do assert(model:FindFirstChild(key),name.." lacks "..key) end
		model.PrimaryPart=model.Body
	else
		assert(#model:GetChildren()==1,name.." requires a single mesh")
		model.PrimaryPart=model:GetChildren()[1]
	end
	return model
end
local function resize(model,axis,size)
	model:ScaleTo(model:GetScale()*size/model:GetExtentsSize()[axis])
end
for _,pair in {
	{"AnemoneEgg","Clownfish"},{"CoralEgg","Butterflyfish"},{"ShellEgg","SeaTurtle"},
	{"StingEgg","Stingray"},{"CrownEgg","RoyalPuffer"},{"PrismEgg","CrystalPuffer"}
} do
	local egg=import(pair[1],false)
	-- ItemModels calls ScaleTo with an absolute scale. Set template dimensions directly at scale 1.
	local p=egg.PrimaryPart
	p.Size=p.Size*(3/p.Size.Y)
	assert(math.abs(p.Size.X/p.Size.Y-0.77)<0.09,pair[1].." must be upright")
	queue(models.Eggs,egg)
	local pet=import(pair[2],false)
	local body=pet.PrimaryPart
	body.Size=body.Size*(4/math.max(body.Size.X,body.Size.Y,body.Size.Z))
	queue(models.Creatures,pet)
end
for _,name in {"EmberLion","MoonManta"} do
	local rig=import(name,true)
	resize(rig,"X",if name=="MoonManta" then 25 else 22)
	queue(root,rig)
end
local garden=Instance.new("Folder")
garden.Name="Reef09Garden"
for _,name in {"FanCoral","RibbonKelp","SunDart","MoonShelf","EmberShelf"} do
	local prop=import(name,false)
	resize(prop,if name=="SunDart" then "Z" else "Y",if name=="SunDart" then 1.8 else 6)
	prop.Parent=garden
end
queue(root,garden)
local anchors=game:GetService("CollectionService"):GetTagged("SeaEggGuardian")
local king
for _,o in anchors do
	if o:IsDescendantOf(region) and o:IsA("Attachment") then
		assert(not king,"Inspect existing nests before installing")
		king=o.WorldPosition
	end
end
assert(king,"Original nest must remain installed")
local sign=if king.X<0 then 1 else -1
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={region,workspace:FindFirstChild("SeaEggSanctuary")}
local function floor(x,z)
	local hit=workspace:Raycast(Vector3.new(x,king.Y+14,z),Vector3.new(0,-31,0),ray)
	assert(hit and hit.Normal.Y>0.9 and math.abs(hit.Position.Y-king.Y)<6,
		("Inspect floor at %.1f, %.1f. Adjust nest or ray filter."):format(x,z))
	return hit.Position
end
-- The first is on the opposite bank. Keep the entire centre and broken arch clear.
for _,site in {{"EmberGarden",sign*66,672},{"MoonBasin",sign*79,787}} do
	local name,x,z=table.unpack(site)
	local middle=floor(x,z)
	assert((middle-king).Magnitude>75,"Too close to King Puffer")
	local nest=Instance.new("Model")
	nest.Name=name
	nest.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	nest:SetAttribute("NestKind",name)
	local origin=Instance.new("Part")
	origin.Name="Origin"
	origin.Size=Vector3.one
	origin.Transparency=1
	origin.Anchored=true
	origin.CanCollide,origin.CanTouch,origin.CanQuery=false,false,false
	origin.CFrame=CFrame.new(middle)
	origin.Parent=nest
	nest.PrimaryPart=origin
	local function mark(label,at)
		local a=Instance.new("Attachment")
		a.Name=label
		a.Position=at-middle
		a.Parent=origin
		return a
	end
	local anchor=mark("GuardianAnchor",floor(x,z+16))
	anchor:AddTag("SeaEggGuardian")
	for i,offset in {{-10,2},{0,-4},{10,2}} do
		mark("EggAnchor"..i,floor(x+offset[1],z+offset[2]))
	end
	-- Spaced banks and two escape routes. Never place props in the egg sockets.
	for i=1,12 do
		local side=if i>6 then 1 else -1
		local j=(i-1)%6
		local wx,wz=x+side*(19+3*math.sin(j*1.9)),z-12+j*6
		local hit=workspace:Raycast(Vector3.new(wx,middle.Y+11,wz),Vector3.new(0,-22,0),ray)
		if hit and math.abs(hit.Position.Y-middle.Y)<7 then
			mark("Garden"..i,hit.Position)
		end
	end
	nest:AddTag("SeaEggReef09Nest")
	queue(region,nest)
end
for _,entry in pending do entry[2].Parent=entry[1] end
root:SetAttribute("CoralReef09Ready",true)
print("Reef 09 staged. Check both nest floors, escapes and guardian sight lines before Play.")
