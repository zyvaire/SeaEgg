--!strict
-- Draws one Lunara for ExoticView: the eight body sections, and the crescent, crystals, currents and wakes round them.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("LunaraConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Aura = require(script.Parent:WaitForChild("LunaraAura"))
local Body = require(script.Parent:WaitForChild("LunaraBody"))
local Exotic = require(script.Parent:WaitForChild("ExoticTypes"))

return {
	new = function(spec: Exotic.Spec): Exotic.Art
		local template = shared:WaitForChild("LunaraModels")
		local name = if Config.Looks[spec.mutation] then spec.mutation else "Normal"
		local rig = Body.new(template, name, spec.studs, spec.folder, ItemModels.lighter(spec.species, spec.shape))
		local aura = if spec.rich then Aura.new(template, name, spec.studs, spec.floor, spec.room, spec.folder) else nil
		local frames: { CFrame } = {}
		if not aura and Config.Looks[name].rainbow then -- the aura paints this one; without it the plates still need colours
			for i, part in rig.parts do
				part.Color = Color3.fromHSV(i * 0.13 % 1, 0.75, 1)
			end
		end
		return {
			start = function() end,
			draw = function(along, t, speed, calm, reveal)
				t += spec.shift
				local root, bend = spec.path(along)
				local open = Body.pose(rig, root, t, bend * speed, calm, reveal)
				for i, part in rig.names do
					frames[i] = rig.frames[part] * rig.rests[i]
				end
				workspace:BulkMoveTo(rig.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
				if aura then
					Aura.update(aura, rig, root, t, open, calm)
				end
			end,
			detail = function(level, shadows)
				for _, part in rig.parts do
					part.CastShadow = shadows and not part.Name:find("Tip")
				end
				if aura then
					Aura.setDetail(aura, level)
				end
			end,
			loud = function() end, -- it has no voice of its own yet
		}
	end,
}
