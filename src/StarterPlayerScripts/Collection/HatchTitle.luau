--!strict
-- The name of what has just hatched, low on its owner's own screen while the camera holds on it: size and colour, name,
-- rarity. A giant's film hides every other sign, so this is the one place it is named. It never takes a tap.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local Labels = require(script.Parent:WaitForChild("Labels"))

local HatchTitle = {}

-- Returns `show(opacity)` and `done()`. `species`, `size` and `mutation` are what hatched.
function HatchTitle.new(species: string, size: string, mutation: string): ((opacity: number) -> (), () -> ())
	local kind = CreatureConfig.Species[species]
	local rarity = CreatureConfig.Rarities[kind.rarity]
	local screen = UiKit.screen("HatchTitle", Enum.ScreenInsets.DeviceSafeInsets, 6)
	local small = workspace.CurrentCamera.ViewportSize.Y < 500
	local group = Instance.new("Frame")
	group.BackgroundTransparency = 1
	group.Visible = false
	group.AnchorPoint = Vector2.new(0.5, 1)
	group.Position = UDim2.new(0.5, 0, 1, if small then -108 else -122) -- above the name of what is in hand
	group.Size = UDim2.new(1, -40, 0, if small then 74 else 118)
	group.Parent = screen
	local function line(text: string, y: number, high: number, colour: Color3): TextLabel
		local label = UiKit.text(group, high, colour, if high > 30 then 3 else 2)
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, high + 4)
		label.Text = text
		return label
	end
	local extra = (if size == "Normal" then "" else size .. " ") .. (if mutation == "Normal" then "" else mutation)
	if small then
		line(extra, 0, 15, UiKit.Cream)
		line(kind.name, 17, 32, UiKit.Cream)
		line(kind.rarity:upper(), 54, 15, rarity.colour)
	else
		line(extra, 0, 21, UiKit.Cream)
		Labels.tint(line(kind.name, 25, 52, UiKit.Cream), kind.rarity, mutation)
		line(kind.rarity:upper(), 87, 24, rarity.colour)
	end
	return function(opacity)
		local clear = 1 - math.clamp(opacity, 0, 1)
		group.Visible = clear < 0.98
		for _, thing in group:GetDescendants() do
			if thing:IsA("TextLabel") then
				thing.TextTransparency = clear
			elseif thing:IsA("UIStroke") then
				thing.Transparency = clear
			end
		end
	end, function()
		screen:Destroy()
	end
end

return HatchTitle
