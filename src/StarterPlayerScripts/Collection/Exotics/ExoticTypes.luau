--!strict
-- What every renderer of a giant creature takes and gives. A renderer is a module here with one function, new(spec).
local ExoticRoute = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("ExoticRoute"))

export type Spec = {
	species: string, size: string, mutation: string,
	studs: number, -- its length or width
	path: ExoticRoute.Path, -- in the world
	floor: CFrame, -- the sand, or the water, its light falls on
	room: number, -- how wide something under it may open without leaving its owner's reef
	folder: Folder, -- everything it makes goes in here; destroying it removes all of it
	rich: boolean, -- false: the body only, with nothing made for effects
	shape: string?, -- "_Medium" for its lighter art; see ItemModels.shape
	shift: number, -- seconds added to its clock, so that no two act at the same moment
}
export type Art = {
	start: () -> (), -- once its folder is in the world
	-- `along` its path at `speed` studs a second. `calm` is Reduced Motion. `reveal`: seconds since it burst from its egg.
	draw: (along: number, t: number, speed: number, calm: boolean, reveal: number?) -> (),
	detail: (level: number, shadows: boolean) -> (), -- 3 everything, 2 less, 1 far away, 0 nothing but the body
	loud: (on: boolean) -> (),
}
export type Renderer = { new: (spec: Spec) -> Art }

return {}
