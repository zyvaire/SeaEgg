--!strict
-- How wild eggs announce themselves: a card over the egg in reach, a glow that grows with rarity so good eggs can
-- be spotted from across the reef, and the countdown to the next batch.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("EggConfig"))
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local Items = require(shared:WaitForChild("Items"))
local UiKit = require(shared:WaitForChild("UiKit"))

local CARD_WITHIN = 34
local TIMER_WITHIN = 170

type Wild = { model: Model, at: Vector3, top: Vector3, glow: Instance? }

local WildEggView = {}
local eggs: { [Instance]: Wild } = {}
local prompted: Instance? = nil

------------------------------------------------------------------ glow
-- Rare and better: a soft pillar of light and rising sparkles. Bigger and brighter with each rarity.
local function glow(model: Model, rarity: string, base: Vector3)
	local info = CreatureConfig.Rarities[rarity]
	local power = info.order - 2
	local folder = Instance.new("Folder")
	folder.Name = "Glow"
	if power > 0 then
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.WorldPosition = base
		high.WorldPosition = base + Vector3.yAxis * (14 + power * 9)
		low.Parent, high.Parent = workspace.Terrain, workspace.Terrain
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = 5 + power * 1.3, 2.5
		beam.Color = ColorSequence.new(info.colour)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.45 - power * 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		-- The middle of a soft mask, so the light has no hard edges.
		beam.Texture = "rbxasset://textures/shadowblurmask.png"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 0.02
		beam.TextureSpeed = 0
		beam:SetTextureOffset(0.5)
		beam.LightEmission = 0.7
		beam.LightInfluence = 0
		beam.Segments = 1
		beam.Parent = folder
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(info.colour)
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 0) })
		sparks.Lifetime = NumberRange.new(1.5, 3)
		sparks.Rate = 2 + power * 2
		sparks.Speed = NumberRange.new(2, 5)
		sparks.SpreadAngle = Vector2.new(25, 25)
		sparks.LightEmission = 0.8
		sparks.LightInfluence = 0
		sparks.Parent = low
		folder.Destroying:Once(function()
			low:Destroy()
			high:Destroy()
		end)
	end
	folder.Parent = workspace
	return folder
end

local function add(model: Instance)
	if not model:IsA("Model") or eggs[model] then
		return
	end
	if not model.PrimaryPart then
		model:GetPropertyChangedSignal("PrimaryPart"):Wait()
	end
	if not model:IsDescendantOf(workspace) or eggs[model] then
		return
	end
	local pivot = model:GetPivot()
	local _, size = model:GetBoundingBox()
	eggs[model] = { model = model, at = pivot.Position, top = pivot.Position + Vector3.yAxis * (size.Y + 0.6) }
	local rarity = model:GetAttribute("Rarity") :: string?
	if rarity then
		eggs[model].glow = glow(model, rarity, pivot.Position)
	end
end
local function remove(model: Instance)
	local wild = eggs[model]
	if wild then
		eggs[model] = nil
		if wild.glow then
			wild.glow:Destroy()
		end
	end
end
CollectionService:GetInstanceAddedSignal("SeaEggWildEgg"):Connect(add)
CollectionService:GetInstanceRemovedSignal("SeaEggWildEgg"):Connect(remove)
for _, model in CollectionService:GetTagged("SeaEggWildEgg") do
	task.spawn(add, model)
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	local model = prompt:FindFirstAncestorWhichIsA("Model")
	if model and eggs[model] then
		prompted = model
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if prompted and prompt:IsDescendantOf(prompted) then
		prompted = nil
	end
end)

------------------------------------------------------------------ card and countdown
local layer = UiKit.screen("WildEggs", Enum.ScreenInsets.None, 0)
local card = Instance.new("Frame")
card.Name = "EggCard"
card.AnchorPoint = Vector2.new(0.5, 1)
card.Size = UDim2.fromOffset(186, 62)
card.BackgroundColor3 = UiKit.Navy
card.BackgroundTransparency = 0.2
card.Visible = false
card.Parent = layer
local cardEdge = UiKit.round(card, UDim.new(0, 16), UiKit.Teal, 2)
local function line(y: number, size: number): TextLabel
	local label = UiKit.text(card, size, UiKit.Cream)
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, 18)
	return label
end
local cardName, cardRarity, cardSize = line(5, 17), line(23, 14), line(40, 14)

-- The countdown sits beside the Shell counter (under it on a narrow screen), so it never covers a guardian, a nest or the touch buttons.
local corner = UiKit.screen("EggRefresh", UiKit.Corner.Insets, 4)
local slot = Instance.new("Frame")
slot.Name = "Slot"
slot.BackgroundTransparency = 1
slot.Parent = corner
local timer = UiKit.text(slot, 16, UiKit.Cream)
timer.Name = "Countdown"
timer.Size = UDim2.fromOffset(148, 32)
timer.BackgroundColor3 = UiKit.Navy
timer.BackgroundTransparency = 0.25
timer.Visible = false
UiKit.round(timer, UDim.new(0.5, 0), UiKit.Teal, 2)
UiKit.fitCorner(corner, slot, function(room)
	local beside = room > 148 + UiKit.Corner.Gap * 2
	timer.AnchorPoint = if beside then Vector2.new(1, 0.5) else Vector2.new(1, 0)
	timer.Position = if beside then UDim2.new(0, -UiKit.Corner.Gap, 0.5, 0) else UDim2.new(1, 0, 1, UiKit.Corner.Gap)
end)

local shown: Instance? = nil
-- Called once a frame by EggClient. `open` is false while this player carries an egg or the nest is busy.
function WildEggView.update(root: BasePart?, open: boolean)
	local camera = workspace.CurrentCamera
	local best: Wild?, bestAway = nil, CARD_WITHIN
	local middle, count = Vector3.zero, 0
	for model, wild in eggs do
		middle += wild.at
		count += 1
		if root then
			local away = if model == prompted then 0 else (wild.at - root.Position).Magnitude
			if away < bestAway then
				best, bestAway = wild, away
			end
		end
	end

	card.Visible = false
	if best and open then
		local model = best.model
		local spot = camera:WorldToViewportPoint(best.top)
		card.Visible = spot.Z > 0
		-- Kept on screen when the diver is right on top of a tall egg.
		card.Position = UDim2.fromOffset(spot.X, math.clamp(spot.Y, 120, camera.ViewportSize.Y - 90))
		if shown ~= model then
			shown = model
			local rarity = model:GetAttribute("Rarity") :: string
			local colour = CreatureConfig.Rarities[rarity].colour
			cardName.Text = Items.eggName(model:GetAttribute("Egg") :: string)
			cardRarity.Text = rarity
			cardRarity.TextColor3 = colour
			cardSize.Text = `{model:GetAttribute("Size")} · {Items.weightText(model:GetAttribute("Weight") :: number)}`
			cardEdge.Color = colour
		end
	end

	local due = shared:GetAttribute("EggRefreshAt") :: number?
	timer.Visible = false
	if root and due and count > 0 and open then
		if (camera.CFrame.Position - middle / count).Magnitude < TIMER_WITHIN then
			local left = math.clamp(math.ceil(due - workspace:GetServerTimeNow()), 0, Config.RefreshTime)
			timer.Visible = true
			timer.Text = string.format("New eggs %d:%02d", left // 60, left % 60)
			timer.TextColor3 = if left <= 10 then UiKit.Amber else UiKit.Cream
		end
	end
end

return WildEggView
