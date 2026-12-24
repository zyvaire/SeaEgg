--!strict
-- What Riftfang's heat does to the water: embers from its vents, steam bubbles from its gills and wavering ribbons of hot
-- water over its back. Every vent breathes in its own time, and all of them work harder the faster it swims for its size.
-- Made once, then only switched and timed. The gills and tail wakes themselves are in Riftfang.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("RiftfangConfig"))

local Aura = {}
type Ribbon = { beam: Beam, turn: number }
export type Aura = { embers: { ParticleEmitter }, steam: { ParticleEmitter }, heat: { Ribbon }, scale: number, level: number, still: boolean, power: number, flow: number, breathed: number }

-- `socket(bone, p)` is an attachment on a bone, at a place in the space of the supplied model.
type Socket = (bone: string, p: Vector3) -> Attachment

local function emitter(name: string, picture: string, at: Attachment): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Name = name
	new.Texture = picture
	new.LightInfluence = 0
	new.Rate = 0
	new.Enabled = false
	new.SpreadAngle = Vector2.new(180, 180)
	new.Parent = at
	return new
end

local function swell(peak: number, spread: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, peak, spread), NumberSequenceKeypoint.new(1, 0) })
end

function Aura.new(socket: Socket, scale: number, fire: Color3, hot: Color3): Aura
	local aura: Aura = { embers = {}, steam = {}, heat = {}, scale = scale, level = 0, still = true, power = -1, flow = 1, breathed = -1 }
	local grain = math.sqrt(scale) -- a giant's embers are bigger, but not as much bigger as it is
	local vents = {
		{ "Skull", Vector3.new(2.85, 0.3, -3.2) }, { "Skull", Vector3.new(-2.85, 0.3, -3.2) },
		{ "Peduncle01", Vector3.new(0, 5, 0.9) }, { "Peduncle04", Vector3.new(0, 1.8, 4.4) }, { "Scythe", Vector3.new(0, 1.6, 7.6) },
	}
	for i, vent in vents do
		local ember = emitter("Ember", Config.Pictures.Ember, socket(vent[1] :: string, vent[2] :: Vector3))
		ember.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, fire:Lerp(hot, 0.55)), ColorSequenceKeypoint.new(0.35, fire), ColorSequenceKeypoint.new(1, fire:Lerp(Color3.new(0.2, 0, 0), 0.6)) })
		ember.Orientation = Enum.ParticleOrientation.VelocityParallel -- sparks drawn out along their way, not dots
		ember.Squash = NumberSequence.new(Config.EmberDraw, Config.EmberDraw * 0.4)
		ember.LightEmission = 0.5
		ember.Lifetime = NumberRange.new(1.2, 2.6)
		ember.Speed = NumberRange.new(1.5, 4.5)
		ember.Acceleration = Vector3.new(0, 1.4, 0)
		ember.Drag = 0.8
		ember.Size = swell(0.2 * grain, 0.1 * grain)
		table.insert(aura.embers, ember)
		if i <= 2 then
			local steam = emitter("Steam", Config.Pictures.Bubble, ember.Parent :: Attachment)
			steam.Color = ColorSequence.new(Color3.fromRGB(255, 236, 214))
			steam.LightEmission = 0.3
			steam.Lifetime = NumberRange.new(0.8, 2.2)
			steam.Speed = NumberRange.new(1.5, 5)
			steam.Acceleration = Vector3.new(0, 5, 0)
			steam.Drag = 1
			steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2 * grain), NumberSequenceKeypoint.new(1, 0.8 * grain, 0.35 * grain) })
			steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1) })
			table.insert(aura.steam, steam)
		end
	end
	for i = 1, Config.Heat.Count do
		local z = -3.6 + 2.3 * i
		local bone = if z < 0 then "Skull" else "Peduncle01"
		local side = if i % 2 == 0 then 0.9 else -0.9
		local low, high = socket(bone, Vector3.new(side, 1.6, z)), socket(bone, Vector3.new(side * 1.5, 6.2, z + 2.4))
		low.Axis, high.Axis = -Vector3.zAxis, -Vector3.zAxis -- up, in the space of its bones
		local ribbon = Instance.new("Beam")
		ribbon.Name = "HotWater"
		ribbon.Attachment0, ribbon.Attachment1 = low, high
		ribbon.FaceCamera = true
		ribbon.Segments = 10
		ribbon.Texture = Config.Pictures.Flow
		ribbon.TextureMode = Enum.TextureMode.Stretch
		ribbon.TextureLength = 1
		ribbon.TextureSpeed = 0.35 + 0.1 * i
		ribbon.LightInfluence, ribbon.LightEmission = 0, 0.5
		ribbon.Color = ColorSequence.new(hot, Color3.fromRGB(214, 240, 255))
		ribbon.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 1 - Config.Heat.Seen), NumberSequenceKeypoint.new(1, 1) })
		ribbon.Width0, ribbon.Width1 = 1.1 * scale, 2.1 * scale
		ribbon.ZOffset = -0.5
		ribbon.Enabled = false
		ribbon.Parent = low
		table.insert(aura.heat, { beam = ribbon, turn = i * 1.7 })
	end
	return aura
end

-- Each vent swells and dies down by itself: from a third of the usual to nearly twice as much.
local function breath(aura: Aura, i: number): number
	return math.clamp(1 + 1.7 * math.noise(math.max(0, aura.breathed) * 0.45, i * 7.3), 0.35, 1.9) * aura.flow
end

local function refresh(aura: Aura)
	local share = if aura.still or aura.level < 2 then 0 elseif aura.level == 2 then 0.5 else 1
	for i, ember in aura.embers do
		ember.Rate = Config.Embers * share * breath(aura, i) * (1 + 5 * math.max(0, aura.power))
		ember.Enabled = share > 0
	end
	for i, steam in aura.steam do
		steam.Rate = Config.Steam * share * breath(aura, i + 9) * (1 + math.max(0, aura.power))
		steam.Enabled = share > 0
	end
	for i, ribbon in aura.heat do
		ribbon.beam.Enabled = share == 1 or (share > 0 and i % 2 == 0)
	end
end

function Aura.setDetail(aura: Aura, level: number)
	aura.level = level
	refresh(aura)
end

-- `reveal`: seconds since it burst from its egg. The magma pours out of it at first and settles.
-- `pace`: how fast it swims, in its own lengths a second.
function Aura.update(aura: Aura, t: number, calm: boolean, reveal: number?, pace: number)
	local power = if reveal then math.ceil(math.clamp(1 - reveal / Config.Settle, 0, 1) * 10) / 10 else 0
	local breathed = math.floor(t * 3) / 3 -- three times a second is plenty
	if aura.still ~= calm or aura.power ~= power or (aura.level >= 2 and not calm and aura.breathed ~= breathed) then
		aura.still, aura.power, aura.breathed = calm, power, breathed
		aura.flow = math.clamp(0.7 + 3 * pace, 0.7, 1.6)
		refresh(aura)
	end
	if calm or aura.level < 2 then
		return
	end
	for _, ribbon in aura.heat do
		ribbon.beam.CurveSize0 = aura.scale * 1.7 * math.sin(t * 1.9 + ribbon.turn)
		ribbon.beam.CurveSize1 = aura.scale * 1.7 * math.sin(t * 1.5 + ribbon.turn * 2 + 1)
	end
end

return Aura
