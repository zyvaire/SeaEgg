--!strict
-- The stars round a Veilwing egg, wherever one is: in its nest, in someone's hands or on the sand. Four small crystals go
-- round it, each at its own height and pace, and a thread of light joins two of them now and then, like a constellation being
-- drawn. They are part of the egg (tools/PlaceVeilwing.luau); this only moves them, on each player's own screen.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local VeilEgg = {}
local NEAR = 160 -- studs from the camera; beyond it they rest
local TALL = 3.377 -- of the supplied shell

type Crystal = { top: Attachment, middle: Attachment, foot: Attachment }
type Egg = { shell: BasePart, crystals: { Crystal }, threads: { Beam }, turn: number }
local eggs: { [Instance]: Egg } = {}

local function add(shell: Instance)
	if eggs[shell] or not shell:IsA("BasePart") then
		return
	end
	local egg: Egg = { shell = shell, crystals = {}, threads = {}, turn = math.random() * 50 }
	for i = 1, 4 do
		local top, middle, foot = shell:WaitForChild("Top" .. i, 5), shell:WaitForChild("Middle" .. i, 5), shell:WaitForChild("Foot" .. i, 5)
		local thread = shell:WaitForChild("Thread" .. i, 5)
		if not (top and middle and foot and thread) then
			return
		end
		egg.crystals[i] = { top = top :: Attachment, middle = middle :: Attachment, foot = foot :: Attachment }
		egg.threads[i] = thread :: Beam
	end
	if shell:IsDescendantOf(game) then
		eggs[shell] = egg
	end
end

function VeilEgg.start()
	CollectionService:GetInstanceAddedSignal("VeilwingShell"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("VeilwingShell"):Connect(function(shell)
		eggs[shell] = nil
	end)
	for _, shell in CollectionService:GetTagged("VeilwingShell") do
		task.spawn(add, shell)
	end
	RunService.PreRender:Connect(function()
		if not next(eggs) then
			return
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local calm = GuiService.ReducedMotionEnabled
		for _, egg in eggs do
			if (egg.shell.Position - eye).Magnitude > NEAR then
				continue
			end
			local t = if calm then 0 else os.clock() + egg.turn
			local size = egg.shell.Size.Y / TALL
			for i, crystal in egg.crystals do
				local a = i * 1.71 + t * (0.42 + 0.09 * i) * (if i % 2 == 0 then -1 else 1)
				local far = 1.62 + 0.12 * math.sin(t * 0.7 + i * 2)
				local at = Vector3.new(math.cos(a) * far, 0.28 * (i - 2.5) + 0.32 * math.sin(a + i), math.sin(a) * far) * size
				local lean = Vector3.new(0.05 * math.sin(t + i), 0.2, 0.05 * math.cos(t * 1.3 + i)) * size
				crystal.middle.Position, crystal.top.Position, crystal.foot.Position = at, at + lean, at - lean
			end
			for i, thread in egg.threads do -- each one is drawn, holds a moment and fades
				local width = 0.045 * size * math.clamp(2.2 * math.sin(t * 0.55 + i * 1.7) - 1.1, 0, 1)
				thread.Width0, thread.Width1 = width, width
			end
		end
	end)
end

return VeilEgg
