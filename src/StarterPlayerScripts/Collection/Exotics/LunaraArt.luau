--!strict
-- The aura's own pictures, drawn by tools/MakeLunaraTextures.pl: white, with the shape in the alpha.
local PICTURES = {
	Flow = 140464009145940, -- braided filaments, runs along a current without a seam
	Soft = 108680890962677, -- light that fades to both sides
	Star = 82610478246309, -- a four-pointed glint
	Bubble = 134027147052804,
	Ripple = 136860995726828, -- one wavefront with a thin echo inside it
	Vortex = 77780195211057, -- a galaxy with two arms
}

local Art = {}
function Art.paint(thing: Beam | ParticleEmitter, name: string)
	(thing :: any).Texture = "rbxassetid://" .. (PICTURES :: any)[name]
end
return Art
