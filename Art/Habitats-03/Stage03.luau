-- Studio ModuleScript. Baseline: SeaEgg PR 27 / development 219.
-- Pass the raw GLB import to Stage.build(importRoot). No edit to existing instances.
local Stage = {}
local data = game:GetService("HttpService"):JSONDecode([==[{"ArchLite":{"Body":[[0.14806,-0.89151,4.26425],[11.15149,2.52572,8.52849]]},"Bed1":{"Coral":[[0.35147,-0.31187,1.2919],[4.86237,1.88084,2.63319]]},"Bed2":{"Coral":[[0.04209,-0.28363,1.31292],[4.39365,1.93731,2.67608]]},"Blossom":{"Body":[[0.03396,-0.03746,1.22036],[3.01848,1.60413,2.51847]]},"Bluff1":{"Rock":[[-0.0162,-0.31907,4.16153],[11.96156,4.01471,8.32307]]},"Bluff2":{"Rock":[[-0.03343,-0.30215,3.49653],[11.89073,4.04855,6.99307]]},"Bluff3":{"Rock":[[-0.00136,-0.33255,3.64653],[11.95886,3.98776,7.29307]]},"Caldera1":{"Lava":[[0.63,-1.5665,3.21977],[7.1,3.349,6.57247]],"Basalt":[[0.00181,-0.98369,3.73],[12.15868,5.62261,7.46]]},"Caldera2":{"Basalt":[[0.04658,-0.98057,3.73],[12.20802,5.63542,7.46]],"Lava":[[-0.67,-1.5665,2.75168],[7.1,3.349,5.64865]]},"Clam":{"Body":[[-0.0671,0.0049,0.70392],[2.05043,1.61021,1.40785]]},"Crown1":{"Gold":[[-0.06465,-0.0409,1.16831],[4.12671,1.94718,2.39754]]},"Crown2":{"Gold":[[-0.06465,-0.06244,1.39112],[4.12671,1.90411,2.84316]]},"Grass":{"Body":[[-0.11266,-0.04676,0.4326],[1.79926,1.3136,0.95523]]},"Moon1":{"Ice":[[-0.0471,-0.03142,1.57],[4.2821,2.94252,3.14]]},"Moon2":{"Ice":[[0.00473,-0.04101,1.235],[4.18693,2.86219,2.47]]},"Moon3":{"Ice":[[-0.03248,0.00343,1.965],[4.15399,2.81706,3.93]]},"Post":{"Body":[[-0.00372,0.002,0.82461],[0.53573,0.54261,1.64922]]},"Rail":{"Body":[[0.0,-0.07309,0.60418],[3.0281,0.26222,0.85035]]},"Scallop":{"Body":[[0.0,0.29403,0.06441],[0.92895,0.66222,0.19965]]},"ShellGate":{"Body":[[0.0,-0.26673,4.0263],[9.30522,1.87547,8.05261]]},"Star":{"Body":[[0.03096,0.017,0.09053],[1.04206,1.05483,0.24781]]},"Station":{"Body":[[0.0,0.0,0.85202],[2.4,2.4,1.70404]]},"Vent1":{"Stone":[[0.05346,0.09307,0.86],[2.91211,2.3505,1.72]],"Lava":[[0.05708,0.05745,0.90832],[2.79891,2.20797,1.55456]]},"Vent2":{"Stone":[[0.18695,0.09314,0.86],[2.63496,2.35969,1.72]],"Lava":[[0.19755,0.05745,0.90832],[2.51797,2.20797,1.55456]]},"Vent3":{"Stone":[[-0.0423,0.12214,0.86],[2.23634,2.24589,1.72]],"Lava":[[0.0,0.1,0.97696],[2.12287,2.12287,1.41728]]}}]==])
local name = "SeaEggHabitats03Preview"
local function edit()
    local r = game:GetService("RunService")
    assert(r:IsStudio() and not r:IsRunning(), "Studio Edit mode only")
end
local function replace(root)
    local old = workspace:FindFirstChild(name)
    if old then
        assert(old:GetAttribute("GeneratedBy") == "Habitat03", "Existing unrelated instance, stop")
        old:Destroy()
    end
    if root then root.Parent = workspace end
end
function Stage.clear()
    edit()
    replace(nil)
end
local V = Vector3.new
function Stage.build(scene)
    edit()
    assert(scene and scene:IsA("Instance"), "Provide the GLB import root")
    local source = {}
    for asset,parts in pairs(data) do
        for part in pairs(parts) do
            local key = asset.."__"..part
            local p = assert(scene:FindFirstChild(key,true),"Missing "..key)
            if not p:IsA("MeshPart") then p = p:FindFirstChildWhichIsA("MeshPart",true) end
            assert(p and p:IsA("MeshPart"),"Missing mesh "..key)
            source[key] = p
        end
    end
    local root = Instance.new("Folder")
    root.Name = name
    root:SetAttribute("GeneratedBy","Habitat03")
    local count = 0
    local function at(group,asset,x,y,z,k,angle)
        local g = root:FindFirstChild(group)
        if not g then g = Instance.new("Folder") g.Name = group g.Parent = root end
        local model = Instance.new("Model")
        model.Name = asset
        local pivot = CFrame.new(x,y,z)*CFrame.Angles(0,math.rad(angle),0)
        model.WorldPivot = pivot
        for role,box in pairs(data[asset]) do
            local p = source[asset.."__"..role]:Clone()
            for _,child in ipairs(p:GetChildren()) do
                if not child:IsA("SurfaceAppearance") then child:Destroy() end
            end
            local c,s = box[1],box[2]
            p.Name = role
            p.Size = V(s[1],s[3],s[2])*k
            p.CFrame = pivot*CFrame.new(-c[1]*k,c[3]*k,c[2]*k)
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery = true,false,false,false
            p.Color = Color3.new(1,1,1)
            p.Material = (role=="Lava") and Enum.Material.Neon or Enum.Material.SmoothPlastic
            p.RenderFidelity = Enum.RenderFidelity.Automatic
            p.CastShadow = role~="Lava" and p.Size.Magnitude>10
            if group=="Accents" or group=="Corridor" or group=="Detail" then
                p:SetAttribute("FarAt",group=="Detail" and 115 or 200)
                p:AddTag("SeaEggNear")
            end
            p.Parent=model
            count=count+1
        end
        model.Parent=g
    end
    -- Floor 60. Turn +90 faces -X. Keep dense meshes away from plot floors.
    for _,s in ipairs({-1,1}) do
        for j,z in ipairs({58,209,358,506}) do
            at("Horizon","Bluff"..((j+1)%3+1),s*258,57,z,12.1,s*90)
        end
        at("Horizon","Bluff2",s*154,57,-76,12.4,180)
        at("Horizon","Bluff1",s*70,57,-78,10.3,180)
        at("Horizon","Bluff3",s*110,57,618,10.5,0)
        at("Horizon","Bluff2",s*203,56,582,9.5,0)
        for j,z in ipairs({568,594,643,662}) do
            at("Corridor","Bed1",s*(j%2==0 and 34 or 31),59.7,z,4.2,90*s+9*j)
            at("Detail","Grass",s*(21+j),59.88,z-2,2.2,38*j)
            at("Detail",j%2==0 and "Star" or "Scallop",s*(17+j),60.12,z+4,1.53,28*j)
        end
        at("Corridor","Blossom",s*41,59.5,576,12.4,180)
        at("Corridor","Blossom",s*48,59.6,660,9.9,0)
        for j,z in ipairs({28,149,267,385,503}) do
            at("Accents","Bed1",s*205,59.68,z,3.65,90*s+7*j)
        end
    end
    -- Backdrops outside the original motion areas, near details are cosmetic.
    at("Volcano","Caldera1",132,58,691,8.6,90)
    at("Volcano","Caldera2",77,58,751,6.1,171)
    at("Volcano","Vent1",96,60,669,4.1,65)
    at("Volcano","Vent2",47,60,719,4.2,209)
    at("Volcano","Vent3",97,60,705,4.4,89)
    for j,t in ipairs({{96,657,55},{102,686,90},{97,716,114},{65,728,180},{41,716,222}}) do
        at("Accents","Bed2",t[1],59.65,t[2],4.2,t[3])
    end
    for j,t in ipairs({{-103,726,-90},{-82,764,-34},{-50,770,6},{-109,741,-68}}) do
        at("Gilded","Crown"..(1+j%2),t[1],59.81,t[2],5.45,t[3])
    end
    for j,t in ipairs({{115,813,86},{102,837,34},{66,839,7},{40,823,-50},{121,786,112}}) do
        at("Moon","Moon"..(j%3+1),t[1],59.51,t[2],5.8,t[3])
    end
    replace(root)
    return count
end
return Stage
