--!strict
-- Draws any exotic that has only a model: no code of its own is needed. It follows its path, sways gently, plays the
-- looped Animation named "Swim" if its model has one, and gets the sparkles and colours of its mutation. Attachments, beams
-- and particles kept inside the model travel and grow with it; they are switched off when it is far away.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local ItemModels = require(shared:WaitForChild("ItemModels"))
local MutationFx = require(script.Parent.Parent:WaitForChild("MutationFx"))
local Exotic = require(script.Parent:WaitForChild("ExoticTypes"))

return {
	new = function(spec: Exotic.Spec): Exotic.Art
		local model = ItemModels.creature(spec.species, spec.size, spec.mutation, spec.shape)
		model.Parent = spec.folder
		local effects: { Instance } = {}
		if spec.rich then
			MutationFx.apply(model, spec.mutation, 2)
		end
		for _, thing in model:GetDescendants() do
			if thing:IsA("ParticleEmitter") or thing:IsA("Beam") or thing:IsA("Trail") or thing:IsA("Light") then
				(thing :: any).Enabled = false
				table.insert(effects, thing)
			end
		end
		return {
			start = function()
				local clip = model:FindFirstChild("Swim", true)
				local animator = model:FindFirstChildWhichIsA("Animator", true)
				if clip and clip:IsA("Animation") and animator then
					local track = animator:LoadAnimation(clip)
					track.Looped = true
					track:Play(0)
				end
			end,
			draw = function(along, t, speed, calm)
				t += spec.shift
				local root, bend = spec.path(along)
				local pace = math.sqrt(30 / spec.studs)
				local sway = if calm then 0 else 0.05 * math.sin(t * 1.6 * pace)
				model:PivotTo(root * CFrame.Angles(0, sway, math.clamp(bend * speed * 1.4, -0.35, 0.35)))
			end,
			detail = function(level, shadows)
				for _, thing in effects do
					(thing :: any).Enabled = level >= 2 or (level == 1 and not thing:IsA("ParticleEmitter"))
				end
				;(model.PrimaryPart :: BasePart).CastShadow = shadows
			end,
			loud = function() end,
		}
	end,
}
