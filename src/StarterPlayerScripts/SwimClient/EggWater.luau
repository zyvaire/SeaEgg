--!strict
-- Small water and sand effects for handling an egg. Few particles, short lives, nothing on the screen itself.
-- The caller decides when they are allowed: none of these run with reduced motion.
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))

local EggWater = {}
local SEEN_WITHIN = 110
local SAND = Color3.fromRGB(182, 146, 96) -- darker than the sunlit floor, or it could not be seen on it
local NEST = Vector3.yAxis * 0.45 -- eggs stand a little way into the sand of a nest
local DEEP = Color3.fromRGB(84, 186, 232) -- bubbles start in this against pale sand
local FOAM = Color3.fromRGB(222, 249, 255) -- and end in this against blue water

local function share(): number -- phones draw about half
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 0.55 else 1
end

local function near(at: Vector3): boolean
	return (at - workspace.CurrentCamera.CFrame.Position).Magnitude < SEEN_WITHIN
end

local function spot(at: Vector3, life: number?): Attachment
	local holder = Instance.new("Attachment")
	holder.Name = "EggWater"
	holder.Parent = workspace.Terrain
	holder.WorldPosition = at
	if life then
		Debris:AddItem(holder, life)
	end
	return holder
end

local function fade(from: number, middle: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, from),
		NumberSequenceKeypoint.new(0.6, middle),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- Round bubbles that wobble upward.
local function bubbles(parent: Instance, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "Bubbles"
	e.Texture = "rbxasset://textures/whiteCircle.png"
	e.Color = ColorSequence.new(DEEP, FOAM)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05 * size, 0.03 * size),
		NumberSequenceKeypoint.new(0.4, 0.11 * size, 0.07 * size),
		NumberSequenceKeypoint.new(1, 0.14 * size, 0.08 * size),
	})
	e.Transparency = fade(0.15, 0.3)
	e.Lifetime = NumberRange.new(0.8, 1.7)
	e.Speed = NumberRange.new(1.5, 5) -- quickly apart, then up
	e.SpreadAngle = Vector2.new(85, 85)
	e.Acceleration = Vector3.new(0, 4.5, 0)
	e.Drag = 2.6
	e.LightInfluence = 0.2
	e.Enabled = false
	e.Parent = parent
	return e
end

-- Soft sand pushed outward along the floor in a ring, which hangs a moment and sinks.
local function sand(at: Vector3, reach: number, count: number, strength: number)
	local holder = Instance.new("Part")
	holder.Name = "EggWater"
	holder.Anchored = true
	holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = false, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(reach * 1.1, 0.1, reach * 1.1)
	holder.CFrame = CFrame.new(at + Vector3.yAxis * 0.12)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Color = ColorSequence.new(SAND)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4 * reach),
		NumberSequenceKeypoint.new(0.35, 0.75 * reach),
		NumberSequenceKeypoint.new(1, 1.1 * reach),
	})
	e.Transparency = fade(1 - strength, 1 - strength * 0.55)
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(4.4 * reach, 5.4 * reach) -- nearly even, so it stays a ring
	e.Drag = 4.5
	e.Acceleration = Vector3.new(0, -0.5, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-25, 25)
	e.LightInfluence = 0
	e.Enabled = false
	e.Parent = holder
	holder.Parent = workspace
	e:Emit(math.max(4, math.floor(count * share())))
	Debris:AddItem(holder, 1.6)
end

-- Hands close on an egg in its nest: the sand it sat in starts to loosen.
function EggWater.loosen(floor: Vector3, height: number)
	floor += NEST
	if near(floor) then
		sand(floor, height * 0.36, 12, 0.55)
		bubbles(spot(floor + Vector3.yAxis * 0.3, 3), 0.8 + height * 0.08):Emit(math.ceil(5 * share()))
	end
end

-- It comes free: sand swirls where it was, and bubbles trapped under it rise.
function EggWater.lift(floor: Vector3, height: number)
	floor += NEST
	if not near(floor) then
		return
	end
	sand(floor, height * 0.42, 20, 0.8)
	local e = bubbles(spot(floor + Vector3.yAxis * 0.3, 4), 1.1 + height * 0.12)
	e.Lifetime = NumberRange.new(1.1, 2.1)
	e.Acceleration = Vector3.new(0, 7, 0)
	e.Rate = 26 * share()
	e.Enabled = true
	e:Emit(math.ceil(6 * share()))
	task.delay(0.8, function()
		e.Enabled = false
	end)
end

-- It touches the sand.
function EggWater.contact(floor: Vector3, height: number)
	if not near(floor) then
		return
	end
	sand(floor, height * 0.46, 26, 0.9)
	local holder = spot(floor + Vector3.yAxis * 0.3, 4)
	bubbles(holder, 0.9 + height * 0.09):Emit(math.ceil(8 * share()))
	EggEffects.play("Settle", holder)
end

-- Now and then a few bubbles slip out from under an egg being carried; more when it is hurried along.
export type Leak = { step: (at: Vector3, height: number, hurry: number) -> (), stop: () -> () }
function EggWater.leak(): Leak
	local holder = spot(Vector3.zero, nil)
	local small = bubbles(holder, 1.1)
	local due = os.clock() + 0.8 + math.random() * 1.2
	return {
		step = function(at, height, hurry)
			if os.clock() < due then
				return
			end
			due = os.clock() + (1.1 + math.random() * 1.7) * (1 - 0.75 * hurry) / share()
			if near(at) then
				local angle = math.random() * math.pi * 2
				holder.WorldPosition = at + Vector3.new(math.cos(angle) * 0.4, -0.1, math.sin(angle) * 0.4) * height
				small:Emit(math.random(2, 3 + math.floor(hurry * 2)))
			end
		end,
		stop = function()
			Debris:AddItem(holder, 2)
		end,
	}
end

return EggWater
