"""Regenerate the Roblox joint module from Blender's exported pivot manifest."""
import json
from pathlib import Path
P=Path(__file__).resolve().parent
out=['''-- Reef Seven. Bind once after ScaleTo, then step after the existing PivotTo.
local Pose = {}
local rigs = {''']
for key,info in json.loads((P/'rig.json').read_text()).items():
 nodes=info['nodes']
 out.append('    '+key+' = {')
 for name,node in nodes.items():
  if name=='Body':continue
  a,amp,n,p=node['stroke']
  v=', '.join(str(round(h-c,6)) for h,c in zip(node['hinge'],nodes['Body']['box']))
  out.append(f'        {{"{name}", "{node["parent"]}", Vector3.new({v}), Vector3.{a.lower()}Axis, {amp}, {n}, {p}}},')
 out.append('    },')
out.append('''}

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

return Pose''')
(P/'ReefSevenPose.luau').write_text('\n'.join(out)+'\n')
