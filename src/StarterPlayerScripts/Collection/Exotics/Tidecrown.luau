--!strict
-- Draws one Tidecrown for ExoticView: its body on the path it is given, its energy and its voice.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("TidecrownConfig"))
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Aura = require(script.Parent:WaitForChild("TidecrownAura"))
local Body = require(script.Parent:WaitForChild("TidecrownBody"))
local Voice = require(script.Parent:WaitForChild("TidecrownSound"))
local Exotic = require(script.Parent:WaitForChild("ExoticTypes"))

return {
	new = function(spec: Exotic.Spec): Exotic.Art
		local rig = Body.new(ItemModels.lighter(spec.species, spec.shape) or shared:WaitForChild("TidecrownModel") :: Model, spec.studs, spec.folder)
		rig.path = spec.path
		local skins = ExoticConfig.Kinds.Tidecrown.skins :: { [string]: string }
		rig.mesh.TextureID = skins[spec.mutation] or rig.mesh.TextureID
		local look = Config.Looks[spec.mutation] or Config.Looks.Normal
		local aura = if spec.rich then Aura.new(rig, look, spec.folder) else nil
		local voice = if spec.rich then Voice.new(rig.mesh, spec.studs) else nil
		local loud = false
		return {
			start = function()
				Body.play(rig)
			end,
			draw = function(along, t, _, calm, reveal)
				t += spec.shift
				Body.stroke(rig, if calm then 0 else Config.Stroke(rig.length))
				local turn = Body.pose(rig, along)
				if aura then
					Aura.update(aura, rig, along, t, turn, calm)
				end
				if voice then
					Voice.update(voice, loud, if calm then 1000 else reveal or Aura.since(t))
				end
			end,
			detail = function(level, shadows)
				rig.mesh.CastShadow = shadows
				if aura then
					Aura.setDetail(aura, level)
				end
			end,
			loud = function(on)
				loud = on
			end,
		}
	end,
}
