--!strict
-- Edit-mode tool for Task 09C. require(a clone of this module)() makes the 09B bubbles and drifting specks round and small,
-- and lets the long 09B rocks come into view from further away. require(another clone)("remove") puts the 09B values back.
-- Both are safe to run again: every run starts from the old values, which are kept in Tune09C attributes.
-- Run it again after BuildCoralReef, BuildSanctuary or ReefPolish09B. It can go before or after PlaceTidegarden.
local RunService = game:GetService("RunService")

local ROUND = "rbxasset://textures/whiteCircle.png" -- glow.png is a star with spikes, and flared up close to the lens
local BUBBLE, SPECK = 0.25, 0.12 -- studs across at their largest
local QUIET = Vector3.new(52, 0, 664) -- the vent here blew its bubbles across an egg and Ember Lion
-- Rocks have no simple shape for the distance, so they come and go whole. At this many times their own size away that is
-- 27 pixels on a screen 763 pixels high. Long ones used to do it at 38.
local ROCK = 20

local function restore(root: Instance)
	for _, item in root:GetDescendants() do
		if item:IsA("ParticleEmitter") and item:GetAttribute("Tune09CTexture") then
			item.Texture = item:GetAttribute("Tune09CTexture") :: string
			item.Size = item:GetAttribute("Tune09CSize") :: NumberSequence
			item:SetAttribute("Tune09CTexture", nil)
			item:SetAttribute("Tune09CSize", nil)
			if item:GetAttribute("Tune09COff") then
				item.Enabled = true
				item:SetAttribute("Tune09COff", nil)
			end
		elseif item:GetAttribute("Tune09CFarAt") then
			item:SetAttribute("FarAt", item:GetAttribute("Tune09CFarAt"))
			item:SetAttribute("Tune09CFarAt", nil)
		end
	end
end

-- Scales the whole size curve, so bubbles still grow on their way up.
local function soften(emitter: ParticleEmitter, most: number)
	local widest = 0
	for _, key in emitter.Size.Keypoints do
		widest = math.max(widest, key.Value + key.Envelope)
	end
	local scale = math.min(1, most / widest)
	local keys = {}
	for i, key in emitter.Size.Keypoints do
		keys[i] = NumberSequenceKeypoint.new(key.Time, key.Value * scale, key.Envelope * scale)
	end
	emitter:SetAttribute("Tune09CTexture", emitter.Texture)
	emitter:SetAttribute("Tune09CSize", emitter.Size)
	emitter.Texture = ROUND
	emitter.Size = NumberSequence.new(keys)
end

return function(action: string?): string
	assert(not RunService:IsRunning(), "Stop Play first")
	local want = action or "apply"
	assert(want == "apply" or want == "remove", 'Use "apply" or "remove"')
	local reef = assert(workspace:FindFirstChild("SeaEggCoralReef"), "No reef here")
	local home = assert(workspace:FindFirstChild("SeaEggSanctuary"), "No sanctuary here")
	local water = assert(home:FindFirstChild("Water"), "No Water in the sanctuary")
	local vents = assert(reef:FindFirstChild("Vents"), "No Vents in the reef")
	local polish = assert(reef:FindFirstChild("Polish09B"), "No Polish09B in the reef")

	restore(reef)
	restore(water)
	if want == "remove" then
		return "TuneReef09C removed, the 09B values are back"
	end

	local bubbles, specks, rocks = 0, 0, 0
	for _, item in vents:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			soften(item, BUBBLE)
			local from = item.Parent :: any
			local at: Vector3 = if from:IsA("Attachment") then from.WorldPosition else from.Position
			if item.Enabled and (at * Vector3.new(1, 0, 1) - QUIET).Magnitude < 4 then
				item.Enabled = false
				item:SetAttribute("Tune09COff", true)
			end
			bubbles += 1
		end
	end
	for _, place in { reef, water } do
		local drift = place:FindFirstChild("Drift")
		local emitter = drift and drift:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			soften(emitter, SPECK)
			specks += 1
		end
	end
	for _, item in polish:GetDescendants() do
		local far = item:GetAttribute("FarAt") :: number?
		if far and item:IsA("BasePart") and item.Name == "Rock" then
			local further = math.max(item.Size.X, item.Size.Y, item.Size.Z) * ROCK
			if further > far then
				item:SetAttribute("Tune09CFarAt", far)
				item:SetAttribute("FarAt", further)
				rocks += 1
			end
		end
	end
	return `TuneReef09C: {bubbles} bubble and {specks} speck emitters made round, {rocks} rocks seen from further away`
end
