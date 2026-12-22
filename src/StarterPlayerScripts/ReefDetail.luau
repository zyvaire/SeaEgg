--!strict
-- Cosmetic only, on this client. Swaps small scenery for simple shapes at a distance, and keeps the
-- shell arch visible from spawn on low graphics, where Roblox stops drawing parts about 500 studs away.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserSettings = UserSettings():GetService("UserGameSettings")

local FAR_AT = 115 -- studs, unless the part has a FarAt attribute. 
local GONE = 70 -- far shapes stop being drawn at this many times their own size, when only a few pixels tall
local ACROSS = 0.55 -- and sooner on the other side of the shell arch, where its rocks hide most of the view
local LOW_FACTOR = 0.65 -- swap sooner on low graphics
local OVERLAP = 4 -- the simple shape appears first, so nothing blinks out
local PER_FRAME = 400

------------------------------------------------------------------ near and far shapes
type Item = { part: BasePart, near: boolean, at: number, gone: number, shown: boolean? }
local items: { Item } = {}
local slot: { [Instance]: number } = {}

local function track(tag: string, near: boolean)
	local function add(part: Instance)
		if part:IsA("BasePart") and not slot[part] then
			local at = (part:GetAttribute("FarAt") or FAR_AT) :: number
			local size = math.max(part.Size.X, part.Size.Y, part.Size.Z)
			table.insert(items, { part = part, near = near, at = at, gone = math.max(at + 60, size * GONE) })
			slot[part] = #items
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(part)
		local i = slot[part]
		if i then
			local last = items[#items]
			items[i] = last
			slot[last.part] = i
			slot[part] = nil
			items[#items] = nil
		end
	end)
	for _, part in CollectionService:GetTagged(tag) do
		add(part)
	end
end
track("SeaEggNear", true)
track("SeaEggFar", false)

local archAt: Vector3? = nil
local cursor = 0
local function updateDetail(eye: Vector3)
	local level = UserSettings.SavedQualityLevel.Value
	local factor = if level > 0 and level <= 3 then LOW_FACTOR else 1
	local line = if archAt then archAt.Z else math.huge
	for _ = 1, math.min(PER_FRAME, #items) do
		cursor = cursor % #items + 1
		local item = items[cursor]
		local at = item.part.Position
		local away = (at - eye).Magnitude
		local gone = if (at.Z > line) ~= (eye.Z > line) then item.gone * ACROSS else item.gone
		local limit = item.at * factor
		local shown = if item.near then away < limit else away > limit - OVERLAP and away < gone
		if shown ~= item.shown then
			item.shown = shown
			item.part.Transparency = if shown then 0 else 1
		end
	end
end

------------------------------------------------------------------ the arch from far away
-- A copy scaled toward the camera looks the same size and in the same place, but is close enough to draw.
local ARCH_FROM, SCALE = 440, 0.8
local copies: { BasePart }, originals: { BasePart }, rest: { CFrame } = {}, {}, {}
local frames: { CFrame } = {}
local holder = Instance.new("Model")
holder.Name = "DistantArch"

task.spawn(function()
	local arch = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("ExitArch")
	local pearl = arch:WaitForChild("HomePearl") :: BasePart
	for _, part in arch:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local far = part:HasTag("SeaEggFar")
		local shell = string.match(part.Name, "^Shell") or string.match(part.Name, "^PearlLip")
		local stone = part.Name == "RimStone" or part == pearl or (string.match(part.Name, "^Pillar") and part.Name ~= "PillarCollision")
		if not shell and not stone then
			continue
		end
		table.insert(originals, part)
		if shell and not far and part:HasTag("SeaEggNear") then
			continue -- its simple partner is copied instead
		end
		local copy = part:Clone()
		copy:ClearAllChildren()
		for _, tag in copy:GetTags() do
			copy:RemoveTag(tag)
		end
		copy.Transparency = 0
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.CastShadow = false
		copy.Size = part.Size * SCALE
		copy.Parent = holder
		table.insert(copies, copy)
		table.insert(rest, part.CFrame)
	end
	archAt = pearl.Position
end)

local function updateArch(eye: Vector3)
	if not archAt then
		return
	end
	local show = archAt.Z - eye.Z > ARCH_FROM
	if show ~= (holder.Parent ~= nil) then
		holder.Parent = if show then workspace else nil
		for _, part in originals do
			part.LocalTransparencyModifier = if show then 1 else 0
		end
	end
	if show then
		for i, home in rest do
			frames[i] = home.Rotation + eye:Lerp(home.Position, SCALE)
		end
		workspace:BulkMoveTo(copies, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

RunService.PreRender:Connect(function()
	local eye = workspace.CurrentCamera.CFrame.Position
	updateDetail(eye)
	updateArch(eye)
end)
