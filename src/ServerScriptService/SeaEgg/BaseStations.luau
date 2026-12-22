--!strict
-- Rules for using a base. Every future station action (hatch, collect, train, upgrade, deliver)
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

function BaseStations.getCreature(base: BaseService.Base, slot: number): Model?
	for _, model in base.contents:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("CreatureSlot") == slot then
			return model
		end
	end
	return nil
end

function BaseStations.getFreeSlot(base: BaseService.Base): number?
	for slot in base.creatures do
		if not BaseStations.getCreature(base, slot) then
			return slot
		end
	end
	return nil
end

-- Shows a creature at a slot, `height` studs above the sand. False if the slot is missing or taken.
function BaseStations.placeCreature(base: BaseService.Base, slot: number, model: Model, height: number): boolean
	local anchor = base.creatures[slot]
	if not anchor or BaseStations.getCreature(base, slot) then
		return false
	end
	model:SetAttribute("CreatureSlot", slot)
	model:PivotTo(anchor.WorldCFrame + Vector3.new(0, height, 0))
	model.Parent = base.contents
	return true
end

return BaseStations
