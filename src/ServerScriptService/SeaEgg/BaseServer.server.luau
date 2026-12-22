--!strict
-- Server entry point for player bases.
local BasePreview = require(script.Parent.BasePreview)
local BaseService = require(script.Parent.BaseService)
local BaseSign = require(script.Parent.BaseSign)

local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
if sanctuary then
	BaseService.start(sanctuary)
	if workspace:GetAttribute("SeaEggPreview") == true then
		BasePreview.start()
	end
	BaseSign.start()
else
	warn("SeaEggSanctuary is missing, so no bases were assigned")
end
