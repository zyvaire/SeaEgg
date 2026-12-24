--!strict
-- The four graphics levels of the game, in one place, so every reef and creature script agrees. The player's own graphics
-- setting decides: 1 to 3 Low, 4 to 6 Medium, 7 and 8 and Automatic High, 9 and 10 Ultra. Touch devices start at Low, and get
-- Medium when their player asks for 7 or more. Nothing a player can use, buy, steal or be caught by ever depends on this.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

export type Name = "Low" | "Medium" | "High" | "Ultra"

local GraphicsLevel = {}
local STUDIO = RunService:IsStudio()

function GraphicsLevel.current(): Name
	if STUDIO then -- for tests: the attribute SeaEggGraphics on the player
		local asked = Players.LocalPlayer:GetAttribute("SeaEggGraphics")
		if asked then
			return asked :: Name
		end
	end
	local level = settings.SavedQualityLevel.Value -- 0 on Automatic
	if UserInputService.TouchEnabled then
		return if level >= 7 then "Medium" else "Low"
	elseif level == 0 then
		return "High"
	end
	return if level <= 3 then "Low" elseif level <= 6 then "Medium" elseif level <= 8 then "High" else "Ultra"
end

function GraphicsLevel.low(): boolean
	return GraphicsLevel.current() == "Low"
end

return GraphicsLevel
