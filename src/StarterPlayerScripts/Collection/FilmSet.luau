--!strict
-- Keeps the view clear while a hatch camera films. The show says every frame what the camera must see; whoever draws the
-- other creatures asks here which of them are in the way, and fades those on this screen only. Nobody has to say when it is
-- over: a shot that is not renewed runs out by itself, so nothing can stay faded after an error, a reset or a skip.
export type Shot = { eye: Vector3, middle: Vector3, radius: number }

local FilmSet = {}
local HOLD = 0.25 -- seconds a shot lasts after it was last named
local shots: { Shot } = {}
local named = -math.huge

function FilmSet.hold(new: { Shot })
	shots, named = new, os.clock()
end

function FilmSet.filming(): boolean
	return os.clock() - named < HOLD
end

-- Whether something of this size, there, hides what is being filmed or is tangled up with it.
function FilmSet.hides(at: Vector3, reach: number): boolean
	if not FilmSet.filming() then
		return false
	end
	for _, shot in shots do
		if (at - shot.middle).Magnitude < shot.radius * 0.7 + reach then
			return true
		end
		local way = shot.middle - shot.eye
		local far = way.Magnitude
		local along = (at - shot.eye):Dot(way) / math.max(far, 1e-3)
		if along > -reach and along < far then
			local aside = (at - shot.eye - way * along / math.max(far, 1e-3)).Magnitude
			if aside < shot.radius * math.clamp(along / far, 0, 1) + reach + 2 then
				return true
			end
		end
	end
	return false
end

return FilmSet
