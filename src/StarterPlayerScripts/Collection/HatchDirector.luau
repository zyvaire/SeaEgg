--!strict
-- Runs the owner's own hatches: one choreography per egg (HatchMoves), or the Supernova for Abyssal.
-- Returns false for everything else, and HatchView then plays the shared reveal. Local and cosmetic: the
-- server has already hatched the egg and given the creature. Only one of these shows runs at a time.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ItemModels = require(shared:WaitForChild("ItemModels"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local HatchMoves = require(script.Parent:WaitForChild("HatchMoves"))
local HatchSupernova = require(script.Parent:WaitForChild("HatchSupernova"))
local MutationFx = require(script.Parent:WaitForChild("MutationFx"))

type Hatch = HatchSupernova.Hatch
type Piece = HatchSupernova.Piece
type Theme = { main: Color3, accent: Color3, dark: Color3 }

local rgb = Color3.fromRGB
local THEMES: { [string]: Theme } = {
	SunstripeEgg = { main = rgb(255, 122, 0), accent = rgb(255, 214, 40), dark = rgb(8, 34, 96) },
	AnemoneEgg = { main = rgb(255, 40, 128), accent = rgb(255, 150, 80), dark = rgb(40, 8, 84) },
	CoralEgg = { main = rgb(255, 84, 96), accent = rgb(40, 232, 150), dark = rgb(6, 40, 74) },
	ShellEgg = { main = rgb(30, 110, 255), accent = rgb(130, 250, 255), dark = rgb(8, 34, 112) },
	StingEgg = { main = rgb(150, 50, 255), accent = rgb(60, 226, 255), dark = rgb(34, 10, 92) },
	CrownEgg = { main = rgb(255, 148, 0), accent = rgb(255, 230, 90), dark = rgb(48, 10, 84) },
	PrismEgg = { main = rgb(255, 60, 176), accent = rgb(90, 232, 255), dark = rgb(40, 14, 96) },
}
local FINISH: { [string]: Color3 } = {
	Normal = Color3.new(1, 1, 1), Silver = rgb(226, 240, 255), Golden = rgb(255, 190, 0), Diamond = rgb(90, 224, 255), Rainbow = Color3.new(1, 1, 1),
}
local SECOND: { [string]: Color3 } = { Golden = rgb(255, 244, 170), Diamond = rgb(214, 246, 255) }

local current: Instance? = nil
local HatchDirector = {}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function perform(root: Part, hatch: Hatch, pieces: { Piece }, arrived: () -> boolean)
	local player = Players.LocalPlayer
	local scale = SizeConfig.ById[hatch.size].scale
	local mutation = MutationConfig.ById[hatch.mutation]
	local plan = HatchMoves.plan(hatch.egg, hatch.rarity, hatch.mutation)
	local theme = THEMES[hatch.egg]
	local egg = ItemModels.egg(hatch.egg, hatch.size)
	local pet = ItemModels.creature(hatch.species, hatch.size, hatch.mutation)
	egg:PivotTo(hatch.at)
	local body = egg.PrimaryPart :: BasePart
	local shape = body.Size
	local middle = body.Position
	local full = pet:GetScale()
	local rest = hatch.at.Position.Y + ItemModels.hover(hatch.species, pet) + 1 - middle.Y -- above the egg's middle

	-- The stage faces the diver's camera, as it was when the egg landed.
	local eye = workspace.CurrentCamera.CFrame.Position
	local toward = (eye - middle) * Vector3.new(1, 0, 1)
	local frame = CFrame.lookAlong(middle, if toward.Magnitude > 0.1 then -toward.Unit else Vector3.zAxis)
	root.CFrame = frame

	local palette = { theme.main, theme.accent, FINISH[hatch.mutation] }
	for i = 0, 5 do
		palette[i + 4] = Color3.fromHSV(i / 6, 0.86, 1)
	end
	palette[10] = SECOND[hatch.mutation] or palette[3]
	local painter = HatchLines.new(root)
	local big = scale * 1.25 -- the show is drawn a little larger than the egg, so it reads from a swimming camera
	local pen: HatchMoves.Pen = {
		lite = UserInputService.PreferredInput == Enum.PreferredInput.Touch,
		floor = (hatch.at.Position.Y - middle.Y) / big,
		line = function(a, b, from, to, key, opacity)
			painter.line(a * big, b * big, from * big, to * big, palette[key], opacity)
		end,
		arc = function(o, u, v, r, phase, span, from, to, key, opacity)
			painter.arc(o * big, u, v, r * big, phase, span, from * big, to * big, palette[key], opacity)
		end,
		ring = function(o, u, v, r, phase, gap, width, key, opacity, count)
			painter.ring(o * big, u, v, r * big, phase, gap, width * big, palette[key], opacity, count)
		end,
	}
	-- Pale sand hides bright lines, so every opening gets its own dark water to glow against.
	local pool = HatchLines.part(root, "Pool", Enum.PartType.Cylinder, theme.dark)
	local back = HatchLines.part(root, "Back", Enum.PartType.Cylinder, theme.dark)
	local core = HatchLines.part(root, "Core", Enum.PartType.Ball, theme.accent)
	local light = Instance.new("PointLight")
	light.Color = theme.accent:Lerp(mutation.colour, 0.5)
	light.Range = 14 * scale
	light.Brightness = 0
	light.Parent = root
	local shards: { { part: BasePart, offset: CFrame, out: Vector3, spin: Vector3 } } = {}
	for i, piece in pieces do
		local part = piece.part:Clone()
		part.Size *= scale
		local away = piece.out
		if away:Dot(Vector3.zAxis) > 0.2 then -- a shard flying at the diver would cover the face
			away = Vector3.new(away.X + (if away.X < 0 then -0.6 else 0.6), away.Y, -0.1).Unit
		end
		shards[i] = { part = part, offset = CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation, out = away, spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 7 }
	end
	EggEffects.play("Place", root)
	egg.Parent = root

	local start = os.clock()
	local cracked, revealed, opened = false, false, false
	local nextCheck = 0.8
	while current == root and root.Parent do
		local t = os.clock() - start
		if t >= plan.finish then
			break
		end
		if t >= nextCheck then
			nextCheck = t + 0.1
			if arrived() then
				break
			end
		end
		painter.begin()
		local pose = HatchMoves.sample(plan, t, pen)
		local since = t - plan.hit
		local charge = smooth(t / plan.hit)
		local calm = 1 - smooth((since - 0.45) / 0.7)
		local point = pose.at * big
		HatchLines.disc(pool, frame.Position + Vector3.yAxis * (pen.floor * big + 0.06), Vector3.yAxis, scale * (1.6 + 1.6 * charge + (1.4 + 0.3 * plan.tier) * pose.pop), 0.75 * smooth(t / 0.25) * calm)
		local eyeNow = workspace.CurrentCamera.CFrame.Position
		local here = frame:PointToWorldSpace(point + Vector3.yAxis * (rest - point.Y) * pose.pop)
		local view = (eyeNow - here).Unit
		-- A porthole of deep water behind it, rimmed in the egg's colours.
		local wide = scale * (0.8 + 2 * charge + (1.5 + 0.25 * plan.tier) * pose.pop)
		HatchLines.disc(back, here - view * 2.8 * scale, view, wide, 0.9 * charge * calm)
		local facing = frame:VectorToObjectSpace(view)
		local across = Vector3.yAxis:Cross(facing).Unit
		local upright = facing:Cross(across)
		local rim = frame:PointToObjectSpace(here - view * 2.7 * scale)
		painter.ring(rim, across, upright, wide, 0, 0, 0.3 * scale, theme.main, charge * calm)
		painter.ring(rim, across, upright, wide * 0.93, t * 2, 0.35, 0.13 * scale, theme.accent, charge * calm)
		painter.finish()
		light.Brightness = 1.6 * charge * calm + 3 * math.max(0, 1 - math.abs(since) / 0.15)

		if not cracked and since >= -0.23 then
			cracked = true
			EggEffects.play("Crack", root)
			if #shards > 0 then
				opened = true
				body.Transparency = 1
				for _, shard in shards do
					shard.part.Parent = root
				end
			end
			core.Transparency = 0
		end
		if since < 0 then
			local girth = 1 - pose.squash / 2
			body.Size = shape * Vector3.new(girth, 1 + pose.squash, girth)
			-- Squash toward the sand, not toward its middle.
			local base = CFrame.new(frame:PointToWorldSpace(point + Vector3.yAxis * shape.Y * pose.squash / 2))			local turned = base * frame.Rotation * CFrame.Angles(0, pose.spin, pose.tilt) * frame.Rotation:Inverse() * hatch.at.Rotation
			body.CFrame = turned
			for _, other in egg:GetDescendants() do -- a stand-in's front marker keeps up with its body
				if other ~= body and other:IsA("BasePart") then
					other.CFrame = turned * CFrame.new(0, 0, -shape.Z / 2)
				end
			end
			if opened then
				local gap = 0.2 * scale * math.ceil((since + 0.23) / 0.23 * 2) / 2
				for _, shard in shards do
					shard.part.CFrame = turned * (shard.offset + shard.out * gap)
				end
			end
			core.CFrame = turned
			core.Size = Vector3.one * shape.X * (0.72 + 0.1 * smooth((since + 0.23) / 0.23))
		else
			if not revealed then
				revealed = true
				egg:Destroy()
				pet:ScaleTo(full * 0.05)
				pet.Parent = root
				EggEffects.play("Hatch", root)
				local fanfare = math.max(mutation.fanfare, plan.tier - 3)
				if fanfare > 0 then
					EggEffects.play("Fanfare" .. math.min(fanfare, 3), root)
				end
				EggEffects.burst(here, (0.55 + 0.06 * plan.tier) * scale, nil, theme.accent)
				local sparks = MutationFx.apply(pet, hatch.mutation, 4)
				if sparks then
					sparks:Emit(4 + mutation.fanfare * 3)
				end
			end
			core.Size = Vector3.one * math.max(0.05, shape.X * 0.95 * (1 - since / 0.2))
			core.Transparency = math.clamp(since / 0.2, 0, 1)
			core.CFrame = CFrame.new(here)
			for _, shard in shards do
				local far = 5.5 * scale * (1 - math.exp(-3.4 * since))
				local way = CFrame.Angles(0, pose.swirl * since, 0):VectorToWorldSpace(shard.out)
				local fall = Vector3.yAxis * (1.8 * since - 3 * since * since)
				shard.part.CFrame = frame * CFrame.new(point + way * far + fall) * shard.offset * CFrame.Angles(shard.spin.X * since, shard.spin.Y * since, shard.spin.Z * since)
				shard.part.Transparency = math.clamp((since - 0.45) / 0.5, 0, 1)
			end
			local leave = math.clamp((t - plan.finish + 0.28) / 0.28, 0, 1)
			local x = math.min(1, since / 0.42)
			local grown = if since < 0.42 then 1 + 2.7 * (x - 1) ^ 3 + 1.7 * (x - 1) ^ 2 else 1
			pet:ScaleTo(full * math.max(0.05, grown * (1 - leave)))
			local at = here + Vector3.yAxis * math.sin(math.max(0, since - 0.5) * 3) * 0.22
			local flatEye = Vector3.new(eyeNow.X, at.Y, eyeNow.Z)
			local turn = pose.swirl * 2 * (1 - smooth(since / 0.5)) + 0.2 * math.sin(math.max(0, since - 0.5) * 3)
			local facing = CFrame.lookAt(at, flatEye) * CFrame.Angles(0, turn, 0)
			local character = player.Character
			if leave > 0 and character then
				facing = facing:Lerp(CFrame.new(character:GetPivot().Position) * facing.Rotation, leave * leave)
			end
			pet:PivotTo(facing)
		end
		RunService.PreRender:Wait()
	end
	egg:Destroy()
	pet:Destroy()
end

-- Ends the show that is running, with its sounds, props and camera.
function HatchDirector.retire()
	local old = current
	current = nil
	if old then
		HatchSupernova.release()
		old:Destroy()
	end
end

-- True while the Supernova has the camera.
function HatchDirector.filming(): boolean
	return HatchSupernova.filming
end

function HatchDirector.play(hatch: Hatch, pieces: { Piece }): boolean
	local player = Players.LocalPlayer
	if hatch.owner ~= player.UserId then
		return false
	end
	HatchDirector.retire()
	local mode = player:GetAttribute("SeaEggHatchFX")
	if mode == "Off" or mode == "Reduced" or GuiService.ReducedMotionEnabled or not THEMES[hatch.egg] then
		return false
	end
	local abyssal = hatch.mutation == "Abyssal"
	if not abyssal and not FINISH[hatch.mutation] then
		return false
	end
	local root = HatchLines.part(workspace, "SeaEggHatchDirector", Enum.PartType.Block, Color3.new())
	root.Size = Vector3.one * 0.1
	Debris:AddItem(root, 9)
	current = root

	-- A creature put down here ends the show: two of them would overlap.
	local near = 5 * SizeConfig.ById[hatch.size].scale
	local before: { [Instance]: boolean } = {}
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		before[part] = true
	end
	local function arrived(): boolean
		for _, part in CollectionService:GetTagged("SeaEggCreature") do
			if not before[part] and part:IsA("BasePart") and (part.Position - hatch.at.Position).Magnitude < near then
				return true
			end
		end
		return false
	end
	local shown = true
	local began = os.clock()
	local ok, problem = pcall(function()
		if abyssal then
			shown = HatchSupernova.play(root, hatch, pieces, function(): boolean
				return current == root and root.Parent ~= nil
			end, arrived)
		else
			perform(root, hatch, pieces, arrived)
		end
	end)
	if current == root then
		current = nil
	end
	root:Destroy()
	if not ok then
		warn("Hatch show failed:", problem)
		-- Late in the show the creature has been seen; playing it again would be a second hatch.
		return os.clock() - began > 0.5
	end
	return shown
end

return HatchDirector
