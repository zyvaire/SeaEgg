-- Reef Seven. Bind once after ScaleTo, then step after the existing PivotTo.
local Pose = {}
local rigs = {
    SunnyPuff = {
        {"Port", "Body", Vector3.new(1.17751, -0.16978, -0.212348), Vector3.zAxis, -0.45, 4, 0},
        {"Starboard", "Body", Vector3.new(-1.17751, -0.16978, -0.212348), Vector3.zAxis, 0.45, 4, 0},
        {"Tail", "Body", Vector3.new(0.0, 0.0, 1.304722), Vector3.yAxis, 0.44, 2, 0.45},
    },
    Clownfish = {
        {"Port", "Body", Vector3.new(0.800109, -0.36995, -0.337971), Vector3.yAxis, -0.54, 5, 0.36},
        {"Starboard", "Body", Vector3.new(-0.800109, -0.36995, -0.337971), Vector3.yAxis, 0.54, 5, 0.36},
        {"Tail", "Body", Vector3.new(0.0, -0.267012, 1.112519), Vector3.yAxis, 0.61, 4, 0.3},
    },
    Butterflyfish = {
        {"Port", "Body", Vector3.new(0.485487, -0.21822, -0.085151), Vector3.yAxis, -0.44, 2, 0.32},
        {"Starboard", "Body", Vector3.new(-0.480559, -0.21822, -0.085151), Vector3.yAxis, 0.44, 2, 0.32},
        {"Tail", "Body", Vector3.new(0.002464, -0.237935, 0.959755), Vector3.yAxis, 0.44, 2, 0.45},
    },
    SeaTurtle = {
        {"Head", "Body", Vector3.new(0.0, -0.541727, -0.983903), Vector3.xAxis, 0.125, 1, 0.38},
        {"Port", "Body", Vector3.new(0.791111, -0.711966, -0.658446), Vector3.zAxis, -0.49, 1, 0},
        {"Starboard", "Body", Vector3.new(-0.791111, -0.711966, -0.658446), Vector3.zAxis, 0.49, 1, 0},
    },
    Stingray = {
        {"Port", "Body", Vector3.new(0.498609, -0.011496, 0.03052), Vector3.zAxis, -0.414, 2, 0.1},
        {"Starboard", "Body", Vector3.new(-0.498609, -0.011496, 0.03052), Vector3.zAxis, 0.414, 2, 0.1},
        {"Tail", "Body", Vector3.new(0.0, -0.011496, 0.682296), Vector3.yAxis, 0.348, 2, 0.0},
        {"Whip", "Tail", Vector3.new(0.0, 0.079752, 1.451393), Vector3.yAxis, 0.348, 2, -1.25},
    },
    RoyalPuffer = {
        {"Port", "Body", Vector3.new(1.055241, -0.509742, -0.245363), Vector3.zAxis, -0.285, 2, 0.4},
        {"Starboard", "Body", Vector3.new(-1.055241, -0.509742, -0.245363), Vector3.zAxis, 0.285, 2, 0.4},
        {"Train", "Body", Vector3.new(0.0, -0.181223, 0.506248), Vector3.xAxis, 0.19, 1, 0},
    },
    CrystalPuffer = {
        {"Port", "Body", Vector3.new(1.153052, -0.8077, -0.278789), Vector3.zAxis, -0.456, 2, -0.34},
        {"Starboard", "Body", Vector3.new(-1.152488, -0.8077, -0.278789), Vector3.zAxis, 0.456, 2, -0.34},
        {"Tail", "Body", Vector3.new(0.000282, -0.726136, 1.189362), Vector3.yAxis, 0.37, 2, 0.45},
    },
}

function Pose.bind(model, species)
    local spec = rigs[species]
    local body = model.PrimaryPart
    if not spec or not body or body.Name ~= "Body" then return nil end
    local state = {body = body, joints = {}, frames = {}}
    for _, entry in ipairs(spec) do
        local part = model:FindFirstChild(entry[1], true)
        if not part or not part:IsA("MeshPart") then return nil end
        local pivot = CFrame.new(entry[3] * model:GetScale())
        table.insert(state.joints, {
            part = part, spec = entry, pivot = pivot, inverse = pivot:Inverse(),
            rest = body.CFrame:ToObjectSpace(part.CFrame),
        })
    end
    return state
end

function Pose.step(state, seconds, reducedMotion)
    if not state then return end
    local frames = state.frames
    frames.Body = state.body.CFrame
    for _, joint in ipairs(state.joints) do
        local s = joint.spec
        local angle = reducedMotion and 0 or s[5] * math.sin(seconds * math.pi * 0.5 * s[6] + s[7])
        local frame = frames[s[2]] * joint.pivot * CFrame.fromAxisAngle(s[4], angle) * joint.inverse
        frames[s[1]] = frame
        joint.part.CFrame = frame * joint.rest
    end
end

return Pose
