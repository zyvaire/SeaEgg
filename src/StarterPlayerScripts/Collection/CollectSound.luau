--!strict
-- The sound of collecting: a soft underwater pop, a small bell that climbs while the player keeps going, a light touch as
-- Shells reach the counter, and a glassy shine for large piles. A few players are reused and a limiter sits on the
-- end, so sweeping a full reef never gets loud. Free library sounds (Pro Sound Effects and APM on Roblox) and one that
-- ships with Roblox. The bubbles are already part of the reef's own sound.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local POP = "rbxassetid://9125409816" -- bubbles, cut short
local BELL = "rbxassetid://9116223893" -- a struck triangle, slowed until it is soft
local TOUCH = "rbxasset://sounds/action_jump.mp3"
local SHINE = "rbxassetid://1841209807" -- glass
local STEPS = { 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2 } -- a five-note scale, so any run sounds in tune
local STREAK_FOR = 1.8 -- seconds before the climb starts over

local CollectSound = {}
local random = Random.new()

local folder = Instance.new("Folder")
folder.Name = "ShellSoundLocal"
folder.Parent = SoundService
local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end
local output = Instance.new("AudioDeviceOutput")
output.Parent = folder
local limiter = Instance.new("AudioLimiter")
limiter.MaxLevel = -9
limiter.Parent = folder
wire(limiter, output)
local master = Instance.new("AudioFader")
master.Volume = 0.8
master.Parent = folder
wire(master, limiter)

type Voice = { players: { AudioPlayer }, at: number, last: number, gap: number, hold: number }
-- `gap` is the least time between two of the same, `hold` how long one plays before it fades.
local function voice(asset: string, count: number, gap: number, hold: number): Voice
	local players = {}
	for i = 1, count do
		local p = Instance.new("AudioPlayer")
		p.Asset = asset
		p.Parent = folder
		wire(p, master)
		players[i] = p
	end
	return { players = players, at = 0, last = 0, gap = gap, hold = hold }
end
local pop, bell, touch, shine = voice(POP, 3, 0.08, 0.3), voice(BELL, 4, 0.06, 0.8), voice(TOUCH, 3, 0.07, 0.5), voice(SHINE, 1, 2.5, 1.3)

local function play(v: Voice, speed: number, volume: number)
	local now = os.clock()
	if now - v.last < v.gap then
		return
	end
	v.last = now
	v.at = v.at % #v.players + 1
	local p = v.players[v.at]
	p.PlaybackSpeed = speed * random:NextNumber(0.98, 1.02)
	p.Volume = volume
	p.TimePosition = 0
	p:Play()
	TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, v.hold), { Volume = 0 }):Play()
end

local streak, streakAt = 0, 0
function CollectSound.collect(large: boolean)
	local now = os.clock()
	streak = if now - streakAt < STREAK_FOR then streak + 1 else 1
	streakAt = now
	local step = STEPS[math.min(streak, #STEPS)]
	play(pop, 1.4 * step ^ 0.4, 0.7)
	play(bell, 0.55 * step, 0.4 / (1 + 0.12 * math.min(streak, 6)))
	if large then
		play(shine, 1.5, 0.3)
	end
end

function CollectSound.land(part: number) -- 0 for the first Shell to arrive, 1 for the last
	play(touch, 2.5 + 0.7 * part, 0.6)
end

return CollectSound
