-- Edit-mode builder for ServerStorage.SeaEggKit: original reef pieces, each one a single reusable
-- solid model. BuildSanctuary clones, scales and colours them. Run this before BuildSanctuary.
local ServerStorage = game:GetService("ServerStorage")

return function()
	local old = ServerStorage:FindFirstChild("SeaEggKit")
	if old then
		old:Destroy()
	end
	local kit = Instance.new("Folder")
	kit.Name = "SeaEggKit"
	local scratch = Instance.new("Folder") -- solid modelling needs its inputs inside the place
	scratch.Name = "SeaEggKitScratch"
	scratch.Parent = ServerStorage

	local function block(size, cframe, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = cframe
		p.Parent = scratch
		return p
	end

	local function rod(a, b, thickness)
		local length = (b - a).Magnitude
		return block(
			Vector3.new(length, thickness, thickness),
			CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
			Enum.PartType.Cylinder
		)
	end

	local function finish(name, solid)
		solid.Name = name
		solid.UsePartColor = true
		solid.Material = Enum.Material.SmoothPlastic
		solid.Anchored = true
		solid.CanCollide = false
		solid.CanTouch = false
		solid.CanQuery = false
		solid.CollisionFidelity = Enum.CollisionFidelity.Box
		solid.CFrame = CFrame.new()
		solid.Parent = kit
	end

	local function join(name, parts)
		-- The result takes the first part's orientation, so start from a small upright block.
		local upright = block(Vector3.new(0.4, 0.4, 0.2), CFrame.new(0, 0.2, 0))
		finish(name, upright:UnionAsync(parts))
	end

	-- Limestone: cutting a block with tilted blocks leaves clean, irregular facets.
	for index, seed in { 11, 27, 43, 58 } do
		local random = Random.new(seed)
		local solid = block(Vector3.new(20, 20, 20), CFrame.new())
		for i = 1, 5 do
			local size = random:NextNumber(17, 20)
			local cutter = block(
				Vector3.new(size, size * 1.1, size),
				CFrame.new(random:NextNumber(-1.5, 1.5), random:NextNumber(-1.5, 1.5), random:NextNumber(-1.5, 1.5))
					* CFrame.Angles(random:NextNumber(-0.9, 0.9), i * 0.63 + random:NextNumber(-0.2, 0.2), random:NextNumber(-0.9, 0.9))
			)
			solid = solid:IntersectAsync({ cutter })
			solid.Parent = scratch
		end
		finish("Rock" .. index, solid)
		task.wait()
	end

	-- Fan coral: flat branching silhouettes.
	for index, seed in { 5, 19 } do
		local random = Random.new(seed)
		local parts = {}
		local function branch(from, angle, length, thickness, depth)
			local to = from + Vector3.new(math.sin(angle) * length, math.cos(angle) * length, random:NextNumber(-0.35, 0.35))
			table.insert(parts, rod(from, to, thickness))
			table.insert(parts, block(Vector3.one * thickness, CFrame.new(to), Enum.PartType.Ball))
			if depth > 0 then
				local spread = random:NextNumber(0.4, 0.6)
				branch(to, angle - spread, length * 0.78, thickness * 0.8, depth - 1)
				branch(to, angle + spread * 0.9, length * 0.72, thickness * 0.8, depth - 1)
			end
		end
		for _, start in if index == 1 then { -0.55, 0.5 } else { -0.8, 0, 0.8 } do
			branch(Vector3.zero, start, 2.6, 0.95, if index == 1 then 3 else 2)
		end
		join("FanCoral" .. index, parts)
		task.wait()
	end

	-- Tube sponge: leaning tubes with hollow mouths.
	do
		local tubes, holes = {}, {}
		for i, spec in { { 0, 0, 6, 1.9 }, { 1.7, 0.5, 4.4, 1.6 }, { -1.6, 0.6, 3.6, 1.5 }, { 0.5, -1.5, 3, 1.4 }, { -0.9, -1.3, 4.8, 1.4 } } do
			local base = Vector3.new(spec[1] * 0.7, 0, spec[2] * 0.7)
			local top = Vector3.new(spec[1] * 1.3, spec[3], spec[2] * 1.3)
			local up = (top - base).Unit
			table.insert(tubes, rod(base, top, spec[4]))
			table.insert(tubes, rod(top - up * 0.5, top, spec[4] * 1.25))
			table.insert(holes, rod(top - up * 1.6, top + up * 0.3, spec[4] * 0.72))
		end
		local first = block(Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0.2, 0))
		finish("TubeSponge", (function()
			local solid = first:UnionAsync(tubes)
			solid.Parent = scratch
			return solid:SubtractAsync(holes)
		end)())
		task.wait()
	end

	-- Ribbon kelp: two or three blades that bend and twist as they rise.
	for index, blades in { { { 0, 0, 0 }, { 1.6, 0.9, 1.4 } }, { { 0, 0, 0 }, { -1.5, 0.8, 2 }, { 1.2, -1, 4 } } } do
		local parts = {}
		for b, blade in blades do
			local at = Vector3.new(blade[1], 0, blade[2])
			local count = 15 - b * 2
			for i = 1, count do
				local t = i / count
				local lean = math.sin(i * 0.62 + blade[3]) * 0.42
				local to = at + Vector3.new(math.sin(lean) * 1.5, math.cos(lean) * 1.5, math.cos(i * 0.5 + blade[3]) * 0.25)
				local width = 1.8 * (1 - 0.75 * t ^ 2) * (0.85 + 0.15 * (i % 2))
				-- Each segment follows the blade and overlaps the last, so the ribbon stays joined.
				local up = (to - at).Unit
				local twist = blade[3] * 0.4 + i * 0.1
				local right = Vector3.new(math.cos(twist), 0, math.sin(twist))
				right = (right - up * right:Dot(up)).Unit
				table.insert(parts, block(Vector3.new(width, 2.1, 0.3), CFrame.fromMatrix((at + to) / 2, right, up)))
				at = to
			end
		end
		join("RibbonKelp" .. index, parts)
		task.wait()
	end

	scratch:Destroy()
	kit.Parent = ServerStorage
	return kit
end
