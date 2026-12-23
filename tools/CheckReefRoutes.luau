-- Run as a ModuleScript from the Studio command bar.
return function()
	local shared = game.ReplicatedStorage.SeaEgg
	local cfg = require(shared.ExoticConfig)
	local routes = require(shared.ExoticRoute)
	local n = 0
	for id, kind in cfg.Kinds do
		for size, length in kind.studs do
			local plan = routes.plan(id, size)
			for i, band in cfg.Layers do
				local path = routes.path(plan, (i-1)*cfg.Phases)
				for j=0,359 do
					local y = path(j/360*math.max(40,plan.round)).Position.Y
					assert(y - length*kind.down >= band.low-0.01, id..size.." too low")
					assert(y + length*kind.up <= band.high+0.01, id..size.." too high")
					n += 1
				end
			end
		end
	end
	local first = {species="Tidecrown",size="Small",berth=0}
	local second = routes.find("Tidecrown","Small",{first})
	assert(second and second > 0 and second < cfg.Phases,"Second small pet must use lower water")
	return `PASS {n} height samples and lower reef preference`
end
