--!strict
-- Demonstration only: a creature in every slot and an egg in every clam, to judge space and looks.
-- Runs when the Workspace attribute SeaEggPreview is true. Live bases start empty.
local ServerStorage = game:GetService("ServerStorage")

local BaseService = require(script.Parent.BaseService)
local BaseStations = require(script.Parent.BaseStations)

local BasePreview = {}

local function fill(base: BaseService.Base)
	local assets = ServerStorage:FindFirstChild("SeaEggAssets")
	local creature = assets and assets:FindFirstChild("SunnyPuff")
	local egg = assets and assets:FindFirstChild("SunstripeEgg")
	if not creature or not egg then
		warn("SeaEgg preview needs ServerStorage.SeaEggAssets")
		return
	end
	for slot in base.creatures do
		BaseStations.placeCreature(base, slot, creature:Clone() :: Model, 5)
	end
	local shown = egg:Clone() :: Model
	shown:PivotTo(base.stations.Incubator.WorldCFrame * CFrame.new(0, 4.6, -0.9))
	shown.Parent = base.contents
end

function BasePreview.start()
	for _, base in BaseService.getBases() do
		fill(base)
	end
	BaseService.onReleased(fill)
end

return BasePreview
