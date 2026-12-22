-- Client-side pose driver. Call bind once on a fresh local clone of the static GLB.
-- The returned function takes a world-space BODY CENTER facing travel (-Z),
-- elapsed seconds, alert [0,1], mouth open boolean, and lunge [0,1].
-- No events, network messages, damage, collision or automatic AI.
local Pose = {}

function Pose.bind(model: Model)
    local parts = {}
    local names = {"Body","Crest","Quills","FinL","FinR","Tail","Eyes","Frown","Lids","Roar"}
    for _,name in ipairs(names) do
        local part = model:FindFirstChild(name,true)
        assert(part and part:IsA("MeshPart"), "Expected MeshPart "..name)
        parts[name] = part
    end
    local origin = parts.Body.Position
    local forward = (origin - parts.Tail.Position).Unit
    local up = (parts.Crest.Position - origin).Unit
    -- Local +Z faces the fish's nose, matching glTF. Use the tail and crown
    -- to cancel whole-model orientation changes during import.
    local basis = CFrame.lookAt(origin,origin-forward,up)
    local radius = (parts.FinR.Position-parts.FinL.Position).Magnitude / 2.088
    assert(radius>0,"Separate mesh centers required")
    local cache = {}
    for _,name in ipairs(names) do
        local part = parts[name]
        part.Anchored = true
        part.CanCollide,part.CanTouch,part.CanQuery = false,false,false
        local cf = basis:ToObjectSpace(part.CFrame)
        -- The two alternate features are stowed inside the static mesh.
        if name=="Lids" or name=="Roar" then cf += Vector3.zAxis*(.48*radius) end
        cache[name] = {part=part,cf=cf,size=part.Size}
    end
    return function(center: CFrame,t: number,alert: number,open: boolean,lunge: number)
        local a = math.clamp(alert,0,1)
        local scale = .92+.08*a+.015*math.sin(math.pi*t)
        local frame = center*CFrame.new(0,.035*radius*math.sin(math.pi*t),-.74*radius*math.clamp(lunge,0,1))*CFrame.Angles(0,math.pi,0)
        local slow,fast = math.sin(2*math.pi*t),math.sin(6*math.pi*t)
        for name,item in pairs(cache) do
            local part = item.part
            local hidden = (name=="Lids" and a>.22) or (name=="Eyes" and a<=.22)
                or (name=="Frown" and open) or (name=="Roar" and not open)
            part.LocalTransparencyModifier = if hidden then 1 else 0
            if hidden then continue end
            local s = scale
            if name=="Quills" then s *= .88+.20*a end
            if name=="Crest" then s *= .945+.055*a end
            local localFrame = item.cf
            local angle,pin = 0,Vector3.zero
            if name=="Tail" then
                angle = .18*slow+.28*a*fast
                pin = Vector3.new(0,0,-.97)*radius
            elseif name=="FinL" or name=="FinR" then
                local side = if name=="FinR" then 1 else -1
                angle = side*(.24*slow+.31*a*fast)
                pin = Vector3.new(.83*side,-.096,.2)*radius
            end
            if angle~=0 then
                localFrame = CFrame.new(pin)*CFrame.Angles(0,angle,0)*CFrame.new(-pin)*localFrame
            end
            part.Size = item.size*s
            part.CFrame = frame*CFrame.new(localFrame.Position*s)*localFrame.Rotation
        end
    end
end

return Pose
