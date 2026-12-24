--!strict
-- The eggs lying in one nest. Each place rolls its own species, size and weight, and every player sees the same
-- egg there. An egg that has been stolen is never touched: it is either brought back exactly as it was, or
-- secured, and then the place fills again after RespawnTime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("EggConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local Rolls = require(script.Parent.Rolls)

export type Place = {
	at: CFrame,
	egg: Items.Egg?, -- the egg that belongs here, in the nest or in a thief's hands
	model: Model?, -- only while it is in the nest
	prompt: ProximityPrompt?,
	fillAt: number?, -- when an empty place gets a new egg
}
export type WildEggs = {
	places: { Place },
	setOpen: (open: boolean) -> (),
	take: (place: Place) -> (),
	putBack: (place: Place) -> (),
	secured: (place: Place) -> (),
	refresh: () -> (),
	step: (now: number) -> (),
}

local WildEggs = {}

-- `addPrompt` makes the steal prompt for a new egg.
function WildEggs.new(
	nest: Instance,
	biome: string,
	spots: { CFrame },
	addPrompt: (place: Place, part: BasePart) -> ProximityPrompt
): WildEggs
	local self = {} :: WildEggs
	local isOpen = true
	self.places = {}

	local function clear(place: Place)
		if place.model then
			place.model:Destroy()
		end
		place.model, place.prompt = nil, nil
	end

	local function show(place: Place)
		local egg = place.egg :: Items.Egg
		local model = ItemModels.egg(egg.egg, egg.size)
		model.Name = "WildEgg"
		model:PivotTo(place.at)
		model:SetAttribute("ItemId", egg.id)
		model:SetAttribute("Egg", egg.egg)
		model:SetAttribute("Rarity", egg.rarity)
		model:SetAttribute("Size", egg.size)
		model:SetAttribute("Weight", egg.weight)
		model:AddTag("SeaEggWildEgg")
		local prompt = addPrompt(place, model.PrimaryPart :: BasePart)
		prompt.Enabled = isOpen
		place.model, place.prompt, place.fillAt = model, prompt, nil
		model.Parent = nest
	end

	local function fill(place: Place)
		clear(place)
		place.egg = Rolls.egg(biome)
		show(place)
	end

	function self.setOpen(open)
		isOpen = open
		for _, place in self.places do
			if place.prompt then
				place.prompt.Enabled = open
			end
		end
	end
	function self.take(place)
		clear(place)
	end
	function self.putBack(place)
		if place.egg and not place.model then
			show(place)
		end
	end
	function self.secured(place)
		place.egg = nil
		place.fillAt = os.clock() + Config.RespawnTime
	end
	-- Replaces what is lying in the nest. Places whose egg is out with a thief stay reserved for it.
	function self.refresh()
		for _, place in self.places do
			if place.model or not place.egg then
				fill(place)
			end
		end
	end
	function self.step(now)
		for _, place in self.places do
			if place.fillAt and now >= place.fillAt then
				fill(place)
			end
		end
	end

	for _, spot in spots do
		local place: Place = { at = spot }
		table.insert(self.places, place)
		fill(place)
	end
	return self
end

return WildEggs
