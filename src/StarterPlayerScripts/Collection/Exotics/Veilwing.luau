--!strict
-- Veilwing, the celestial wyvern: its artist's model and three movements, blended. It beats its wings as it swims, glides on
-- them now and then, leans into every bend, and opens them once as it comes through its rift. Its light is VeilAura.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("VeilwingConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Aura = require(script.Parent:WaitForChild("VeilAura"))
local Exotic = require(script.Parent:WaitForChild("ExoticTypes"))
local Voice = require(script.Parent:WaitForChild("TidecrownSound"))

local LEAD = 0.4 -- how far into its hatching movement it is as it bursts out; it began inside the rift
local OPEN = 2.35 -- when in that movement its wings are widest and its jaw open
local DONE = 3.6 -- seconds after it burst out that it starts to swim

local function new(spec: Exotic.Spec): Exotic.Art
	local model = ItemModels.creature(spec.species, spec.size, spec.mutation, spec.shape)
	model.Parent = spec.folder
	local scale = model:GetScale()
	local root = model.PrimaryPart :: BasePart
	local solid, skins = {}, {}
	for _, part in model:GetChildren() do
		if part:IsA("MeshPart") then
			local skin = part:FindFirstChildOfClass("SurfaceAppearance")
			if part.Name ~= "Scales" and skin then
				table.insert(skins, skin)
			end
			part.CastShadow = false
			if part.Name ~= "Stars" then
				table.insert(solid, part)
			end
		end
	end
	local function socket(name: string, p: Vector3): Attachment
		local bone = model:FindFirstChild(name, true)
		assert(bone and bone:IsA("Bone"), "Missing Veilwing bone " .. name)
		local at = Instance.new("Attachment")
		at.Name = "VeilLight"
		at.Position = bone.WorldCFrame:PointToObjectSpace(model:GetPivot():PointToWorldSpace(p * scale))
		at.Parent = bone
		return at
	end
	local aura = if spec.rich then Aura.new(socket, scale, Config.Looks[spec.mutation] or Config.Looks.Normal, skins, spec.folder) else nil
	local voice = if spec.rich then Voice.new(root, spec.studs, Config.Sound) else nil
	local loud, near = false, false
	local tracks: { [string]: AnimationTrack } = {}
	local shares: { [string]: number } = {}
	local lean, before = 0, 0
	-- Its tail comes round a bend after it, one bone later than the next.
	local tail: { { bone: Bone, rest: CFrame, axis: Vector3, now: number } } = {}
	for i, name in { "Spine3", "Spine4", "Spine5" } do
		local bone = model:FindFirstChild(name, true)
		if bone and bone:IsA("Bone") then
			tail[i] = { bone = bone, rest = bone.CFrame, axis = bone.WorldCFrame:VectorToObjectSpace(model:GetPivot().UpVector), now = 0 }
		end
	end
	local swayed = false

	-- How much of one movement there is. Written only when it has changed enough to be seen.
	local function share(name: string, wanted: number, fade: number)
		local track = tracks[name]
		if track and math.abs((shares[name] or -1) - wanted) > 0.04 then
			shares[name] = wanted
			track:AdjustWeight(math.max(0.001, wanted), fade)
		end
	end
	return {
		start = function()
			local animator = model:FindFirstChildWhichIsA("Animator", true)
			for _, name in { "Idle", "Swim", "Reveal" } do
				local clip = model:FindFirstChild(name)
				if animator and clip and clip:IsA("Animation") then
					local track = animator:LoadAnimation(clip)
					track.Looped = name ~= "Reveal"
					track.Priority = Enum.AnimationPriority.Movement
					tracks[name] = track
				end
			end
			local slow = (30 / spec.studs) ^ 0.35 -- the bigger, the slower it beats
			for _, name in { "Idle", "Swim" } do
				if tracks[name] then
					tracks[name]:Play(0, if name == "Swim" then 1 else 0.001, slow)
					tracks[name].TimePosition = spec.shift % 4
				end
			end
			shares = { Swim = 1, Idle = 0 }
		end,
		draw = function(along, t, speed, calm, reveal)
			local at, bend = spec.path(along)
			local passed = math.clamp(t - before, 0, 0.1)
			before = t
			local wanted = if calm then 0 else math.clamp(bend * speed * 0.9, -0.16, 0.16)
			lean += (wanted - lean) * (1 - math.exp(-passed * 2.4)) -- it rolls into a bend; it never snaps
			if near or swayed then
				local ahead = if near then lean / 0.16 else 0
				for i, link in tail do
					link.now += (ahead - link.now) * (1 - math.exp(-passed * (3.4 - 0.7 * i)))
					ahead = link.now
					link.bone.CFrame = link.rest * CFrame.fromAxisAngle(link.axis, -Config.Sway * link.now)
				end
				swayed = near
			end
			model:PivotTo(at * CFrame.Angles(0, 0, lean))
			local clock = t + spec.shift
			local opening = tracks.Reveal
			if reveal and opening then
				if not opening.IsPlaying then
					opening:Play(0, 1, 0)
					shares.Reveal = 1
				end
				-- Its hatching movement follows the show's own clock to the frame.
				local swims = not calm and reveal > DONE
				opening.TimePosition = if calm then OPEN else math.clamp(reveal + LEAD, 0, opening.Length - 0.05)
				share("Reveal", if swims then 0 else 1, Config.Fade)
				share("Swim", if swims then 1 else 0, if swims then Config.Fade else 0)
				share("Idle", 0, 0)
			else
				-- It rests on open wings for a while every so often, the more the slower it goes.
				local glide = if speed <= 1 then 1 else math.clamp(0.35 + 1.5 * math.noise(clock * 0.07, 3.7), 0, 0.8)
				share("Idle", glide, Config.Fade)
				share("Swim", 1 - glide, Config.Fade)
			end
			for name, track in tracks do
				if name ~= "Reveal" then
					local pace = if calm then 0 else (30 / spec.studs) ^ 0.35
					if track.Speed ~= pace then
						track:AdjustSpeed(pace)
					end
				end
			end
			if aura then
				Aura.update(aura, clock, model:GetPivot(), calm, reveal, speed / spec.studs)
			end
			if voice then
				Voice.update(voice, loud, if calm or reveal then 1000 else clock % Config.Call)
			end
		end,
		detail = function(level, shadows)
			near = level >= 2
			if aura then
				Aura.setDetail(aura, level)
			end
			for _, part in solid do
				part.CastShadow = shadows
			end
		end,
		loud = function(on)
			loud = on
		end,
	}
end

return { new = new }
