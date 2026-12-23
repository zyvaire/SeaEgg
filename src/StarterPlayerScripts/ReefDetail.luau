--!strict
-- Cosmetic only, on this client. Swaps small scenery for simple shapes at a distance, stops drawing what is only a few
-- pixels tall, draws fewer kelp blades on low graphics, and keeps the shell arch visible from spawn on low graphics, where
-- Roblox stops drawing parts about 500 studs away. Guardians and eggs are never touched.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local UserSettings = UserSettings():GetService("UserGameSettings")

local FAR_AT = 115 -- studs, unless the part has a FarAt attribute
local OVERLAP = 4 -- a simple shape with no matching detailed one appears this early, so nothing blinks out
local BAND = 2 -- a shape goes this much later than it comes, so nothing flickers at the edge
local PER_FRAME = 400
local SWAPS = 60 -- at most this many in one frame: a respawn or a new tier is spread over several
local LINGER = 3 -- frames the old shape stays while the new one gets ready
-- Scenery at home gives way sooner while the diver is out in the reef: at LEAST of its distance once DEEP studs behind the shell
-- gate, or down to its own attribute Deep, in studs. It shrinks little by little on the way, so things change one by one and never
-- all at once.
local LEAST, DEEP = 0.6, 150

-- near: the share of FarAt at which detail gives way, never closer than `soonest`. gone: a simple shape is no longer drawn
-- at this many times its own size (24 is about 10 pixels tall on a phone), but always up to `least` studs, and `past` studs
-- after the swap. across: sooner still on the other side of the shell arch, whose rocks hide most of the view. Low does
-- without that: its range is short already, and the reef would fill in all at once on swimming through the gate.
-- kelp: the share of the blades that is drawn.
type Tier = { near: number, soonest: number, gone: number, least: number, past: number, across: number, kelp: number }
local FULL: Tier = { near = 1, soonest = 0, gone = 70, least = 0, past = 60, across = 0.55, kelp = 1 }
-- Saved level 9 and 10: detail from further away.
local ULTRA: Tier = { near = 1.3, soonest = 0, gone = 90, least = 0, past = 60, across = 0.85, kelp = 1 }
-- Saved level 4 to 6. Its near share matches `fish` in ReefAmbience.
local MID: Tier = { near = 0.72, soonest = 36, gone = 46, least = 100, past = 40, across = 0.7, kelp = 0.8 }
local LOW: Tier = { near = 0.45, soonest = 36, gone = 24, least = 150, past = 20, across = 1, kelp = 0.5 }
local tier = FULL

------------------------------------------------------------------ near and far shapes
-- A detailed shape and the simple one in the same place are one item, so they change over together.
-- shape: 1 the detailed one is drawn, 2 the simple one, 0 neither, -1 not decided yet.
type Item = {
	near: BasePart?, far: BasePart?, spot: Vector3, at: number, size: number, key: string?, gate: boolean, shared: boolean,
	limit: number, gone: number, across: number, shape: number, list: { any }, i: number,
	soonest: number?, -- never swapped nearer than this, whatever the graphics level
	deep: number?,
}
local still: { Item }, moving: { Item } = {}, {} -- fish swim about, everything else stays where it is
local owner: { [Instance]: Item } = {}
local waiting: { [string]: Item } = {} -- items with one of the two shapes missing
local leaving: { [BasePart]: number } = {} -- shapes to hide, and the frame in which to do it
local left = 0 -- items to look at before the camera's last move is dealt with
local frame = 0
local archAt: Vector3? = nil

local function measure(item: Item)
	local limit = math.max(item.at * tier.near, math.min(item.at, item.soonest or tier.soonest))
	if item.near and not item.far and not item.shared then
		limit = math.max(limit, math.min(item.at, item.size * tier.gone)) -- nothing takes its place, so big ones stay
	end
	if tier == LOW and item.far and item.near and item.near:GetAttribute("NotOnLow") then
		limit = 0 -- the simple shape is close enough to the real one to stand in for it all the time
	end
	local far = if item.gate then FULL else tier -- the shell gate is a landmark on low graphics too
	item.limit = limit
	item.gone = math.max(limit + far.past, item.size * far.gone, far.least)
	local ends = item.far and item.far:GetAttribute("Gone") :: number? -- a simple shape that is not needed for longer than this
	if ends then
		item.gone = math.max(limit, math.min(item.gone, ends))
	end
	item.across = far.across
end

local function add(part: Instance, near: boolean)
	if not part:IsA("BasePart") or owner[part] then
		return
	end
	local model = part.Parent
	local swims = model ~= nil and model:HasTag("SeaEggSchool")
	local spot = (part:GetAttribute("Spot") or part.Position) :: Vector3 -- two shapes of one thing may have different middles
	local key: string? = nil
	if not swims then
		local name = if near then part.Name else string.gsub(part.Name, "Far$", "")
		key = string.format("%s %.2f %.2f %.2f", name, spot.X, spot.Y, spot.Z)
	end
	local item = if key then waiting[key] else nil
	if item and (if near then item.near else item.far) == nil then
		waiting[key :: string] = nil
	else
		local list = if swims then moving else still
		local new: Item = {
			near = nil, far = nil, spot = spot, at = (part:GetAttribute("FarAt") or FAR_AT) :: number,
			size = math.max(part.Size.X, part.Size.Y, part.Size.Z), key = key, gate = part:FindFirstAncestor("ExitArch") ~= nil,
			-- A fence is one detailed mesh with its simple rails beside it in the same model.
			shared = model ~= nil and model:IsA("Model") and model.PrimaryPart == part,
			limit = 0, gone = 0, across = 1, shape = -1, list = list, i = #list + 1, soonest = part:GetAttribute("Soonest") :: number?,
				deep = part:GetAttribute("Deep") :: number?,
		}
		list[new.i] = new
		if key then
			waiting[key] = new
		end
		item = new
	end
	local mine = item :: Item
	if near then
		mine.near = part
	else
		mine.far = part
	end
	measure(mine)
	mine.shape = -1
	owner[part] = mine
	left = #still
end

local function remove(part: Instance)
	local item = owner[part]
	if not item then
		return
	end
	owner[part] = nil
	leaving[part :: BasePart] = nil
	if item.near == part then
		item.near = nil
	else
		item.far = nil
	end
	local key = item.key
	if item.near or item.far then
		measure(item)
		item.shape = -1
		if key then
			waiting[key] = item -- the other shape may stream in again
		end
	else
		if key and waiting[key] == item then
			waiting[key] = nil
		end
		local list = item.list
		local last = list[#list]
		list[item.i] = last
		last.i = item.i
		list[#list] = nil
	end
	left = #still
end

for tag, near in { SeaEggNear = true, SeaEggFar = false } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(part)
		add(part, near)
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, part in CollectionService:GetTagged(tag) do
		add(part, near)
	end
end

-- The art tools hide an old piece by taking its tags away. From then on it is theirs, so every write asks for a tag first.
local function paint(part: BasePart, clear: number)
	if part:HasTag("SeaEggNear") or part:HasTag("SeaEggFar") then
		part.Transparency = clear
	end
end
local function hide(part: BasePart, later: boolean)
	if later then
		leaving[part] = frame + LINGER
	else
		leaving[part] = nil
		paint(part, 1)
	end
end
local function draw(item: Item, shape: number)
	local near, far = item.near, item.far
	local shown = if shape == 1 then near elseif shape == 2 then far else nil
	local later = shown ~= nil and item.shape >= 0
	item.shape = shape
	if shown then
		leaving[shown] = nil
		paint(shown, 0)
	end
	if near and near ~= shown then
		hide(near, later)
	end
	if far and far ~= shown then
		hide(far, later)
	end
end

-- Looks at the next `count` items and returns where it got to and how many it did not reach.
local function sweep(list: { Item }, cursor: number, count: number, eye: Vector3): (number, number)
	local line = if archAt then archAt.Z else math.huge
	local out = math.clamp((eye.Z - line) / DEEP, 0, 1)
	local swaps = 0
	while count > 0 and swaps < SWAPS do
		cursor = cursor % #list + 1
		count -= 1
		local item = list[cursor]
		local near, was = item.near, item.shape
		local spot = if near and list == moving then near.Position else item.spot
		local away = (spot - eye).Magnitude
		local gone = if (spot.Z > line) ~= (eye.Z > line) then item.gone * item.across else item.gone
		local limit = item.limit
		if out > 0 and (item.deep or spot.Z < line and not item.gate) then
			limit += (math.min(limit, item.deep or limit * LEAST) - limit) * out
		end
		local shape = 0
		if near and away < limit + (if was == 1 then BAND else 0) then
			shape = 1
		elseif item.far and away < gone + (if was == 2 then BAND else 0) then
			-- With no detailed partner here, the simple shape has to know by itself when it is too close.
			if near or away > item.limit - OVERLAP - (if was == 2 then BAND else 0) then
				shape = 2
			end
		end
		if shape ~= was then
			swaps += if was < 0 then 0 else 1
			draw(item, shape)
		end
	end
	return cursor, count
end

local eyeWas = Vector3.zero
local cursor, swimmer = 0, 0
local function updateDetail(eye: Vector3)
	for part, when in leaving do
		if frame >= when then
			leaving[part] = nil
			paint(part, 1)
		end
	end
	if (eye - eyeWas).Magnitude > 0.5 then
		eyeWas = eye
		left = #still
	end
	if left > 0 then
		local count = math.min(PER_FRAME, left)
		local missed
		cursor, missed = sweep(still, cursor, count, eye)
		left -= count - missed
	end
	if #moving > 0 then
		swimmer = sweep(moving, swimmer, math.min(16, #moving), eye)
	end
end

------------------------------------------------------------------ kelp
-- On low graphics half the blades are left out: always the same ones, picked by their place in the bed.
local function thin(model: Instance)
	local phase = (model:GetAttribute("Phase") or 0) :: number
	for i = 1, 3 do
		local section = model:WaitForChild("Section" .. i, 5)
		if not section or not section:IsA("BasePart") or not model:HasTag("SeaEggKelp") then
			return
		end
		-- How see-through it was stays on the section itself, so it is still known after streaming out and in.
		local was = section:GetAttribute("Thinned")
		if phase * 97.13 % 1 < tier.kelp then
			if was then
				section.Transparency = was
				section:SetAttribute("Thinned", nil)
			end
		else
			if not was then
				section:SetAttribute("Thinned", section.Transparency)
			end
			section.Transparency = 1
		end
	end
end
CollectionService:GetInstanceAddedSignal("SeaEggKelp"):Connect(thin)

------------------------------------------------------------------ low graphics
-- The same rule in every reef script: a touch device, or saved level 1 to 3. On Automatic the saved level is 0.
local function lite(): boolean
	local level = UserSettings.SavedQualityLevel.Value
	return UserInputService.TouchEnabled or (level > 0 and level <= 3)
end

local function pickTier(): Tier
	local level = UserSettings.SavedQualityLevel.Value
	return if lite() then LOW elseif level > 3 and level <= 6 then MID elseif level >= 9 then ULTRA else FULL
end
local function setTier(new: Tier)
	tier = new
	for _, list in { still, moving } do
		for _, item in list do
			measure(item)
		end
	end
	left = #still
	for _, model in CollectionService:GetTagged("SeaEggKelp") do
		task.spawn(thin, model)
	end
end
local current = pickTier()
setTier(current)

-- A new setting has to last a second, so dragging the graphics slider does not redraw the reef at every step.
local changed = 0
local function checkTier(dt: number)
	changed = if pickTier() == current then 0 else changed + dt
	if changed > 1 then
		changed = 0
		current = pickTier()
		setTier(current)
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
		if part.Transparency == 1 and not far then
			continue -- the pearl of the old gate only marks the place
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
	left = #still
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

RunService.PreRender:Connect(function(dt)
	frame += 1
	local eye = workspace.CurrentCamera.CFrame.Position
	checkTier(dt)
	updateDetail(eye)
	updateArch(eye)
end)
