--!strict
-- Cosmetic only, on this client. Draws each guardian where the server says it is, in the pose its state
-- calls for. No AI, damage or collision. It follows the server's persistent Body part (tag
-- SeaEggGuardianBody), never the nest, so a nest streaming out cannot remove a guardian mid-chase.
-- In Studio only, the Workspace attribute KingPufferPreview plays the demo on a sleeping guardian: true
-- loops it, a number from 0 to 8 holds that moment, and nil goes back to sleep.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TAG = "SeaEggGuardianBody"
local PREVIEW_RISE = 3.1
local ANIMATE_WITHIN = 260 -- studs; farther away it holds its pose
local HIDE_BEYOND = 520
local LOOP = 8 -- seconds; every wave in the pose repeats within this
local FOLLOW = 18 -- how quickly the drawing catches up with the server, per second
local DRAW_BACK = 4 -- studs it pulls back before a lunge
local SNAP = 60 -- studs; farther than this it jumps

-- How awake each state looks, and how fast it gets there. Eyes switch open at 0.22.
local LOOKS: { [string]: { alert: number, rate: number, open: boolean } } = {
	Sleeping = { alert = 0, rate = 1.5, open = false },
	Waking = { alert = 0.3, rate = 6, open = false },
	Angry = { alert = 1, rate = 1.6, open = true },
	Chasing = { alert = 1, rate = 4, open = false },
	Lunging = { alert = 1, rate = 6, open = true },
	Recovering = { alert = 0.75, rate = 1.5, open = false },
	Returning = { alert = 0.4, rate = 0.8, open = false },
}

local folder = ReplicatedStorage:WaitForChild("SeaEgg")
local Pose = require(folder:WaitForChild("KingPufferPose")) :: any
local Config = require(folder:WaitForChild("EggConfig"))
local template = folder:WaitForChild("KingPuffer") :: Model
local ReefPose = require(folder:WaitForChild("ReefGuardianPose")) :: any
-- The supplied rigs, when the reef installer has run. Waiting here keeps a slow join from showing the wrong guardian.
local rigs: { [string]: Model } = {}
if folder:GetAttribute("CoralReef09Ready") then
	for _, name in { "EmberLion", "MoonManta" } do
		rigs[name] = folder:WaitForChild(name) :: Model
	end
end
local STUDIO = RunService:IsStudio()
local windups: { [string]: number } = {} -- by the guardian's name
for _, nest in Config.Nests do
	windups[nest.guardian.name] = nest.guardian.LungeWindup
end

type Guardian = {
	model: Model,
	pose: (CFrame, number, number, boolean, number) -> (),
	shown: CFrame,
	alert: number,
	lunge: number,
}
local guardians: { [BasePart]: Guardian } = {}

local function ramp(t: number, from: number, to: number): number
	local v = math.clamp((t - from) / (to - from), 0, 1)
	return v * v * (3 - 2 * v)
end

local function approach(from: number, to: number, most: number): number
	return from + math.clamp(to - from, -most, most)
end

local function draw(g: Guardian, body: BasePart, dt: number)
	local now = os.clock()
	local state = body:GetAttribute("State") :: string
	local preview = if STUDIO and state == "Sleeping" then workspace:GetAttribute("KingPufferPreview") else nil
	if preview == true or type(preview) == "number" then
		local t = if type(preview) == "number" then preview else now % LOOP
		local alert = ramp(t, 1.65, 2.3) - ramp(t, 5.9, 7.35)
		local lunge = ramp(t, 4.2, 4.6) - ramp(t, 4.6, 5.4)
		g.pose(body.CFrame + Vector3.yAxis * (PREVIEW_RISE * alert), t, alert, t >= 2.05 and t <= 5.2, lunge)
		return
	end
	local look = LOOKS[state] or LOOKS.Sleeping
	g.alert = approach(g.alert, look.alert, look.rate * dt)
	local at = g.shown
	local lungeTo = 0
	if state == "Lunging" then
		local age = workspace:GetServerTimeNow() - (body:GetAttribute("StateAt") :: number)
		local windup = windups[body:GetAttribute("GuardianName") :: string] or 0.6
		if age < windup then
			-- The warning: it draws back like a spring and shudders, harder and harder.
			local ready = math.clamp(age / windup, 0, 1)
			local shake = 0.5 * ready
			at *= CFrame.new(math.sin(now * 61) * shake, math.sin(now * 47) * shake, DRAW_BACK * ramp(ready, 0, 0.8))
		else
			lungeTo = 0.45
		end
	end
	g.lunge = approach(g.lunge, lungeTo, 3 * dt)
	g.pose(at, now % LOOP, g.alert, look.open, g.lunge)
end

local function add(body: Instance)
	if not body:IsA("BasePart") or guardians[body] then
		return
	end
	local name = if body.Parent then body.Parent.Name else ""
	local rig = rigs[name]
	local model = (rig or template):Clone()
	local pose = if rig then ReefPose.bind(model) else Pose.bind(model)
	local g: Guardian = { model = model, pose = pose, shown = body.CFrame, alert = 0, lunge = 0 }
	g.alert = (LOOKS[body:GetAttribute("State") :: string] or LOOKS.Sleeping).alert -- right for late joiners
	draw(g, body, 0)
	guardians[body] = g
end

local function remove(body: Instance)
	local g = guardians[body :: BasePart]
	if g then
		guardians[body :: BasePart] = nil
		g.model:Destroy()
	end
end

ContentProvider:PreloadAsync({ template, rigs.EmberLion, rigs.MoonManta })
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, body in CollectionService:GetTagged(TAG) do
	add(body)
end

RunService.PreRender:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame
	for body, g in guardians do
		local target = body.CFrame
		g.shown = if (target.Position - g.shown.Position).Magnitude > SNAP then target else g.shown:Lerp(target, 1 - math.exp(-FOLLOW * dt))
		local offset = g.shown.Position - eye.Position
		local away = offset.Magnitude
		local shown = away < HIDE_BEYOND
		if shown ~= (g.model.Parent ~= nil) then
			g.model.Parent = if shown then workspace else nil
		end
		-- A moving guardian is always placed. A sleeping one is skipped when far away or behind the camera.
		if shown and (body:GetAttribute("State") ~= "Sleeping" or g.alert > 0 or (away < ANIMATE_WITHIN and offset:Dot(eye.LookVector) > -30)) then
			draw(g, body, dt)
		end
	end
end)
