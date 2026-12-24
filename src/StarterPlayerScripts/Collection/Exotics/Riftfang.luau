--!strict
-- Collection/Exotics/Riftfang. Use the GLB origin as the template pivot.
-- This module uses the shared scheduler and lifetime of the owning reef.
-- As supplied by its artist in Models/Riftfang, plus: RiftAura, the voice, the roaring jaw as it hatches
-- (HatchRift makes the sound of that one) and tail wakes that last a little longer.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Exotic = require(script.Parent:WaitForChild("ExoticTypes"))
local Aura = require(script.Parent:WaitForChild("RiftAura"))
local Config = require(shared:WaitForChild("RiftfangConfig"))
local Voice = require(script.Parent:WaitForChild("TidecrownSound"))
local rgb = Color3.fromRGB
local hues: {[string]: Color3} = {
	Silver = rgb(87,208,255), Golden = rgb(255,189,32), Abyssal = rgb(241,40,202),
	Diamond = rgb(34,255,215), Rainbow = rgb(255,91,131),
}

local function new(spec: Exotic.Spec): Exotic.Art
	local model = ItemModels.creature(spec.species, spec.size, spec.mutation, spec.shape)
	model.Parent = spec.folder
	local scale = model:GetScale()
	local fire = hues[spec.mutation] or rgb(255,82,10)
	local hot = fire:Lerp(rgb(255,246,199),0.6)
	local lines: {Beam} = {}
	local wakes: {Trail} = {}
	local lamps: {PointLight} = {}
	local track: AnimationTrack? = nil
	local quality = 0
	local still = true
	local function socket(name: string, p: Vector3): Attachment
		local bone = model:FindFirstChild(name,true)
		assert(bone and bone:IsA("Bone"),"Missing Riftfang bone "..name)
		local a = Instance.new("Attachment")
		a.Name = "RiftVent"
		a.Position = bone.WorldCFrame:PointToObjectSpace(model:GetPivot():PointToWorldSpace(p*scale))
		a.Parent = bone
		return a
	end
	if spec.rich then
		for _, k in {-1,1} do
			for i=0,2 do
				local z = -4.81 + i*.781
				local top = socket("Skull",Vector3.new(k*2.3,.848,z+.496))
				local mid = socket("Skull",Vector3.new(k*2.485,.07,z+.706))
				local bottom = socket("Skull",Vector3.new(k*2.35,-.84,z+.436))
				for j=1,2 do
					local arc = Instance.new("Beam")
					arc.Name = "MagmaGill"
					arc.Attachment0 = if j==1 then top else mid
					arc.Attachment1 = if j==1 then mid else bottom
					arc.FaceCamera = true
					arc.Segments = 1
					arc.LightEmission = 1
					arc.LightInfluence = 0
					arc.Color = ColorSequence.new(hot)
					arc.Enabled = false
					arc.Parent = mid
					table.insert(lines,arc)
				end
				if i==1 then
					local lamp = Instance.new("PointLight")
					lamp.Shadows = false
					lamp.Color = fire
					lamp.Range = math.min(18,3.8*scale)
					lamp.Enabled = false
					lamp.Parent = mid
					table.insert(lamps,lamp)
				end
			end
			local tip = if k==1 then 3.92 else -3.234
			local z = if k==1 then 9.48 else 9.1076
			local wake = Instance.new("Trail")
			wake.Name = "ScytheWake"
			wake.Attachment0 = socket("Scythe",Vector3.new(0,tip,z))
			wake.Attachment1 = socket("Scythe",Vector3.new(0,tip*.857,z-.68))
			wake.Lifetime = .42
			wake.LightEmission = .95
			wake.LightInfluence = 0
			wake.Color = ColorSequence.new(hot,fire)
			wake.WidthScale = NumberSequence.new(1,0)
			wake.Transparency = NumberSequence.new(.18,1)
			wake.Enabled = false
			wake.Parent = model.PrimaryPart
			table.insert(wakes,wake)
		end
	end
	local aura = if spec.rich then Aura.new(socket,scale,fire,hot) else nil
	local voice = if spec.rich then Voice.new(model.PrimaryPart :: BasePart,spec.studs,Config.Sound) else nil
	local loud = false
	local jaw = model:FindFirstChild("Jaw",true) :: Bone
	local shut = jaw.CFrame
	local gape = 0
	-- How wide it roars, 0 to 1, this long after it burst out.
	local function roar(since: number): number
		local R = Config.Roar
		local up,down = math.clamp((since-R.From)/R.Open,0,1),math.clamp((since-R.Shut)/R.Close,0,1)
		return up*up*(3-2*up)*(1-down*down*(3-2*down))
	end
	local function refresh()
		for _, beam in lines do beam.Enabled = quality>=1 end
		for _, lamp in lamps do lamp.Enabled = quality>=3 and not still end
		for _, wake in wakes do
			wake.Enabled = quality>=2 and not still
			if not wake.Enabled then wake:Clear() end
		end
		if track then track:AdjustSpeed(if still then 0 else 1) end
	end
	return {
		start = function()
			local clip = model:FindFirstChild("Swim",true)
			local animator = model:FindFirstChildWhichIsA("Animator",true)
			if clip and clip:IsA("Animation") and animator then
				local tr = animator:LoadAnimation(clip)
				tr.Looped = true
				tr:Play(0)
				track = tr
			end
			refresh()
		end,
		draw = function(along,t,speed,calm,reveal)
			if still ~= calm then still=calm; refresh() end
			local root,bend = spec.path(along)
			model:PivotTo(root*CFrame.Angles(0,0,if calm then 0 else math.clamp(bend*speed*.55,-.12,.12)))
			-- It opens as it clears the rift, shivers with the roar and shuts before it swims off. Still, in Reduced Motion.
			local loudest = if not reveal then 0 elseif calm then 0.8 else roar(reveal)
			local wide = if loudest>0 then Config.Gape*loudest*(1+(if calm then 0 else .045*math.sin(t*41))) else 0
			if wide ~= gape then gape=wide; jaw.CFrame = shut*CFrame.Angles(wide,0,0) end
			if aura then Aura.update(aura,t+spec.shift,calm,reveal,speed/spec.studs) end
			if voice then Voice.update(voice,loud,if calm or reveal then 1000 else (t+spec.shift)%Config.Growl) end
			if quality == 0 then return end
			local flare = if calm then .28 else (.5+.5*math.sin((t+spec.shift)*math.pi))^3
			if reveal and not calm then flare = math.max(flare,1-math.clamp(reveal,0,1),loudest) end
			for i, beam in lines do
				local w = (.042+.091*flare)*scale
				beam.Width0 = if i%2==1 then .012*scale else w
				beam.Width1 = if i%2==1 then w else .012*scale
			end
			for _,light in lamps do light.Brightness = .24+.74*flare end
		end,
		detail = function(level,shadows)
			quality = level
			if aura then Aura.setDetail(aura,level) end
			if model.PrimaryPart then model.PrimaryPart.CastShadow = shadows end
			refresh()
		end,
		loud = function(on) loud = on end,
	}
end
return {new = new}
