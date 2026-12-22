--!strict
-- The hatch, played in the world for everyone nearby: the egg shakes, splits along its seams, bursts, and the
-- creature appears at 0.52s, or 2.45s for a full Abyssal reveal. No camera or control is ever taken.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GeometryService = game:GetService("GeometryService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Spectacle = require(script.Parent.HatchSpectacle)

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local EggConfig = require(shared:WaitForChild("EggConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))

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
		for _, name in {"AbyssalBloom", "AbyssalCollapse"} do
			local sample = script:FindFirstChild(name)
			if sample and sample:IsA("Sound") and sample.SoundId ~= "" then table.insert(first, sample) end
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

function HatchView.play(hatch: Hatch)
	if (workspace.CurrentCamera.CFrame.Position - hatch.at.Position).Magnitude > SEEN_WITHIN then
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
	Debris:AddItem(folder, 6.5)
	egg.Parent = folder
	local ok, result = pcall(Spectacle.new, folder, hatch, middle.Position, scale)
	local visual: any = result
	if not ok then
		warn("Hatch VFX setup failed", visual)
		visual = nil
	end
	local function drawFX(t: number, center: Vector3)
		if type(visual) == "function" then
			local success, reason = pcall(visual, t, center)
			if not success then
				warn("Hatch VFX playback failed", reason)
				visual = nil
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
	local epic = hatch.mutation == "Abyssal" and not calm and type(visual) == "function"
	local lead = if epic then 2.45 else 0.52
	local release = if epic then middle + Vector3.yAxis * (hatch.at.Y + 0.13 + 3.55 * 1.52 * math.clamp(scale, 0.78, 2.3) - middle.Y) else middle
	local sizes: {Vector3} = {}
	for i, piece in pieces do sizes[i] = piece.part.Size end
	local existing: {[Instance]: boolean} = {}
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		if part:IsA("BasePart") and (part.Position - hatch.at.Position).Magnitude < 5 * scale then existing[part] = true end
	end
	local function nearbyPet(): boolean
		for _, part in CollectionService:GetTagged("SeaEggCreature") do
			if not existing[part] and part:IsA("BasePart") and (part.Position - hatch.at.Position).Magnitude < 5 * scale then return true end
		end
		return false
	end
	local custom = false
	local audioAnchor: Attachment? = nil
	local sample = script:FindFirstChild(if epic then "AbyssalCollapse" else "AbyssalBloom")
	if hatch.mutation == "Abyssal" and sample and sample:IsA("Sound") and sample.SoundId ~= "" and sample.IsLoaded then
		local at = Instance.new("Attachment")
		audioAnchor = at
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
		drawFX(-lead + t*0.28, middle.Position)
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
		if epic then now += Vector3.yAxis * (0.8 * scale * t) end
		for _, piece in pieces do
			piece.part.CFrame = now * (piece.offset + piece.out * 0.16 * scale * math.ceil(t * 2) / 2)
		end
		core.CFrame = now
		light.Brightness = 1 + t
		drawFX(-lead + 0.28 + t*0.24, middle.Position)
	end)

	-- 3. Burst. The creature swells out while the shell drifts away.
	egg:Destroy()
	if epic then
		local function smooth(x: number): number
			x = math.clamp(x, 0, 1)
			return x*x*(3-2*x)
		end
		local stopped = false
		local nextCheck = 0.9
		wait(lead - 0.52, function(t): boolean?
			local elapsed = 0.52 + t * (lead - 0.52)
			if elapsed >= nextCheck then
				nextCheck = elapsed + 0.12
				stopped = nearbyPet()
				if stopped then return true end
			end
			local orbit = smooth((elapsed - 0.52)/0.63)
			local pinch = smooth((elapsed - 1.94)/0.39)
			local lift = middle + Vector3.yAxis * (0.8 * scale)
			for i, piece in pieces do
				local angle = i*2.4 + elapsed*3.5
				local target = hatch.at + Vector3.new(5*math.cos(angle), 2.8+1.2*math.sin(angle*1.4+i), 5*math.sin(angle))*scale
				local start = lift * (piece.offset + piece.out * 0.16 * scale)
				local turn = elapsed*orbit*2
				piece.part.CFrame = start:Lerp(target, orbit):Lerp(release, pinch) * CFrame.Angles(turn*2, (-1)^i*turn, turn)
				piece.part.Size = sizes[i] * ((1-0.58*orbit)*(1-0.93*pinch))
			end
			core.Position = lift.Position:Lerp(release.Position, orbit)
			core.Transparency = if elapsed < 0.58 or elapsed > 2.18 then 0 else 1
			core.Size = Vector3.one * scale * (if elapsed < 1 then 2.1 else 0.26 + 3.56*math.exp(-((elapsed-lead-0.056)/0.085)^2))
			drawFX(elapsed - lead, middle.Position)
			return false
		end)
		if stopped then
			if audioAnchor then audioAnchor:Destroy() end
			folder:Destroy()
			return
		end
	end
	if not custom then
		local soundAt = Instance.new("Attachment")
		soundAt.Parent = workspace.Terrain
		soundAt.WorldPosition = middle.Position
		Debris:AddItem(soundAt, 5)
		EggEffects.play("Hatch", soundAt)
		if mutation.fanfare > 0 then
			EggEffects.play("Fanfare" .. mutation.fanfare, soundAt)
		end
	end
	local creature = ItemModels.creature(hatch.species, hatch.size, hatch.mutation)
	local full = creature:GetScale()
	local rise = hatch.at.Position.Y + ItemModels.hover(hatch.species, creature) + 1
	local rest = CFrame.new(hatch.at.X, rise, hatch.at.Z) * hatch.at.Rotation
	local shine = Instance.new("PointLight")
	shine.Color = mutation.colour
	shine.Range = 14 * scale
	shine.Brightness = 1.2
	shine.Parent = creature.PrimaryPart
	creature:ScaleTo(full * 0.25)
	creature:PivotTo(release)
	creature.Parent = folder
	local spin = {}
	for i, piece in pieces do
		spin[i] = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5
	end
	local function drift(t: number) -- seconds since the burst
		for i, piece in pieces do
			local out = piece.out * scale * (if calm then 1.1 else 5.5) * (1 - math.exp(-3.2 * t))
			local fall = Vector3.new(0, 1.6 * t - 2.4 * t * t, 0)
			local turn = if calm then Vector3.zero else spin[i] * t
			local offset = piece.offset
			if epic then
				local spread = math.min(1, t/0.17)
				piece.part.Size = sizes[i] * (0.42*(0.07+0.93*spread))
				offset = CFrame.new(offset.Position * spread) * offset.Rotation
			end
			piece.part.CFrame = release * CFrame.new(out) * offset * CFrame.Angles(turn.X, turn.Y, turn.Z) + fall
			piece.part.Transparency = math.clamp((t - 0.5) / 0.7, 0, 1)
		end
	end
	wait(0.38, function(t)
		local back = if calm then t else 1 + 2.7 * (t - 1) ^ 3 + 1.7 * (t - 1) ^ 2 -- overshoots a little, then settles
		creature:ScaleTo(full * (0.25 + 0.75 * back))
		creature:PivotTo(release:Lerp(rest, 1 - (1 - t) ^ 2))
		if epic then
			core.Size = Vector3.one * scale * (0.26 + 3.56*math.exp(-((t*0.38-0.056)/0.085)^2))
		end
		core.Transparency = math.min(1, t * 3)
		drawFX(t * 0.38, creature:GetPivot().Position)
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
	local duration = if epic then 1.05 else 1.7
	wait(duration, function(t): boolean?
		local s = t * duration
		creature:PivotTo(rest * CFrame.new(0, math.sin(s * 3) * 0.25, 0) * CFrame.Angles(0, if calm then 0 else math.sin(s * 2.2) * 0.35, 0))
		shine.Brightness = 1.2 * (1 - t)
		drawFX(0.38 + s, creature:GetPivot().Position)
		drift(0.38 + s)
		placed = nearbyPet()
		return placed
	end)
	drawFX(3, creature:GetPivot().Position)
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

