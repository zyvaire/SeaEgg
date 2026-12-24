--!strict
-- The hatch, played in the world for everyone nearby: the egg shakes, splits along its seams, bursts, and the
-- creature swells out of it with its name. HatchDirector plays the owner's own hatches; this is what other divers
-- see, and what the owner gets with reduced or no effects. No camera or control is taken here.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GeometryService = game:GetService("GeometryService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local EggConfig = require(shared:WaitForChild("EggConfig"))
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local HatchCollapse = require(script.Parent:WaitForChild("HatchCollapse"))
local Handling = require(script.Parent.Parent:WaitForChild("SwimClient"):WaitForChild("EggHandling"))
local HatchDirector = require(script.Parent:WaitForChild("HatchDirector"))
local HatchExotic = require(script.Parent:WaitForChild("HatchExotic"))
local HatchSpectacle = require(script.Parent.HatchSpectacle)
local MutationFx = require(script.Parent.MutationFx)

export type Hatch = {
	at: CFrame, owner: number, egg: string, species: string, size: string, mutation: string,
	rarity: string, weight: number, income: number,
}
type Piece = { part: BasePart, offset: CFrame, out: Vector3 }

local HatchView = {}
local SEEN_WITHIN = 260

------------------------------------------------------------------ shell pieces
-- Cut once from the real egg, so the pieces keep its pattern. Other sizes scale these.
local shells: { [string]: { Piece } } = {}

local function cut(eggId: string): { Piece }
	local pieces: { Piece } = {}
	local model = ItemModels.egg(eggId, "Normal")
	local whole = model.PrimaryPart
	if not whole or not whole:IsA("MeshPart") then
		return pieces
	end
	whole.CFrame = CFrame.identity
	for _, thing in whole:GetChildren() do
		if not thing:IsA("SurfaceAppearance") then
			thing:Destroy() -- the light on an exotic egg is not part of its shell
		end
	end
	local inside = whole:Clone()
	inside.Size *= 0.86
	local hollow = (GeometryService:SubtractAsync(whole, { inside }) :: any)[1] :: BasePart
	local tilt = CFrame.Angles(math.rad(14), math.rad(20), math.rad(-11))
	for i = 0, 7 do
		local way = Vector3.new(if i % 2 == 0 then -1 else 1, if i < 4 then -1 else 1, if i // 2 % 2 == 0 then -1 else 1)
		local box = Instance.new("Part")
		box.Size = Vector3.one * 12
		box.CFrame = tilt * CFrame.new(way * 6)
		local piece = (GeometryService:IntersectAsync(hollow, { box }) :: any)[1] :: BasePart?
		if piece then
			piece.Anchored = true
			piece.CanCollide, piece.CanTouch, piece.CanQuery, piece.CastShadow = false, false, false, false
			table.insert(pieces, { part = piece, offset = piece.CFrame, out = tilt:VectorToWorldSpace(way).Unit })
		end
	end
	return pieces
end

local function shellFor(eggId: string): { Piece }
	local ready = shells[eggId]
	if not ready then
		local ok, result = pcall(cut, eggId)
		if not ok then
			warn("Could not cut the shell of " .. eggId, result)
		end
		ready = if ok then result else {}
		shells[eggId] = ready
	end
	return ready
end

function HatchView.start()
	-- A skin that is still downloading would leave the first creature of its kind invisible for a moment.
	task.spawn(function()
		local first: {Instance} = {}
		for _, name in { "AbyssalBloom", "AbyssalCollapse", "AbyssalSupernova" } do
			local sample = script:FindFirstChild(name)
			if sample and sample:IsA("Sound") and sample.SoundId ~= "" then
				table.insert(first, sample)
			end
		end
		for _, mutation in MutationConfig.List do
			table.insert(first, ItemModels.creature("SunnyPuff", "Normal", mutation.id))
		end
		ContentProvider:PreloadAsync(first)
	end)
	for eggId, kind in EggConfig.Eggs do
		if kind.finished then
			task.spawn(shellFor, eggId)
		end
	end
end

------------------------------------------------------------------ the reveal
local function wait(untilTime: number, run: (t: number) -> boolean?) -- returning true ends it early
	local from = os.clock()
	while true do
		local t = math.min(1, (os.clock() - from) / untilTime)
		if run(t) or t >= 1 then
			return
		end
		RunService.PreRender:Wait()
	end
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Creatures already living within `reach` of a spot.
local function arrivals(at: Vector3, reach: number): number
	local count = 0
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		if part:IsA("BasePart") and (part.Position - at).Magnitude < reach then
			count += 1
		end
	end
	return count
end

local stage: { at: Vector3, radius: number }? = nil -- where this player's own reveal is running

-- True while the camera is away on the cinematic. Placing waits until it is back.
function HatchView.filming(): boolean
	return HatchDirector.filming()
end

-- True while a creature is being revealed here. The placement preview keeps out of its way until then.
function HatchView.covers(at: Vector3, radius: number): boolean
	return stage ~= nil and ((at - stage.at) * Vector3.new(1, 0, 1)).Magnitude < stage.radius + radius
end

function HatchView.play(hatch: Hatch)
	if (workspace.CurrentCamera.CFrame.Position - hatch.at.Position).Magnitude > SEEN_WITHIN then
		return
	end
	local own = if hatch.owner == Players.LocalPlayer.UserId then { at = hatch.at.Position, radius = 4 * SizeConfig.ById[hatch.size].scale } else nil
	stage = own or stage
	-- Cosmetic only: the diver sets the egg down first. The server has already committed this hatch.
	local landed, reason = pcall(Handling.land, hatch)
	if not landed then
		warn("Egg landing skipped:", reason)
	end
	if own then
		HatchExotic.retire()
	end
	if ExoticConfig.Kinds[hatch.species] then
		HatchExotic.play(hatch, shells[hatch.egg] or {}, own ~= nil)
		if stage == own then
			stage = nil
		end
		return
	end
	if own and HatchDirector.play(hatch, shells[hatch.egg] or {}) then
		if stage == own then
			stage = nil
		end
		return
	end
	local calm = GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("SeaEggHatchFX") == "Reduced"
	local mutation = MutationConfig.ById[hatch.mutation]
	local scale = SizeConfig.ById[hatch.size].scale
	local egg = ItemModels.egg(hatch.egg, hatch.size)
	egg:PivotTo(hatch.at)
	egg.Parent = workspace
	local body = egg.PrimaryPart :: BasePart
	local middle = body.CFrame
	local pieces: { { part: BasePart, offset: CFrame, out: Vector3 } } = {}
	local folder = Instance.new("Folder")
	folder.Name = "HatchShell"
	folder.Parent = workspace
	Debris:AddItem(folder, 7)
	-- The light show must never stop a hatch, so an error in it only turns it off.
	local built, spectacle: any = pcall(HatchSpectacle.new, folder, hatch, middle.Position, scale)
	if not built then
		warn("Hatch effects failed to start:", spectacle)
		spectacle = nil
	end
	local lift = if spectacle then spectacle.lift else 0
	-- A full Abyssal hatch builds up for longer and bursts from the black hole instead of the egg.
	local collapse: ((t: number) -> ())? = nil
	if hatch.mutation == "Abyssal" and spectacle and not calm then
		collapse = HatchCollapse.new(folder, hatch, scale)
	end
	local lead = if collapse then HatchCollapse.Lead else 0.52
	local began = os.clock()
	local function draw(seconds: number, centre: Vector3) -- seconds from the burst
		if collapse then
			collapse(os.clock() - began)
			if seconds < 0 then
				return
			end
		end
		if spectacle then
			local drawn, problem = pcall(spectacle.draw, seconds, centre)
			if not drawn then
				warn("Hatch effects stopped:", problem)
				spectacle = nil
			end
		end
	end
	for _, piece in shells[hatch.egg] or {} do
		local part = piece.part:Clone()
		part.Size *= scale
		local offset = CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation
		table.insert(pieces, { part = part, offset = offset, out = piece.out })
	end
	local light = Instance.new("PointLight")
	light.Color = mutation.colour
	light.Range = 10 * scale
	light.Brightness = 0
	light.Parent = body
	-- Optional preloaded audio template. Keep the existing sound set as a fallback.
	local custom = false
	local sample = script:FindFirstChild(if collapse then "AbyssalCollapse" else "AbyssalBloom")
	if hatch.mutation == "Abyssal" and sample and sample:IsA("Sound") and sample.SoundId ~= "" and sample.IsLoaded then
		local at = Instance.new("Attachment")
		at.Parent = workspace.Terrain
		at.WorldPosition = middle.Position
		Debris:AddItem(at, 5)
		local cue = sample:Clone()
		cue.Looped = false
		cue.Parent = at
		cue:Play()
		custom = true
	else
		EggEffects.play("Crack", body)
	end

	-- 1. Shaking, a little harder each moment.
	wait(0.28, function(t)
		local sway = if calm then 0 else math.sin(t * 34) * 0.13 * (0.4 + t)
		egg:PivotTo(hatch.at * CFrame.Angles(sway * 0.5, 0, sway))
		light.Brightness = t
		draw(-0.52 + t * 0.28, middle.Position)
	end)

	-- 2. The seams open and light shows through. The inner ball is what glows.
	local core = Instance.new("Part")
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = mutation.colour
	core.Size = Vector3.one * body.Size.X * 0.8
	core.Anchored = true
	core.CanCollide, core.CanTouch, core.CanQuery, core.CastShadow = false, false, false, false
	core.CFrame = middle
	core.Parent = folder
	if #pieces > 0 then
		body.Transparency = 1
		for _, piece in pieces do
			piece.part.Parent = folder
		end
	end
	wait(0.24, function(t)
		local sway = if calm then 0 else math.sin(t * 30) * 0.12
		local now = middle * CFrame.Angles(sway * 0.5, 0, sway)
		for _, piece in pieces do
			piece.part.CFrame = now * (piece.offset + piece.out * 0.16 * scale * math.ceil(t * 2) / 2)
		end
		core.CFrame = now
		light.Brightness = 1 + t
		draw(-0.24 + t * 0.24, middle.Position)
	end)

	-- 3. Burst. The creature swells out while the shell drifts away.
	egg:Destroy()
	local release = middle
	if collapse then
		release = CFrame.new(hatch.at.Position + Vector3.yAxis * HatchCollapse.height(scale)) * middle.Rotation
		local cut = false
		local sizes = {}
		for i, piece in pieces do
			sizes[i] = piece.part.Size
		end
		local before = arrivals(hatch.at.Position, 5 * scale)
		wait(lead - 0.52, function(t): boolean?
			local now = 0.52 + t * (lead - 0.52)
			local out, inward = smooth((now - 0.52) / 0.63), smooth((now - 1.94) / 0.39)
			for i, piece in pieces do
				local angle = i * 2.4 + now * 3.5
				local target = hatch.at.Position + Vector3.new(5 * math.cos(angle), 3.4 + 1.2 * math.sin(angle * 1.4 + i), 5 * math.sin(angle)) * scale
				local from = middle * (piece.offset + piece.out * 0.16 * scale)
				piece.part.CFrame = CFrame.new(from.Position:Lerp(target, out):Lerp(release.Position, inward)) * from.Rotation * CFrame.Angles(now * out * 4, i * out, now * out * 2)
				piece.part.Size = sizes[i] * (1 - 0.5 * out) * (1 - 0.93 * inward)
			end
			core.Transparency = math.clamp((now - 0.6) / 0.15, 0, 1)
			draw(now - lead, middle.Position)
			cut = arrivals(hatch.at.Position, 5 * scale) > before
			return cut
		end)
		if cut then -- its owner has already put it down here
			folder:Destroy()
			return
		end
		for i, piece in pieces do
			piece.part.Size = sizes[i] * 0.5
		end
	end
	if not custom then
		local soundAt = Instance.new("Attachment")
		soundAt.Parent = workspace.Terrain
		soundAt.WorldPosition = release.Position
		Debris:AddItem(soundAt, 5)
		EggEffects.play("Hatch", soundAt)
		if mutation.fanfare > 0 then
			EggEffects.play("Fanfare" .. mutation.fanfare, soundAt)
		end
	end
	local creature = ItemModels.creature(hatch.species, hatch.size, hatch.mutation)
	local full = creature:GetScale()
	local rise = hatch.at.Position.Y + math.max(ItemModels.hover(hatch.species, creature) + 1, lift)
	local rest = CFrame.new(hatch.at.X, rise, hatch.at.Z) * hatch.at.Rotation
	local shine = Instance.new("PointLight")
	shine.Color = mutation.colour
	shine.Range = 14 * scale
	shine.Brightness = 1.2
	shine.Parent = creature.PrimaryPart
	creature:ScaleTo(full * 0.25)
	creature:PivotTo(release)
	creature.Parent = workspace
	local spin = {}
	local view = workspace.CurrentCamera.CFrame
	local toCamera = middle:VectorToObjectSpace((view.Position - middle.Position).Unit)
	local aside = middle:VectorToObjectSpace(view.RightVector)
	for i, piece in pieces do
		local toward = piece.out:Dot(toCamera)
		if toward > 0 then -- shell flying at the viewer would cover the face, so it goes sideways instead
			local flat = piece.out - toCamera * toward
			flat = if flat.Magnitude > 0.1 then flat.Unit else aside
			piece.out = flat * piece.out.Magnitude
		end
		spin[i] = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5
	end
	local function drift(t: number) -- seconds since the burst
		for i, piece in pieces do
			local out = piece.out * scale * (if calm then 1.1 else 5.5) * (1 - math.exp(-3.2 * t))
			local fall = Vector3.new(0, 1.6 * t - 2.4 * t * t, 0)
			local turn = if calm then Vector3.zero else spin[i] * t
			piece.part.CFrame = release * CFrame.new(out) * piece.offset * CFrame.Angles(turn.X, turn.Y, turn.Z) + fall
			piece.part.Transparency = math.clamp((t - 0.5) / 0.7, 0, 1)
		end
	end
	wait(0.38, function(t)
		local back = if calm then t else 1 + 2.7 * (t - 1) ^ 3 + 1.7 * (t - 1) ^ 2 -- overshoots a little, then settles
		creature:ScaleTo(full * (0.25 + 0.75 * back))
		creature:PivotTo(release:Lerp(rest, 1 - (1 - t) ^ 2))
		core.Transparency = math.min(1, t * 3)
		draw(t * 0.38, creature:GetPivot().Position)
		drift(t * 0.38)
	end)
	core:Destroy()
	local sparks = MutationFx.apply(creature, hatch.mutation, 4)
	if sparks then
		sparks:Emit(if calm then 1 else 3 + mutation.fanfare * 2)
	end
	-- Keep the placement and hotbar labels; avoid a second floating card over the face.

	-- 4. It hovers for a moment, then goes to its new owner. They already have it, so nothing waits for this.
	local mine = Players:GetPlayerByUserId(hatch.owner)
	local placed = false -- a quick owner may put it straight back down here; two of them would overlap
	wait(1.7, function(t): boolean?
		local s = t * 1.7
		creature:PivotTo(rest * CFrame.new(0, math.sin(s * 3) * 0.25, 0) * CFrame.Angles(0, if calm then 0 else math.sin(s * 2.2) * 0.35, 0))
		shine.Brightness = 1.2 * (1 - t)
		draw(0.38 + s, creature:GetPivot().Position)
		drift(0.38 + s)
		for _, part in CollectionService:GetTagged("SeaEggCreature") do
			placed = placed or (part:IsA("BasePart") and (part.Position - hatch.at.Position).Magnitude < 5 * scale)
		end
		return placed
	end)
	draw(3, creature:GetPivot().Position)
	if stage == own then
		stage = nil
	end
	local from = creature:GetPivot()
	wait(if placed then 0.01 else 0.3, function(t)
		local character = mine and mine.Character
		local goal = if character then character:GetPivot().Position else from.Position
		creature:ScaleTo(full * math.max(0.05, 1 - t))
		creature:PivotTo(from:Lerp(CFrame.new(goal) * from.Rotation, t * t))
	end)
	creature:Destroy()
	folder:Destroy()
end

return HatchView
