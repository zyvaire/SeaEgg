--!strict
-- Every giant creature living in a reef, drawn round the same "SeaEggCreature" part as any other owned creature: the part
-- says whose it is, and its berth says where it swims (ExoticRoute). Nothing is drawn that nobody owns.
-- This shares out the effects: the nearest get everything, the next less, and the far ones are only bodies.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local GraphicsLevel = require(shared:WaitForChild("GraphicsLevel"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local CreatureDetail = require(script.Parent.Parent:WaitForChild("CreatureDetail"))
local FilmSet = require(script.Parent.Parent:WaitForChild("FilmSet"))
local Exotic = require(script.Parent:WaitForChild("ExoticTypes"))

type Giant = {
	part: BasePart, kind: ExoticConfig.Kind, plan: ExoticRoute.Plan, berth: number, path: ExoticRoute.Path,
	species: string, size: string, mutation: string, shift: number,
	folder: Folder?, art: Exotic.Art?, rich: boolean, level: number,
	stage: number, shape: string, -- how far it is, and which art it is drawn from; see ItemModels.shape
	at: Vector3, distance: number, unseen: boolean, drawn: number, born: number,
	faded: number, -- how much of it is drawn away now: 0 there, 1 gone
	veil: number, hushed: boolean, -- faded for a hatch camera, and its effects are off meanwhile
	gone: number, -- the same for being Very far; see CreatureDetail
	probe: BasePart?, -- one of its parts, to see whether something else has changed how see-through it is
	view: CreatureDetail.Candidate,
}

local ExoticView = {}
local giants: { [Instance]: Giant } = {}
local FADE = 0.8

local renderers: { [string]: Exotic.Renderer } = {}
local function renderer(name: string): Exotic.Renderer
	local ready = renderers[name]
	if not ready then
		ready = (require :: any)(script.Parent:WaitForChild(name))
		renderers[name] = ready
	end
	return ready
end

-- Phones and low graphics never get the richest effects.
function ExoticView.modest(): boolean
	local asked = Players.LocalPlayer:GetAttribute("SeaEggExoticFX") -- "Full" or "Phone", for reviews
	return asked ~= "Full" and (asked == "Phone" or GraphicsLevel.low())
end

-- What a creature is drawn from. HatchExotic uses it too, with a path of its own.
function ExoticView.make(species: string, size: string, mutation: string, path: ExoticRoute.Path, floor: CFrame, room: number, rich: boolean, shift: number, folder: Folder, shape: string?): Exotic.Art
	local kind = ExoticConfig.Kinds[species]
	-- The far art is one still body, which needs nothing of the creature's own code.
	return renderer(if shape == "_Far" then "Plain" else kind.renderer).new({
		shape = shape,
		species = species, size = size, mutation = mutation, studs = kind.studs[size], path = path,
		floor = floor, room = room, folder = folder, rich = rich, shift = shift,
	})
end

-- Fades every solid part of a creature: 0 there, 1 gone.
function ExoticView.fade(folder: Instance, amount: number)
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = amount
		end
	end
end

local function build(giant: Giant, rich: boolean, shape: string)
	giant.shape = shape
	if giant.folder then
		giant.folder:Destroy()
	end
	local plan = giant.plan
	local origin = giant.path(0)
	local folder = Instance.new("Folder")
	folder.Name = giant.species
	-- In the lower water its light falls on the sand. Higher up it falls on the water just below.
	local sand = giant.part.Position.Y + 0.2
	local under = math.max(sand, origin.Y - 0.3 * plan.studs)
	local lower = giant.berth < ExoticConfig.Phases
	local floor = CFrame.new(origin.X, if lower then sand else under, origin.Z)
	local art = ExoticView.make(giant.species, giant.size, giant.mutation, giant.path, floor, 2 * (ExoticConfig.Water.side - plan.swing), rich, giant.shift, folder, shape)
	folder.Parent = workspace
	art.start()
	giant.folder, giant.art, giant.rich, giant.level = folder, art, rich, -1
	giant.faded, giant.hushed, giant.drawn = -1, false, 0
	giant.probe = folder:FindFirstChildWhichIsA("MeshPart", true)
end

local function add(part: Instance)
	local species = part:GetAttribute("Species") :: string?
	local kind = species and ExoticConfig.Kinds[species]
	if giants[part] or not kind or not species or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	local plot = part.Parent and part.Parent.Parent
	local origin = plot and plot:WaitForChild("Origin", 10)
	if not origin or not origin:IsA("BasePart") or not part:IsDescendantOf(workspace) or giants[part] then
		return
	end
	local size = part:GetAttribute("Size") :: string
	local berth = part:GetAttribute("Berth") :: number? or 0
	local plan = ExoticRoute.plan(species, size)
	local own, home = ExoticRoute.path(plan, berth), origin.CFrame
	local shift = 0
	for _, byte in { string.byte(part:GetAttribute("ItemId") :: string, 1, 8) } do
		shift = (shift * 31 + byte) % 97
	end
	local function path(along: number): (CFrame, number)
		local at, bend = own(along)
		return home * at, bend
	end
	giants[part] = {
		part = part, kind = kind, plan = plan, berth = berth, path = path,
		species = species, size = size, mutation = part:GetAttribute("Mutation") :: string, shift = shift,
		folder = nil, art = nil, rich = false, level = -1, stage = 1, shape = "",
		at = (path(ExoticRoute.along(plan, berth, workspace:GetServerTimeNow()))).Position,
		distance = 0, unseen = false, drawn = 0, born = os.clock(), faded = -1, veil = 0, hushed = false,
		gone = 0, view = { away = 0, long = plan.studs, giant = true, own = part:GetAttribute("Owner") == Players.LocalPlayer.UserId, inView = true, drawn = true, rank = 0 },
	}
end

local function remove(part: Instance)
	local giant = giants[part]
	if giant then
		giants[part] = nil
		if giant.folder then
			giant.folder:Destroy()
		end
	end
end

-- An invisible part for the label and the Pick Up prompt, over the spot on the sand where its owner put it.
function ExoticView.mooring(): Model
	local model = Instance.new("Model")
	model.Name = "Mooring"
	local part = Instance.new("Part")
	part.Name = "Mooring"
	part.Size = Vector3.one * 3
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = model
	model.PrimaryPart = part
	return model
end

-- One that is not there yet, faint and in its true size, where it would swim. `origin` is the reef's.
export type Preview = { draw: () -> (), destroy: () -> () }
function ExoticView.preview(species: string, size: string, mutation: string, origin: CFrame, berth: number): Preview
	local plan = ExoticRoute.plan(species, size)
	local own = ExoticRoute.path(plan, berth)
	local folder = Instance.new("Folder")
	folder.Name = "GiantPreview"
	local art = ExoticView.make(species, size, mutation, function(along: number): (CFrame, number)
		local at, bend = own(along)
		return origin * at, bend
	end, origin, 0, false, 0, folder)
	folder.Parent = workspace
	art.start()
	art.detail(0, false)
	ExoticView.fade(folder, 0.6)
	return {
		draw = function()
			local t = workspace:GetServerTimeNow() % 86400
			local calm = GuiService.ReducedMotionEnabled
			art.draw(ExoticRoute.along(plan, berth, if calm then 0 else t), t, plan.speed, calm)
		end,
		destroy = function()
			folder:Destroy()
		end,
	}
end

-- For tests and reviews: how many have which level of effects now.
function ExoticView.census(): { [number | string]: number }
	local count: { [number | string]: number } = {}
	for _, giant in giants do
		count.veiled = (count.veiled or 0) + (if giant.veil > 0 then 1 else 0)
		count.hidden = (count.hidden or 0) + (if giant.gone >= 1 then 1 else 0)
		count[giant.level] = (count[giant.level] or 0) + 1
	end
	return count
end

local crowd: { CreatureDetail.Candidate } = {}
local sorted: { Giant } = {}
local judged = 0

-- Who gets what, four times a second. One already ahead keeps its place unless another is clearly nearer.
local function judge(view: CFrame)
	table.clear(sorted)
	table.clear(crowd)
	for _, giant in giants do
		local gap = (giant.at - view.Position).Magnitude
		local one = giant.view
		one.away, one.inView = gap, not giant.unseen
		CreatureDetail.rank(one)
		table.insert(crowd, one)
		giant.distance = gap / giant.plan.studs * (if giant.unseen then 2 else 1) * (1 - 0.06 * math.max(0, giant.level))
		table.insert(sorted, giant)
	end
	table.sort(sorted, function(a, b)
		return a.distance < b.distance
	end)
	CreatureDetail.choose(CreatureDetail.level(), crowd)
	local modest = ExoticView.modest()
	local budget = if modest then ExoticConfig.Modest else ExoticConfig.Budget
	local full, good, simple, voices = budget.Full, budget.Good, budget.Simple, budget.Voices
	local building = false
	local filming = FilmSet.filming()
	for _, giant in sorted do
		-- A hatch hides things on this screen and puts back what it found, which may be out of date by then.
		if giant.probe and not filming and giant.faded >= 0 and math.abs(giant.probe.LocalTransparencyModifier - giant.faded) > 0.01 then
			giant.faded = -1
		end
		local level = 0
		local studs = giant.distance * giant.plan.studs
		if studs > ExoticConfig.Quiet then
			level = 0
		elseif full > 0 and giant.distance < giant.kind.near then
			level, full = 3, full - 1
		elseif good > 0 and giant.distance < giant.kind.far then
			level, good = 2, good - 1
		elseif simple > 0 then
			level, simple = 1, simple - 1
		end
		giant.stage = CreatureDetail.stage(CreatureDetail.level(), studs / (if giant.unseen then 2 else 1), giant.stage)
		local shape = ItemModels.shape(giant.species, giant.stage)
		if shape == "_Far" then
			level = 0
		end
		-- A body without effects holds none in memory, so it is made again when that changes. One at a time.
		if not giant.art or giant.rich ~= (level > 0) or giant.shape ~= shape then
			if building then
				continue
			end
			building = true
			build(giant, level > 0, shape)
		end
		local art = giant.art :: Exotic.Art
		if giant.level ~= level then
			giant.level = level
			if not giant.hushed then
				art.detail(level, not modest and level >= 2)
			end
		end
		art.loud(level > 0 and voices > 0)
		voices -= if level > 0 then 1 else 0
	end
end

-- Whether any part of its body is in the way of a hatch being filmed.
local function inTheWay(giant: Giant, along: number): boolean
	local studs = giant.plan.studs
	if #giant.plan.chain > 1 then
		for _, behind in giant.plan.chain do
			if FilmSet.hides((giant.path(along - behind)).Position, studs * 0.14) then
				return true
			end
		end
		return false
	end
	local at = giant.path(along)
	local wide = math.min(giant.plan.side / studs, 0.4)
	return FilmSet.hides(at.Position, studs * 0.22)
		or FilmSet.hides(at * Vector3.new(0, 0, -0.35 * studs), studs * 0.12) or FilmSet.hides(at * Vector3.new(0, 0, 0.35 * studs), studs * 0.12)
		or FilmSet.hides(at * Vector3.new(-wide * studs, 0, 0), studs * 0.1) or FilmSet.hides(at * Vector3.new(wide * studs, 0, 0), studs * 0.1)
end

local lastDraw = os.clock()
local function draw()
	local passed = math.min(0.1, os.clock() - lastDraw)
	lastDraw = os.clock()
	if not next(giants) then
		return
	end
	local camera = workspace.CurrentCamera
	local view = camera.CFrame
	local now = os.clock()
	if now - judged > (if #sorted == 0 then 0 else 0.25) then
		judged = now
		judge(view)
	end
	local t = workspace:GetServerTimeNow() % 86400
	local calm = GuiService.ReducedMotionEnabled
	local filming = FilmSet.filming()
	local edge = math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	for _, giant in giants do
		local art, plan = giant.art, giant.plan
		if not art then
			continue
		end
		local along = if calm then ExoticRoute.along(plan, giant.berth, 0) else ExoticRoute.along(plan, giant.berth, t)
		-- Fading in when it is new, and out while it would cover somebody's hatch.
		local away = if giant.view.drawn then 0 else 1
		if giant.gone ~= away then
			giant.gone = if giant.unseen then away else giant.gone + math.clamp(away - giant.gone, -passed / FADE, passed / FADE)
		end
		if filming or giant.veil > 0 or giant.faded ~= giant.gone then
			local goal = if filming and inTheWay(giant, along) then 1 else 0
			giant.veil += math.clamp(goal - giant.veil, -passed / 0.6, passed / 0.35)
			local faded = math.clamp(math.max(1 - (now - giant.born) / FADE, giant.veil, giant.gone), 0, 1)
			if faded ~= giant.faded then
				giant.faded = faded
				ExoticView.fade(giant.folder :: Folder, faded)
			end
			local hushed = giant.veil > 0.25
			if hushed ~= giant.hushed then
				giant.hushed = hushed
				art.detail(if hushed then 0 else math.max(0, giant.level), not hushed and giant.level >= 2 and not ExoticView.modest())
			end
		end
		-- Out of view it only keeps its place; far away it is worked out less often.
		local offset = view:PointToObjectSpace(giant.at)
		local reach = plan.studs * 1.1
		giant.unseen = offset.Z > reach or math.abs(offset.X) - reach > math.max(0, -offset.Z) * edge * 1.1 + reach * 0.3
		local wait = if giant.unseen or giant.gone >= 1 then 0.25 elseif giant.level <= 0 then 1 / 20 elseif giant.level == 1 then 1 / 30 else 0
		if giant.drawn > 0 and t >= giant.drawn and t - giant.drawn < wait then
			continue
		end
		giant.drawn = t
		if giant.gone < 1 then
			art.draw(along, t, plan.speed, calm)
		end
		giant.at = giant.path(along - (if #plan.chain > 1 then plan.studs * 0.3 else 0)).Position
	end
end

function ExoticView.start()
	CollectionService:GetInstanceAddedSignal("SeaEggCreature"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SeaEggCreature"):Connect(remove)
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		task.spawn(add, part)
	end
	RunService.PreRender:Connect(draw)
end

return ExoticView
