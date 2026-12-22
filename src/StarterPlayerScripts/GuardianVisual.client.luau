--!strict
-- Cosmetic only, on this client. Draws the King Puffer asleep at each GuardianAnchor. No AI, damage or
-- collision. In Studio only, the Workspace attribute KingPufferPreview plays the demo: true loops it,
-- a number from 0 to 8 holds that moment, and nil goes back to sleep.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TAG = "SeaEggGuardian" -- on the GuardianAnchor attachment, which leaves and returns with streaming
local ASLEEP, AWAKE = 7.9, 11 -- body centre above the bed; it lifts off the sand to make room for its spikes
local FORWARD = 2 -- the tail is longer than the nose, so this keeps it off the rocks behind
local ANIMATE_WITHIN = 260 -- studs; farther away it holds still
local HIDE_BEYOND = 520
local LOOP = 8 -- seconds; every wave in the pose repeats within this

local folder = ReplicatedStorage:WaitForChild("SeaEgg")
local Pose = require(folder:WaitForChild("KingPufferPose")) :: any
local template = folder:WaitForChild("KingPuffer") :: Model
local STUDIO = RunService:IsStudio()

type Guardian = { model: Model, pose: (CFrame, number, number, boolean, number) -> (), base: CFrame }
local guardians: { [Attachment]: Guardian } = {}

local function ramp(t: number, from: number, to: number): number
	local v = math.clamp((t - from) / (to - from), 0, 1)
	return v * v * (3 - 2 * v)
end

local function apply(g: Guardian, t: number, alert: number, open: boolean, lunge: number)
	g.pose(g.base + Vector3.yAxis * (ASLEEP + (AWAKE - ASLEEP) * alert), t, alert, open, lunge)
end

local function draw(g: Guardian, now: number)
	local preview = if STUDIO then workspace:GetAttribute("KingPufferPreview") else nil
	if preview == true or type(preview) == "number" then
		local t = if type(preview) == "number" then preview else now % LOOP
		local alert = ramp(t, 1.65, 2.3) - ramp(t, 5.9, 7.35)
		local lunge = ramp(t, 4.2, 4.6) - ramp(t, 4.6, 5.4)
		apply(g, t, alert, t >= 2.05 and t <= 5.2, lunge)
	else
		apply(g, now % LOOP, 0, false, 0)
	end
end

local function add(anchor: Instance)
	if not anchor:IsA("Attachment") or guardians[anchor] then
		return
	end
	local model = template:Clone()
	local g: Guardian = { model = model, pose = Pose.bind(model), base = anchor.WorldCFrame * CFrame.new(0, 0, -FORWARD) }
	draw(g, os.clock()) -- already in place and asleep when it first appears
	guardians[anchor] = g
end

local function remove(anchor: Instance)
	local g = guardians[anchor :: Attachment]
	if g then
		guardians[anchor :: Attachment] = nil
		g.model:Destroy()
	end
end

ContentProvider:PreloadAsync({ template })
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, anchor in CollectionService:GetTagged(TAG) do
	add(anchor)
end

RunService.PreRender:Connect(function()
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame
	for _, g in guardians do
		local offset = g.base.Position - eye.Position
		local away = offset.Magnitude
		local shown = away < HIDE_BEYOND
		if shown ~= (g.model.Parent ~= nil) then
			g.model.Parent = if shown then workspace else nil
		end
		-- Skip it when it is far away or entirely behind the camera.
		if away < ANIMATE_WITHIN and offset:Dot(eye.LookVector) > -30 then
			draw(g, os.clock())
		end
	end
end)
