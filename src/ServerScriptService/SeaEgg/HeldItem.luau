--!strict
-- Puts an egg or creature in a diver's hands, for everyone to see. SwimPose closes the arms round it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local EggConfig = require(shared:WaitForChild("EggConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))

local HeldItem = {}

-- `name` is CarriedEgg for a stolen egg and HeldItem for something the player owns.
function HeldItem.attach(character: Model, item: Items.Item, name: string, source: CFrame?): Model?
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("UpperTorso")
	local holder = if torso and torso:IsA("BasePart") then torso else root
	if not holder or not holder:IsA("BasePart") then
		return nil
	end
	local model = ItemModels.build(item)
	model.Name = name
	-- Replicate only cosmetic context. Keep the real model welded as the fallback.
	if item.kind == "Egg" then
		model:SetAttribute("EggKey", item.id)
		model:SetAttribute("EggKind", item.egg)
		model:SetAttribute("EggSize", item.size)
		if source then
			model:SetAttribute("EggSource", source)
			model:SetAttribute("LiftTime", workspace:GetServerTimeNow())
		end
	end
	local height = SizeConfig.ById[item.size].carryHeight
	model:ScaleTo(model:GetScale() * height / model:GetExtentsSize().Y)
	if item.kind == "Creature" then
		ItemModels.fit(model, item.species, "held")
	end
	-- Bigger things sit farther forward and lower, out of the middle of the view.
	local extra = height - 2.5
	local middle = holder.CFrame * EggConfig.CarryOffset * CFrame.new(0, extra * 0.6, -extra * 0.55)
	if item.kind == "Creature" then
		middle *= CFrame.Angles(math.rad(66), 0, 0) -- looks ahead past the leaning diver
	end
	local box = CFrame.new(model:GetBoundingBox().Position) * model:GetPivot().Rotation -- the way it faces, whatever its mesh does
	model:PivotTo(middle * box:ToObjectSpace(model:GetPivot()))
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = holder, part
			weld.Parent = part
			part.Anchored = false
		end
	end
	model.Parent = character
	return model
end

return HeldItem
