--!strict
-- Server entry point for player bases and egg stealing.
local BasePreview = require(script.Parent.BasePreview)
local BaseService = require(script.Parent.BaseService)
local BaseSign = require(script.Parent.BaseSign)
local EggService = require(script.Parent.EggService)

local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
if sanctuary then
	BaseService.start(sanctuary)
	if workspace:GetAttribute("SeaEggPreview") == true then
		BasePreview.start()
	end
	BaseSign.start()
	EggService.start(sanctuary)
else
	warn("SeaEggSanctuary is missing, so no bases were assigned")
end
