--!strict
-- Short sounds and bubble bursts for egg events. Only files that ship with the Roblox player are used, so
-- there is nothing to approve or download.
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local EggEffects = {}

type Note = { file: string, speed: number, volume: number, after: number, stop: number?, soft: number? } -- soft: muffled above this many hertz
local SOUNDS: { [string]: { Note } } = {
	Pickup = {
		{ file = "action_jump_land.mp3", speed = 1.7, volume = 0.9, after = 0 },
		{ file = "impact_water.mp3", speed = 1.8, volume = 0.35, after = 0.03 },
		{ file = "action_jump.mp3", speed = 1.6, volume = 0.4, after = 0.09 },
	},
	Drop = { { file = "impact_water.mp3", speed = 1.3, volume = 0.35, after = 0 } },
	Caught = {
		{ file = "impact_explosion_03.mp3", speed = 1.4, volume = 0.35, after = 0, stop = 0.9 },
		{ file = "impact_water.mp3", speed = 0.8, volume = 0.9, after = 0 },
	},
	Place = { { file = "action_jump_land.mp3", speed = 1.4, volume = 0.6, after = 0 } },
	-- An egg meeting the sand: a dull, muffled bump.
	Settle = {
		{ file = "action_jump_land.mp3", speed = 0.75, volume = 1, after = 0, soft = 520 },
		{ file = "impact_water.mp3", speed = 0.7, volume = 0.3, after = 0.02, stop = 0.9, soft = 900 },
	},
	Crack = {
		{ file = "action_jump_land.mp3", speed = 2.4, volume = 0.6, after = 0 },
		{ file = "action_jump_land.mp3", speed = 2.8, volume = 0.7, after = 0.17 },
	},
	Hatch = {
		{ file = "impact_water.mp3", speed = 1.5, volume = 0.6, after = 0 },
		{ file = "action_jump.mp3", speed = 1.5, volume = 0.45, after = 0.06 },
		{ file = "action_jump.mp3", speed = 2, volume = 0.45, after = 0.2 },
	},
	-- Added on top of Hatch: 1 for silver and gold, 2 for diamond, 3 for rainbow and abyssal.
	Fanfare1 = { { file = "action_jump.mp3", speed = 2.5, volume = 0.45, after = 0.34 } },
	Fanfare2 = {
		{ file = "action_jump.mp3", speed = 2.4, volume = 0.5, after = 0.32 },
		{ file = "action_jump.mp3", speed = 2.8, volume = 0.5, after = 0.44 },
		{ file = "action_jump.mp3", speed = 3.2, volume = 0.5, after = 0.56 },
	},
	Fanfare3 = {
		{ file = "impact_explosion_03.mp3", speed = 0.8, volume = 0.45, after = 0, stop = 1.4 },
		{ file = "action_jump.mp3", speed = 2, volume = 0.55, after = 0.3 },
		{ file = "action_jump.mp3", speed = 2.5, volume = 0.55, after = 0.42 },
		{ file = "action_jump.mp3", speed = 3, volume = 0.55, after = 0.54 },
		{ file = "action_jump.mp3", speed = 4, volume = 0.55, after = 0.7 },
	},
	-- Guardian
	Wake = {
		{ file = "action_get_up.mp3", speed = 0.5, volume = 0.9, after = 0 },
		{ file = "impact_explosion_03.mp3", speed = 0.55, volume = 0.5, after = 0.45, stop = 1.4 },
	},
	Lunge = { { file = "action_get_up.mp3", speed = 0.7, volume = 1, after = 0 }, { file = "impact_water.mp3", speed = 0.6, volume = 0.6, after = 0.45 } },
	-- For this player only
	Safe = {
		{ file = "action_jump.mp3", speed = 1.2, volume = 0.45, after = 0 },
		{ file = "action_jump.mp3", speed = 1.5, volume = 0.45, after = 0.12 },
		{ file = "action_jump.mp3", speed = 1.8, volume = 0.5, after = 0.24 },
	},
}

local output = Instance.new("AudioDeviceOutput")
output.Name = "EggOutput"
output.Parent = SoundService

-- Plays from `from` in the world, or straight to the speakers when it is nil.
function EggEffects.play(name: string, from: Instance?)
	for _, note in SOUNDS[name] or {} do
		local player = Instance.new("AudioPlayer")
		player.Asset = "rbxasset://sounds/" .. note.file
		player.PlaybackSpeed = note.speed
		player.Volume = note.volume
		local wire = Instance.new("Wire")
		wire.SourceInstance = player
		if note.soft then
			local muffle = Instance.new("AudioFilter")
			muffle.FilterType = Enum.AudioFilterType.Lowpass24dB
			muffle.Frequency = note.soft
			muffle.Parent = player
			local first = Instance.new("Wire")
			first.SourceInstance, first.TargetInstance = player, muffle
			first.Parent = player
			wire.SourceInstance = muffle
		end
		if from then
			local emitter = Instance.new("AudioEmitter")
			emitter:SetDistanceAttenuation({ [0] = 1, [30] = 0.8, [140] = 0.15, [240] = 0 })
			emitter.Parent = from
			wire.TargetInstance = emitter
			Debris:AddItem(emitter, 5)
		else
			wire.TargetInstance = output
		end
		wire.Parent = player
		player.Parent = from or SoundService
		task.delay(note.after, function()
			player:Play()
		end)
		Debris:AddItem(player, note.after + (note.stop or 4))
	end
end

-- A ring of round bubbles that pop outward and drift up. `size` 1 is about one diver across.
function EggEffects.burst(at: Vector3, size: number, sound: string?, colour: Color3?)
	local holder = Instance.new("Attachment")
	holder.WorldPosition = at
	holder.Parent = workspace.Terrain
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/whiteCircle.png"
	bubbles.Color = ColorSequence.new(colour or Color3.fromRGB(206, 248, 255))
	bubbles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15 * size, 0.1 * size),
		NumberSequenceKeypoint.new(0.3, 0.45 * size, 0.3 * size),
		NumberSequenceKeypoint.new(1, 0.2 * size, 0.1 * size),
	})
	bubbles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.6, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	bubbles.Lifetime = NumberRange.new(0.5, 1.3)
	bubbles.Speed = NumberRange.new(5 * size, 13 * size)
	bubbles.SpreadAngle = Vector2.new(180, 180)
	bubbles.Drag = 4
	bubbles.Acceleration = Vector3.new(0, 7, 0)
	bubbles.LightInfluence = 0
	bubbles.Enabled = false
	bubbles.Parent = holder
	bubbles:Emit(math.floor(16 + 10 * size))
	if sound then
		EggEffects.play(sound, holder)
	end
	Debris:AddItem(holder, 5)
end

return EggEffects
