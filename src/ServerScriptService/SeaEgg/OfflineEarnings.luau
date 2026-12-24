--!strict
-- What placed creatures earned while their owner was away. Plain arithmetic on a saved profile: no clock, no
-- services, so it can be tested with any times.
local Config = require(script.Parent.DataConfig).Offline

export type Award = { amount: number, away: number, counted: number, rate: number, share: number }

local OfflineEarnings = {}

-- `rate` is Shells per second of everything placed at the last save. `from` and `to` are Unix times.
function OfflineEarnings.between(rate: number, from: number, to: number): Award
	local away = math.max(0, to - from)
	local counted = math.min(away, Config.Longest)
	return { amount = rate * counted * Config.Share, away = away, counted = counted, rate = rate, share = Config.Share }
end

return OfflineEarnings
