--!strict
-- Rules for using a base. Every future station action (collect, train, upgrade)
-- should pass canUse on the server before it changes anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("BaseLayout"))
local BaseService = require(script.Parent.BaseService)

local BaseStations = {}

-- Returns true, or false and why: "NotOwner", "NoStation", "NotAlive" or "TooFar".
function BaseStations.canUse(player: Player, base: BaseService.Base, station: string): (boolean, string?)
	if base.owner ~= player then
		return false, "NotOwner"
	end
	local anchor, spot = base.stations[station], Layout.Stations[station]
	if not anchor or not spot then
		return false, "NoStation"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return false, "NotAlive"
	end
	local away = (character:GetPivot().Position - anchor.WorldPosition) * Vector3.new(1, 0, 1)
	if away.Magnitude > spot.reach then
		return false, "TooFar"
	end
	return true, nil
end

return BaseStations
