--!strict
-- Shows Tidecrown at every part tagged "TidecrownStage", on this client only. Display only: it owns nothing, saves
-- nothing and earns nothing. Attributes of a stage: Length in studs, Aura (on or off), Path ("Swim" or "Hover"), Span,
-- Quality ("Auto", "Full" or "Phone").
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("TidecrownConfig"))
local Body = require(script:WaitForChild("TidecrownBody"))
local Aura = require(script:WaitForChild("TidecrownAura"))
local Voice = require(script:WaitForChild("TidecrownSound"))
local template = shared:WaitForChild("TidecrownModel") :: Model

type Show = {
	stage: BasePart, folder: Folder, rig: Body.Rig, aura: Aura.Aura, voice: Voice.Voice, lit: boolean,
	distance: number, drawn: number, at: Vector3,
}
local shows: { [Instance]: Show } = {}
local watched: { [Instance]: RBXScriptConnection } = {}
local panel: (() -> ())?

local function clear(stage: Instance)
	local show = shows[stage]
	if show then
		shows[stage] = nil
		show.folder:Destroy()
	end
end

local function build(stage: Instance)
	clear(stage)
	if not (stage:IsA("BasePart") and stage:IsDescendantOf(workspace)) then
		return
	end
	local length = math.clamp(stage:GetAttribute("Length") :: number? or 64, 10, 120)
	local folder = Instance.new("Folder")
	folder.Name = "Tidecrown"
	local rig = Body.new(template, length, stage.CFrame, stage:GetAttribute("Path") ~= "Hover", stage:GetAttribute("Span") :: number?, folder)
	local aura = Aura.new(rig, folder)
	local voice = Voice.new(rig.mesh, length)
	folder.Parent = workspace
	Body.play(rig)
	shows[stage] = {
		stage = stage, folder = folder, rig = rig, aura = aura, voice = voice, lit = stage:GetAttribute("Aura") ~= false,
		distance = 0, drawn = 0, at = stage.Position,
	}
end

local function watch(stage: Instance)
	local waiting = false
	watched[stage] = stage.AttributeChanged:Connect(function(name)
		local show = shows[stage]
		if name == "Aura" and show then
			show.lit = stage:GetAttribute("Aura") ~= false -- nothing is rebuilt
		elseif name == "Quality" then
			return -- read four times a second
		elseif not waiting then
			waiting = true
			task.defer(function()
				waiting = false
				build(stage)
			end)
		end
	end)
	build(stage)
	if panel then -- the stage can arrive after this script starts
		panel()
		panel = nil
	end
end

CollectionService:GetInstanceRemovedSignal(Config.Tag):Connect(function(stage)
	if watched[stage] then
		watched[stage]:Disconnect()
		watched[stage] = nil
	end
	clear(stage)
end)

-- Two prompts for the review, seen and used on this client only: aura on and off, and the next size.
panel = function()
	local post = Instance.new("Part")
	post.Name = "TidecrownPanel"
	post.Size = Vector3.one
	post.Anchored, post.CanCollide, post.CanTouch, post.CanQuery, post.CastShadow = true, false, false, false, false
	post.Transparency = 1
	post.Position = Config.Panel
	local function prompt(action: string, key: Enum.KeyCode, pad: Enum.KeyCode, down: number, act: (Instance) -> ())
		local new = Instance.new("ProximityPrompt")
		new.ObjectText, new.ActionText = "Tidecrown", action
		new.KeyboardKeyCode, new.GamepadKeyCode = key, pad
		new.MaxActivationDistance = 14
		new.RequiresLineOfSight = false
		new.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		new.UIOffset = Vector2.new(0, down)
		new.Triggered:Connect(function()
			for stage in shows do
				act(stage)
			end
		end)
		new.Parent = post
	end
	prompt("Aura on / off", Enum.KeyCode.T, Enum.KeyCode.ButtonY, 0, function(stage)
		stage:SetAttribute("Aura", stage:GetAttribute("Aura") == false)
	end)
	prompt("Next size", Enum.KeyCode.Y, Enum.KeyCode.ButtonB, 80, function(stage)
		local i = table.find(Config.Sizes, stage:GetAttribute("Length") :: number) or 0
		stage:SetAttribute("Length", Config.Sizes[i % #Config.Sizes + 1])
	end)
	post.Parent = workspace
end

for _, stage in CollectionService:GetTagged(Config.Tag) do
	task.spawn(watch, stage)
end
CollectionService:GetInstanceAddedSignal(Config.Tag):Connect(watch)

-- Phones and low graphics never get the richest effects.
local function modest(): boolean
	local level = settings.SavedQualityLevel.Value
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch or (level > 0 and level <= 4)
end

local sorted: { Show } = {}
local judged = 0
RunService.PreRender:Connect(function()
	if not next(shows) then
		return
	end
	local camera = workspace.CurrentCamera
	local view = camera.CFrame
	local t = workspace:GetServerTimeNow() % 86400
	local calm = GuiService.ReducedMotionEnabled

	if os.clock() - judged > 0.25 then
		judged = os.clock()
		table.clear(sorted)
		for _, show in shows do
			show.distance = (show.at - view.Position).Magnitude / show.rig.length
			table.insert(sorted, show)
		end
		table.sort(sorted, function(a, b)
			return a.distance < b.distance
		end)
		local usual = if modest() then 2 else 3
		for i, show in sorted do
			local asked = show.stage:GetAttribute("Quality")
			local most = if asked == "Full" then 3 elseif asked == "Phone" then 2 else usual
			local detail = if show.distance > Config.Detail.Far then 1 elseif show.distance > Config.Detail.Near or i > Config.Detail.Rich then 2 else 3
			Aura.setDetail(show.aura, if show.lit then math.min(detail, most) else 0)
			show.rig.mesh.CastShadow = most == 3 and detail >= 2
			Body.stroke(show.rig, if calm then 0 else Config.Stroke(show.rig.length))
		end
	end

	local edge = math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	for _, show in shows do
		local rig = show.rig
		local along = if calm then rig.span * 0.31 else t * Config.Route.Speed * rig.length
		Voice.update(show.voice, show.lit, if calm then 1000 else Aura.since(t))
		-- Out of view it only keeps its place; far away it is worked out at half the rate.
		local offset = view:PointToObjectSpace(show.at)
		local reach = rig.length * 1.3
		local unseen = offset.Z > reach or math.abs(offset.X) - reach > math.max(0, -offset.Z) * edge * 1.1 + reach * 0.3
		local wait = if unseen then 0.25 elseif show.aura.detail == 1 then 1 / 30 else 0
		if show.drawn > 0 and t >= show.drawn and t - show.drawn < wait then
			continue
		end
		show.drawn = t
		local turn = Body.pose(rig, along)
		show.at = Body.at(rig, along, rig.length * 0.35).Position
		Aura.update(show.aura, rig, along, t, turn, calm)
	end
end)
