--!strict
-- Demonstration only: a creature at every BaseLayout position and an egg in every clam, to judge space and looks.
-- Runs when the Workspace attribute SeaEggPreview is true. Live bases start empty.
local ServerStorage = game:GetService("ServerStorage")

local BaseService = require(script.Parent.BaseService)

local BasePreview = {}

local function fill(base: BaseService.Base)
	local assets = ServerStorage:FindFirstChild("SeaEggAssets")
	local creature = assets and assets:FindFirstChild("SunnyPuff")
	local egg = assets and assets:FindFirstChild("SunstripeEgg")
	if not creature or not egg then
		warn("SeaEgg preview needs ServerStorage.SeaEggAssets")
		return
	end
	for _, anchor in base.creatures do
		local model = creature:Clone() :: Model
		model:PivotTo(anchor.WorldCFrame + Vector3.new(0, 5, 0))
		model.Parent = base.contents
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
