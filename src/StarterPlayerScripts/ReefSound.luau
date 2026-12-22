--!strict
-- The quiet sound of the reef, on this client only: two long beds, a low one in the deep, stray bubbles that come from a
-- place, far calls, and one soft bed for each nest. All of it stays under the guardians, the eggs and the hatching.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Config = (require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("ReefLifeConfig") :: ModuleScript) :: any)
local Sound = Config.Sound
local random = Random.new()

local folder = Instance.new("Folder")
folder.Name = "ReefSoundLocal"
folder.Parent = SoundService

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end
local output = Instance.new("AudioDeviceOutput")
output.Parent = folder
local master = Instance.new("AudioFader")
master.Volume = Sound.Volume
master.Parent = folder
wire(master, output)

local function player(id: number, looped: boolean, speed: number, lowpass: number?): (AudioPlayer, AudioFader)
	local p = Instance.new("AudioPlayer")
	if id > 0 then
		p.Asset = "rbxassetid://" .. id
	end
	p.Looping, p.PlaybackSpeed = looped, speed
	p.Parent = folder
	local fader = Instance.new("AudioFader")
	fader.Volume = 0
	fader.Parent = p
	if lowpass then
		local filter = Instance.new("AudioFilter")
		filter.FilterType, filter.Frequency = Enum.AudioFilterType.Lowpass24dB, lowpass
		filter.Parent = p
		wire(p, filter)
		wire(filter, fader)
	else
		wire(p, fader)
	end
	return p, fader
end

------------------------------------------------------------------ beds
type Bed = { player: AudioPlayer, fader: AudioFader, volume: number, level: (Vector3) -> number }
local beds: { Bed } = {}
local function addBed(b: any, level: (Vector3) -> number)
	local p, fader = player(b.id, true, b.speed or 1, b.lowpass)
	wire(fader, master)
	table.insert(beds, { player = p, fader = fader, volume = b.volume, level = level })
end
for _, b in Sound.Beds do
	addBed(b, if b.where == "deep" then function(eye) return math.clamp((eye.Z - 480) / 260, 0, 1) end else function() return 1 end)
end
for _, b in Sound.Nests do
	addBed(b, function(eye)
		return math.clamp(1 - (b.at - eye).Magnitude / b.reach, 0, 1) ^ 0.7
	end)
end

------------------------------------------------------------------ sounds that come from somewhere
-- A listener and emitters of their own, so no other sound in the game is heard twice.
local listener = Instance.new("AudioListener")
listener.AudioInteractionGroup = "SeaEggReef"
listener.Parent = workspace.CurrentCamera
wire(listener, master)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	listener.Parent = workspace.CurrentCamera
end)
local place = Instance.new("Part")
place.Name, place.Size, place.Transparency = "ReefSoundPlace", Vector3.one, 1
place.Anchored, place.CanCollide, place.CanTouch, place.CanQuery, place.CastShadow = true, false, false, false, false
place.Parent = workspace

type Voice = { player: AudioPlayer, fader: AudioFader, spot: Attachment }
local function voice(lowpass: number?): Voice
	local p, fader = player(0, false, 1, lowpass)
	local spot = Instance.new("Attachment")
	spot.Parent = place
	local emitter = Instance.new("AudioEmitter")
	emitter.AudioInteractionGroup = "SeaEggReef"
	emitter:SetDistanceAttenuation({ [0] = 1, [15] = 0.8, [50] = 0.35, [120] = 0.08, [220] = 0 })
	emitter.Parent = spot
	wire(fader, emitter)
	return { player = p, fader = fader, spot = spot }
end
local function say(v: Voice, ids: { number }, volume: number, speed: number, at: Vector3)
	if v.player.IsPlaying then
		return
	end
	v.player.Asset = "rbxassetid://" .. ids[random:NextInteger(1, #ids)]
	v.player.PlaybackSpeed = speed
	v.player.TimePosition = 0
	v.fader.Volume = volume
	v.spot.WorldPosition = at
	v.player:Play()
end
local function around(eye: Vector3, reach: number): Vector3
	local a = random:NextNumber(0, math.pi * 2)
	return eye + Vector3.new(math.cos(a) * reach, random:NextNumber(-4, 6), math.sin(a) * reach)
end
local function every(range: NumberRange, act: (Vector3) -> ())
	task.spawn(function()
		while true do
			task.wait(random:NextNumber(range.Min, range.Max))
			act(workspace.CurrentCamera.CFrame.Position)
		end
	end)
end
local small, wide, far = voice(), voice(), voice(Sound.Calls.lowpass)
every(Sound.Bubbles.every, function(eye)
	-- From a rock if one is near, so the bubbles seen and heard agree.
	local best, closest = around(eye, 26), 70
	for _, at in Config.BubbleRocks do
		local away = (at - eye).Magnitude
		if away < closest and random:NextNumber() < 0.7 then
			best, closest = at, away
		end
	end
	say(small, Sound.Bubbles.ids, Sound.Bubbles.volume, random:NextNumber(0.8, 1.15), best)
end)
every(Sound.Swells.every, function(eye)
	say(wide, Sound.Swells.ids, Sound.Swells.volume, random:NextNumber(0.6, 0.85), around(eye, 20))
end)
every(Sound.Calls.every, function(eye)
	say(far, Sound.Calls.ids, Sound.Calls.volume, random:NextNumber(Sound.Calls.speed.Min, Sound.Calls.speed.Max), around(eye, 12))
end)

local held = 0
RunService.Heartbeat:Connect(function(dt)
	held += dt
	if held < 0.15 then
		return
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	local ease = 1 - math.exp(-held * 1.4)
	held = 0
	for _, bed in beds do
		local want = bed.volume * bed.level(eye)
		bed.fader.Volume += (want - bed.fader.Volume) * ease
		-- Beds nobody can hear are not running.
		if want > 0.001 and not bed.player.IsPlaying then
			bed.player:Play()
		elseif want <= 0.001 and bed.fader.Volume < 0.002 and bed.player.IsPlaying then
			bed.player:Stop()
		end
	end
end)
