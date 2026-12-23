--!strict
-- Shows Lunara above every part tagged "LunaraStage", on this client only. Display only: it owns nothing, saves nothing
-- and earns nothing. Attributes of a stage: Width in studs, Look (a mutation name), Path ("Hover" or "Glide"), Radius.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("LunaraConfig"))
local Aura = require(script:WaitForChild("LunaraAura"))
local Body = require(script:WaitForChild("LunaraBody"))
local template = shared:WaitForChild("LunaraModels")
local Motion = Config.Motion

type Show = {
	stage: BasePart, folder: Folder, rig: Body.Rig, aura: Aura.Aura, look: string, width: number, path: string, radius: number,
	frames: { CFrame }, distance: number, drawn: number,
}
local shows: { [Instance]: Show } = {}
local building: { [Instance]: boolean } = {}

local function clear(stage: Instance)
	local show = shows[stage]
	if show then
		shows[stage] = nil
		show.folder:Destroy()
	end
end

local function build(stage: Instance)
	if building[stage] or not (stage:IsA("BasePart") and stage:IsDescendantOf(workspace)) then
		return
	end
	building[stage] = true
	clear(stage)
	local look = stage:GetAttribute("Look") :: string? or "Abyssal"
	if not Config.Looks[look] then
		look = "Normal"
	end
	local width = math.clamp(stage:GetAttribute("Width") :: number? or 60, 10, 120)
	local folder = Instance.new("Folder")
	folder.Name = "Lunara"
	local rig = Body.new(template, look, width, folder)
	local floor = CFrame.new(stage.Position + Vector3.new(0, stage.Size.Y / 2, 0))
	local aura = Aura.new(template, look, width, floor, folder)
	building[stage] = nil
	if not stage:IsDescendantOf(workspace) then
		folder:Destroy()
		return
	end
	folder.Parent = workspace
	shows[stage] = {
		stage = stage, folder = folder, rig = rig, aura = aura, look = look, width = width,
		path = stage:GetAttribute("Path") :: string? or "Hover", radius = stage:GetAttribute("Radius") :: number? or width,
		frames = {}, distance = 0, drawn = 0,
	}
end

local function watch(stage: Instance)
	local waiting = false
	stage.AttributeChanged:Connect(function()
		if not waiting then
			waiting = true
			task.defer(function()
				waiting = false
				build(stage)
			end)
		end
	end)
	build(stage)
end

-- Where the creature is and how fast it turns.
local function place(show: Show, t: number, calm: boolean): (CFrame, number)
	local stage, width = show.stage, show.width
	local home = stage.CFrame * CFrame.new(0, stage.Size.Y / 2 + Config.Float(width), 0)
	if calm then
		return home, 0
	end
	if show.path == "Glide" then
		-- A long oval, nose along the path.
		local wide, long = show.radius, show.radius * 1.5
		local speed = Motion.Glide * width / math.sqrt(wide * long)
		local a = t * speed
		local at = Vector3.new(wide * math.cos(a), 0.08 * width * math.sin(a * 2), long * math.sin(a))
		local way = Vector3.new(-wide * math.sin(a), 0.16 * width * math.cos(a * 2), long * math.cos(a))
		local flat = wide * wide * math.sin(a) ^ 2 + long * long * math.cos(a) ^ 2
		return home * CFrame.lookAlong(at, way), -speed * wide * long / flat
	end
	local s = Motion.TurnSpeed * math.sqrt(30 / width)
	local yaw = Motion.Turn * (0.75 * math.sin(t * s * 2) + 0.25 * math.sin(t * s * 4.6 + 1))
	local turning = Motion.Turn * s * (1.5 * math.cos(t * s * 2) + 1.15 * math.cos(t * s * 4.6 + 1))
	local drift = CFrame.new(0.02 * width * math.sin(t * s * 1.3), 0.025 * width * math.sin(t * s * 3.1), 0.04 * width * math.sin(t * s * 1.7 + 2))
	return home * drift * CFrame.Angles(0, yaw, 0), turning * 2.5
end

for _, stage in CollectionService:GetTagged(Config.Tag) do
	task.spawn(watch, stage)
end
CollectionService:GetInstanceAddedSignal(Config.Tag):Connect(watch)
CollectionService:GetInstanceRemovedSignal(Config.Tag):Connect(clear)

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
	local t = workspace:GetServerTimeNow() % 86400
	local calm = GuiService.ReducedMotionEnabled
	local eye = camera.CFrame.Position

	if os.clock() - judged > 0.25 then
		judged = os.clock()
		table.clear(sorted)
		for _, show in shows do
			show.distance = (show.stage.Position - eye).Magnitude / show.width
			table.insert(sorted, show)
		end
		table.sort(sorted, function(a, b)
			return a.distance < b.distance
		end)
		local most = if modest() then 2 else 3
		local rich = 0
		for _, show in sorted do
			local detail = if show.distance > Config.Detail.Far then 1 elseif show.distance > Config.Detail.Near then 2 else 3
			if detail == 3 then
				rich += 1
				detail = if rich <= Config.Detail.Rich then most else 2
			end
			Aura.setDetail(show.aura, detail)
		end
	end

	for _, show in shows do
		-- Nothing is worked out for one that is out of view, and distant ones move at half the rate.
		local reach = show.width * 1.1 + (if show.path == "Glide" then show.radius * 1.5 else 0)
		local offset = camera.CFrame:PointToObjectSpace(show.stage.Position + Vector3.new(0, Config.Float(show.width), 0))
		local edge = math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
		local unseen = -offset.Z < -reach or math.abs(offset.X) - reach > math.max(0, -offset.Z) * edge * 1.1 + reach * 0.4
		if unseen and show.drawn > 0 then
			continue
		end
		if show.drawn > 0 and show.aura.detail == 1 and t - show.drawn < 1 / 30 and t >= show.drawn then
			continue
		end
		show.drawn = t
		local root, turning = place(show, t, calm)
		local open = Body.pose(show.rig, root, t, turning, calm)
		local rig, frames = show.rig, show.frames
		for i, name in rig.names do
			frames[i] = rig.frames[name] * rig.rests[i]
		end
		workspace:BulkMoveTo(rig.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		Aura.update(show.aura, rig, root, t, open, calm)
	end
end)
