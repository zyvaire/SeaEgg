-- Standalone Studio trial. Copy into StarterPlayerScripts as a LocalScript for evaluation.
local gameSettings = UserSettings():GetService("UserGameSettings")
local water = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water")
local surface = water:WaitForChild("Surface")
local rng = Random.new(1526)
local mobile = game:GetService("UserInputService").TouchEnabled
local groups = {}
local function point(x,y,z)
    local a = Instance.new("Attachment")
    a.Name = "ReefLight03"
    a.Position = surface.CFrame:PointToObjectSpace(Vector3.new(x,y,z))
    a.Parent = surface
    return a
end
for _,p in ipairs({{-116,95},{102,200},{-84,310},{86,437},{-54,502},{32,574},{-35,629},{59,679},{-67,716},{72,797}}) do
    local rays = {}
    for j=1,4 do
        local x,z = p[1]+rng:NextNumber(-11,11),p[2]+rng:NextNumber(-12,12)
        local a = point(x+19,surface.Position.Y-2,z-10)
        local b = point(x-12,60+rng:NextNumber(0,14),z+4)
        local beam=Instance.new("Beam")
        beam.Enabled=false
        beam.Attachment0,beam.Attachment1=a,b
        beam.Width0=rng:NextNumber(1.7,4.6)
        beam.Width1=beam.Width0*3.6
        beam.FaceCamera=true
        beam.LightEmission=.86
        beam.Color=ColorSequence.new(Color3.fromRGB(255,251,204),Color3.fromRGB(127,246,255))
        local key=NumberSequenceKeypoint.new
        beam.Transparency=NumberSequence.new({key(0,1),key(.12,.858),key(.47,.932),key(.82,.978),key(1,1)})
        beam.Segments=8
        beam.Parent=a
        table.insert(rays,beam)
    end
    table.insert(groups,{pos=Vector3.new(p[1],80,p[2]),rays=rays})
end
script.Destroying:Connect(function()
    for _,g in ipairs(groups) do
        for _,beam in ipairs(g.rays) do
            local a,b=beam.Attachment0,beam.Attachment1
            if b then b:Destroy() end
            if a then a:Destroy() end
        end
    end
end)
while script.Parent and surface.Parent do
    local camera=workspace.CurrentCamera
    if camera then
        local q=gameSettings.SavedQualityLevel.Value
        local low=mobile or (q>0 and q<=4)
        for _,g in ipairs(groups) do
            local d=(camera.CFrame.Position-g.pos).Magnitude
            for i,beam in ipairs(g.rays) do
                beam.Enabled=d<(low and 102 or 176) and i<=(low and 1 or 4)
            end
        end
    end
    task.wait(.35)
end
