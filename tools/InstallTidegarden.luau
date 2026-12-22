-- Studio Command Bar, Edit only. Preserve source imports. Build off-tree, then install once.
assert(not game:GetService("RunService"):IsRunning(), "Stop Play first")
local shared = assert(game.ReplicatedStorage:FindFirstChild("SeaEgg"))
local source = assert(game.ServerStorage:FindFirstChild("TidegardenImports"))
assert(not shared:FindFirstChild("Tidegarden"), "Archive existing Tidegarden before re-installing")
local kit = Instance.new("Folder")
kit.Name = "Tidegarden"
-- Reference dimension (Z for fish, Y for scenery), optional tail joint relative to body box.
local specs = {
 BlueWhale={60,Vector3.new(0,.84,24.12)}, ReefShark={24,Vector3.new(0,-1.608,9.36)},
 ReefTang={1.66}, SunAngel={1.8}, FlashDart={1.33},
 EmberShelf={7}, EmberKelp={12}, GoldenCrown={18}, TableCoral={9}, MoonCrystal={12},
}
for name,spec in specs do
 local original = assert(source:FindFirstChild(name),name)
 local model = Instance.new("Model")
 model.Name = name
 local function copy(part)
  assert(part.MeshId~="",name.." mesh missing")
  local surface = part:FindFirstChildOfClass("SurfaceAppearance")
  assert(part.TextureID~="" or (surface and surface.ColorMap~=""),name.." texture missing")
  local mesh = part:Clone()
  for _,child in mesh:GetChildren() do
   if not child:IsA("SurfaceAppearance") then child:Destroy() else child:ClearAllChildren() end
  end
  for _,tag in mesh:GetTags() do mesh:RemoveTag(tag) end
  mesh.Anchored=true
  mesh.CastShadow=false
  mesh.CanCollide=false
  mesh.CanTouch=false
  mesh.CanQuery=false
  mesh.Color=Color3.new(1,1,1)
  mesh.PivotOffset=CFrame.identity
  mesh.Parent=model
 end
 if original:IsA("MeshPart") then copy(original) end
 for _,v in original:GetDescendants() do if v:IsA("MeshPart") then copy(v) end end
 assert(#model:GetChildren()==(if spec[2] then 2 else 1),name.." mesh count")
 local body = if spec[2] then assert(model:FindFirstChild("Body"),name) else model:GetChildren()[1]
 body.Name="Body"
 model.PrimaryPart=body
 local fish=spec[2] or spec[1]<2
 local size=model:GetExtentsSize()
 model:ScaleTo(model:GetScale()*spec[1]/(if fish then size.Z else size.Y))
 model:PivotTo(CFrame.identity)
 if spec[2] then
  local tail=assert(model:FindFirstChild("Tail"),name)
  assert(tail.Position.Z>0,name.." must face -Z")
  model:SetAttribute("Joint",spec[2])
 end
 -- Kit pivots are centered to match ReefGarden. Floor placement offsets by half height.
 model.Parent=kit
end
kit.Parent=shared
print("Tidegarden installed",#kit:GetChildren())
