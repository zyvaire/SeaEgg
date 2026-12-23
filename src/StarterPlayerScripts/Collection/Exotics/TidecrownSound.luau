--!strict
-- The dragon's voice: a low flute call in a long underwater echo with each shockwave, a rush of water behind it, and a
-- soft hum close by. Heard from where the dragon is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("TidecrownConfig"))
local S = Config.Sound

local Sound = {}
export type Voice = { players: { AudioPlayer }, hum: AudioPlayer, wave: AudioPlayer, called: boolean, turn: number, on: boolean }

local function wire(from: Instance, to: Instance)
	local new = Instance.new("Wire")
	new.SourceInstance, new.TargetInstance = from, to
	new.Parent = to
end

local function player(id: string, speed: number, volume: number, to: Instance, parent: Instance): AudioPlayer
	local new = Instance.new("AudioPlayer")
	new.Asset = id
	new.PlaybackSpeed, new.Volume = speed, volume
	new.Parent = parent
	wire(new, to)
	return new
end

function Sound.new(mesh: BasePart, length: number): Voice
	local out = Instance.new("AudioEmitter")
	out:SetDistanceAttenuation({ [0] = 1, [length * 0.5] = 0.85, [length * 1.5] = 0.35, [length * 3.5] = 0 })
	out.Parent = mesh
	local muffled = Instance.new("AudioEqualizer") -- water swallows the high notes
	muffled.LowGain, muffled.MidGain, muffled.HighGain = 3, -2, -14
	muffled.Parent = mesh
	wire(muffled, out)
	local echo = Instance.new("AudioReverb")
	echo.DecayTime, echo.WetLevel, echo.DryLevel = 6, -2, -4
	echo.Parent = mesh
	wire(echo, muffled)
	local voice: Voice = { players = {}, hum = player(S.Hum, S.HumSpeed, S.HumVolume, muffled, mesh), wave = player(S.Wave, S.WaveSpeed, S.WaveVolume, muffled, mesh), called = true, turn = 0, on = false }
	voice.hum.Looping = true
	for _, id in S.Voice do
		table.insert(voice.players, player(id, S.VoiceSpeed, S.VoiceVolume, echo, mesh))
	end
	return voice
end

function Sound.update(voice: Voice, on: boolean, since: number)
	if voice.on ~= on then
		voice.on = on
		if on then
			voice.hum:Play()
		else
			voice.hum:Stop()
			voice.wave:Stop()
			for _, call in voice.players do
				call:Stop()
			end
		end
	end
	local calling = since < 2
	if calling and not voice.called and on then
		voice.turn = voice.turn % #voice.players + 1
		local call = voice.players[voice.turn]
		call.TimePosition = 0
		call:Play()
		voice.wave.TimePosition = 0
		voice.wave:Play()
	end
	voice.called = calling
end

return Sound
