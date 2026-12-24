--!strict
-- The shorter Abyssal build-up (Tasks/07C) for everyone who is not the owner: a small black hole over the egg
-- that falls in on itself at 2.45 s. HatchView moves the shell and creature and HatchSpectacle draws the burst.
-- It also stands in for the Supernova if that cannot start. It never touches the camera.
local UserInputService = game:GetService("UserInputService")
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))

local HatchCollapse = { Lead = 2.45 }

local rgb = Color3.fromRGB
local VIOLET, PINK, TEAL, PEARL = rgb(140, 40, 255), rgb(255, 48, 180), rgb(0, 206, 214), rgb(255, 226, 255)
local MIX = { VIOLET, PINK, TEAL }
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local TAU = 2 * math.pi
local sin, cos = math.sin, math.cos

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How high the hole hangs over the sand; the creature comes out of it.
function HatchCollapse.height(scale: number): number
	return 5.4 * scale ^ 0.85
end

function HatchCollapse.new(parent: Instance, hatch: { at: CFrame, owner: number }, scale: number): (t: number) -> ()
	local lite = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local unit = scale ^ 0.85
	local ground = hatch.at.Position
	local root = HatchLines.part(parent, "HatchCollapse", Enum.PartType.Block, Color3.new())
	root.Size = Vector3.one * 0.1
	root.CFrame = CFrame.new(ground)
	local painter = HatchLines.new(root)
	local stain = HatchLines.part(root, "Stain", Enum.PartType.Cylinder, rgb(26, 8, 66))
	local dusk = HatchLines.part(root, "Dusk", Enum.PartType.Cylinder, rgb(20, 4, 56))
	local hole = HatchLines.part(root, "Hole", Enum.PartType.Ball, Color3.new())
	local random = Random.new(11)
	local jags: { { number } } = {}
	for i = 1, if lite then 6 else 9 do
		jags[i] = {}
		for j = 1, 4 do
			jags[i][j] = random:NextNumber(-0.7, 0.7)
		end
	end
	local streaks = {}
	for i = 1, if lite then 14 else 26 do
		streaks[i] = { r = 1.25 + 1.2 * i / (if lite then 14 else 26), phase = random:NextNumber(0, TAU), span = random:NextNumber(1, 1.9), colour = if i % 4 == 0 then PEARL else MIX[1 + i % 2] }
	end

	return function(t: number)
		if t >= HatchCollapse.Lead + 0.5 then
			if root.Parent then
				root:Destroy()
			end
			return
		end
		local grow = smooth((t - 0.36) / 0.5)
		local fall = smooth((t - 1.96) / 0.42)
		local size = grow * (1 - fall)
		local after = smooth((t - HatchCollapse.Lead) / 0.4)
		local centre = Y * (1.8 * unit + (HatchCollapse.height(scale) - 1.8 * unit) * grow)
		local radius = 1.75 * unit * size * (1 + 0.04 * sin(t * 9))
		local view = workspace.CurrentCamera.CFrame.Position - ground - centre
		local dir = view.Unit
		local right = dir:Cross(Y)
		right = -(if right.Magnitude > 0.05 then right.Unit else X)
		local up = dir:Cross(right).Unit
		up = if up.Y < 0 then -up else up
		painter.begin()
		HatchLines.disc(stain, ground + Y * 0.05, Y, (2 + 5.5 * grow) * unit, 0.7 * smooth(t / 0.4) * (1 - after))
		HatchLines.disc(dusk, ground + centre - dir * 3 * unit, dir, radius * 3.1, 0.62 * size)
		for i, jag in jags do
			local angle = i * TAU / #jags
			local way, across = X * cos(angle) + Z * sin(angle), Z * cos(angle) - X * sin(angle)
			local last = Y * 0.14
			for j, bend in jag do
				local reach = math.clamp(smooth(t / 1) * 4 - j + 1, 0, 1)
				local p = Y * 0.14 + (way * j * 1.75 + across * bend) * unit
				painter.line(last, last:Lerp(p, reach), 0.24 * unit * (1.2 - j * 0.2), 0.2 * unit * (1.1 - j * 0.2), if j == 1 then PEARL else MIX[1 + i % 3], (1 - after) * math.min(1, reach * 3))
				last = p
			end
		end
		local lean = 0.36 + 0.12 * sin(t * 3)
		local u = right * cos(lean) + up * sin(lean)
		local v = (dir * 0.93 - (up * cos(lean) - right * sin(lean)) * 0.37).Unit
		local spin = t * 4.6 + fall * 5
		if size > 0.01 then
			for _, streak in streaks do
				painter.arc(centre, u, v, radius * streak.r, streak.phase + spin * 2 / streak.r ^ 1.5, streak.span, 0.05 * unit, 0.2 * unit * (0.4 + 0.6 * size), streak.colour, 0.3 + 0.7 * size)
			end
			local outline = radius / math.sqrt(math.max(0.2, 1 - (radius / view.Magnitude) ^ 2))
			painter.ring(centre, right, up, outline * 1.05, 0, 0, radius * 0.17, VIOLET, 1)
			painter.ring(centre, right, up, outline * 1.02, 0, 0, radius * 0.07, PEARL, 1)
			for i = 1, if lite then 10 else 20 do -- light falling in
				local x = (t * (0.85 + 0.07 * (i % 7)) + i * 0.618) % 1
				local angle = 2.4 * i + x * 2
				local way = right * cos(angle) + up * sin(angle) * 0.8
				local r = radius * 1.2 + (1 - x) ^ 1.5 * 7 * unit
				painter.line(centre + way * r, centre + way * (r + 0.9 * unit), 0.02, 0.2 * unit, MIX[1 + i % 3], size * sin(x * math.pi))
			end
			local roll = math.floor(t * 16)
			for i = 1, if lite then 2 else 4 do -- arcs from the sand
				local pick = Random.new(roll * 31 + i)
				local angle = i * TAU / 4 + 0.6
				local from = (X * cos(angle) + Z * sin(angle)) * 4 * unit
				local last = from
				for j = 1, 5 do
					local p = from:Lerp(centre, j / 5 * 0.8) + pick:NextUnitVector() * 0.6 * unit * (1 - j / 6)
					painter.line(last, p, 0.17 * unit, 0.15 * unit, if i % 2 == 0 then PEARL else TEAL, size)
					last = p
				end
			end
		end
		painter.finish()
		hole.Transparency = if radius > 0.05 then 0 else 1
		hole.Size = Vector3.one * math.max(0.05, radius * 2)
		hole.Position = ground + centre
	end
end

return HatchCollapse
