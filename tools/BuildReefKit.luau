-- Edit-mode builder for ServerStorage.SeaEggKit: original reef pieces, each one a single reusable
-- solid model. BuildSanctuary clones, scales and colours them. Run this before BuildSanctuary.
-- Pieces ending in Far have the same outline in far fewer triangles; ReefDetail shows them at a distance.
-- Kelp blades come in three sections with a Joint attribute so ReefAmbience can sway them.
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

	local coarse = false -- while true, round rods become plain bars
	local function rod(a, b, thickness)
		local wide = if coarse then thickness * 0.88 else thickness
		return block(
			Vector3.new((b - a).Magnitude, wide, wide),
			CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
			if coarse then Enum.PartType.Block else Enum.PartType.Cylinder
		)
	end

	local function ball(at, diameter)
		return block(Vector3.one * diameter, CFrame.new(at), Enum.PartType.Ball)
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
		solid.RenderFidelity = Enum.RenderFidelity.Automatic -- simpler shapes at a distance
		solid.CFrame = CFrame.new()
		solid.Parent = kit
		task.wait()
		return solid
	end

	-- The result takes the first part's orientation, so start from a small upright block.
	local function union(parts, seedAt)
		local solid = block(Vector3.new(0.4, 0.4, 0.2), CFrame.new(seedAt or Vector3.new(0, 0.2, 0))):UnionAsync(parts)
		solid.Parent = scratch
		return solid
	end

	-- Limestone: cutting a block with tilted blocks leaves clean, irregular facets.
	local function cutRock(seed, size, cuts, tilt, tight)
		local random = Random.new(seed)
		local solid = block(size, CFrame.new())
		for i = 1, cuts do
			local s = random:NextNumber(tight, tight + 0.14)
			solid = solid:IntersectAsync({ block(
				size * s,
				CFrame.new(size * Vector3.new(random:NextNumber(-0.07, 0.07), random:NextNumber(-0.07, 0.07), random:NextNumber(-0.07, 0.07)))
					* CFrame.Angles(random:NextNumber(-tilt, tilt), i * 0.63 + random:NextNumber(-0.2, 0.2), random:NextNumber(-tilt, tilt))
			) })
			solid.Parent = scratch
		end
		return solid
	end
	for i, seed in { 11, 27, 43 } do
		finish("Boulder" .. i, cutRock(seed, Vector3.new(20, 20, 20), 8, 1.1, 0.8))
	end
	for i, seed in { 8, 21 } do
		finish("Slab" .. i, cutRock(seed, Vector3.new(24, 8, 24), 4, 0.1, 0.88))
	end

	-- Spires: leaning planes cut a tall block to an uneven point.
	for i, seed in { 14, 33 } do
		local random = Random.new(seed)
		local solid = block(Vector3.new(16, 40, 16), CFrame.new())
		for k = 1, 6 do
			local lean = random:NextNumber(0.17, 0.33)
			solid = solid:IntersectAsync({ block(Vector3.new(26, 70, 26),
				CFrame.Angles(0, k * math.pi / 3 + random:NextNumber(-0.3, 0.3), 0) * CFrame.new(-6.4 + random:NextNumber(-1, 1), 0, 0) * CFrame.Angles(0, 0, lean)) })
			solid.Parent = scratch
		end
		solid = solid:IntersectAsync({ block(Vector3.new(44, 40, 44), CFrame.new(1, -2.5, 0) * CFrame.Angles(0.5, 0.4, -0.45)) })
		finish("Spire" .. i, solid)
	end

	-- Fan coral: flat branching silhouettes. Staghorn: the same idea grown in every direction.
	local function grow(parts, random, from, direction, length, thickness, depth, flat)
		local to = from + direction * length
		-- Rods overlap at the joints. Spheres there look the same but cost ten times the triangles.
		table.insert(parts, rod(from - direction * thickness * 0.3, to + direction * thickness * 0.3, thickness))
		if depth == 0 then
			return
		end
		for _, side in { -1, 1 } do
			local spread = side * random:NextNumber(0.38, 0.6)
			local axis = if flat then Vector3.zAxis else CFrame.Angles(0, random:NextNumber(0, 6.28), 0).LookVector
			local turned = CFrame.fromAxisAngle(axis, spread):VectorToWorldSpace(direction)
			turned = (turned + Vector3.yAxis * 0.12).Unit
			grow(parts, random, to, turned, length * random:NextNumber(0.7, 0.8), thickness * 0.82, depth - 1, flat)
		end
	end
	for _, suffix in { "", "Far" } do
	coarse = suffix == "Far"
	for index, starts in { { -0.5, 0.45 }, { -0.75, 0, 0.8 } } do
		local parts, random = {}, Random.new(index * 7)
		for _, angle in starts do
			grow(parts, random, Vector3.zero, Vector3.new(math.sin(angle), math.cos(angle), 0), 2.6, 1.05, if index == 1 then 3 else 2, true)
		end
		finish("FanCoral" .. index .. suffix, union(parts))
	end
	do
		local parts, random = {}, Random.new(4)
		for i = 0, 4 do
			local a = i * 1.257
			grow(parts, random, Vector3.zero, Vector3.new(math.cos(a) * 0.65, 1, math.sin(a) * 0.65).Unit, 2.4, 1, 1, false)
		end
		finish("Staghorn" .. suffix, union(parts))
	end

	-- Plate coral: tilted shelves on a short stem.
	do
		local parts = { rod(Vector3.zero, Vector3.new(0, 4.6, 0), 1.3) }
		for i, spec in { { 0.5, 1.7, 0.3, 6.4 }, { -0.8, 3, -0.5, 5 }, { 0.4, 4.3, 0.2, 3.6 } } do
			local at = CFrame.new(spec[1], spec[2], spec[3]) * CFrame.Angles(0.14 * (-1) ^ i, i, 0.12) * CFrame.Angles(0, 0, math.pi / 2)
			if coarse then
				-- Two crossed squares make an eight-sided shelf.
				local flat = Vector3.new(0.45, spec[4] * 0.8, spec[4] * 0.8)
				table.insert(parts, block(flat, at))
				table.insert(parts, block(flat, at * CFrame.Angles(math.pi / 4, 0, 0)))
				continue
			end
			table.insert(parts, block(Vector3.new(0.45, spec[4], spec[4]), at, Enum.PartType.Cylinder))
			table.insert(parts, block(Vector3.new(0.5, spec[4] * 0.62, spec[4] * 0.62), at * CFrame.new(-0.3, 0, 0), Enum.PartType.Cylinder))
		end
		finish("PlateCoral" .. suffix, union(parts))
	end

	-- Tube sponge: leaning tubes with hollow mouths.
	do
		local tubes, holes = {}, {}
		for _, spec in { { 0, 0, 6, 1.9 }, { 1.7, 0.5, 4.4, 1.6 }, { -1.6, 0.6, 3.6, 1.5 }, { 0.5, -1.5, 3, 1.4 }, { -0.9, -1.3, 4.8, 1.4 } } do
			local base = Vector3.new(spec[1] * 0.7, 0, spec[2] * 0.7)
			local top = Vector3.new(spec[1] * 1.3, spec[3], spec[2] * 1.3)
			local up = (top - base).Unit
			table.insert(tubes, rod(base, top, spec[4]))
			table.insert(tubes, rod(top - up * 0.5, top, spec[4] * 1.25))
			table.insert(holes, rod(top - up * 1.6, top + up * 0.3, spec[4] * 0.72))
		end
		finish("TubeSponge" .. suffix, if coarse then union(tubes) else union(tubes):SubtractAsync(holes))
	end
	end
	coarse = false

	-- A blade is a chain of short segments that follow a curve and overlap.
	local function ribbon(parts, at, phase, count, step, width, first, total, curl)
		for i = first, first + count - 1 do
			local t = i / total
			local lean = math.sin(i * 0.55 + phase) * curl
			local to = at + Vector3.new(math.sin(lean) * step, math.cos(lean) * step, math.cos(i * 0.5 + phase) * step * 0.16)
			local up = (to - at).Unit
			local twist = phase * 0.4 + i * 0.09
			local right = Vector3.new(math.cos(twist), 0, math.sin(twist))
			right = (right - up * right:Dot(up)).Unit
			local wide = width * (1 - 0.8 * t ^ 2.2)
			table.insert(parts, block(Vector3.new(wide, step * 1.4, 0.26), CFrame.fromMatrix((at + to) / 2, right, up)))
			at = to
		end
		return at
	end
	for name, spec in { KelpA = { 0.2, 2.5, 0.42 }, KelpB = { 1.9, 2.1, 0.5 }, KelpC = { 3.7, 2.8, 0.36 } } do
		local at = Vector3.zero
		for section = 1, 3 do
			local parts, joint = {}, at
			at = ribbon(parts, at, spec[1], 6, 1.35, spec[2], (section - 1) * 6 + 1, 18, spec[3])
			local solid = union(parts, joint)
			local centre = solid.Position
			finish(name .. section, solid)
			solid:SetAttribute("Centre", centre)
			solid:SetAttribute("Joint", joint - centre)
		end
	end
	for _, suffix in { "", "Far" } do
		local parts = {}
		local joints = if suffix == "Far" then 2 else 4
		for i = 0, 8 do
			local a = i * 2.4
			local r = 0.35 * math.sqrt(i)
			ribbon(parts, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), a, joints, (0.8 + i % 3 * 0.18) * 4 / joints, 0.55, 1, joints, 0.5)
		end
		finish("SeaGrass" .. suffix, union(parts))
	end

	-- Fish face -Z. They are stretched to shape when placed.
	do
		local function wedgeTail(size, at)
			return block(size, at, Enum.PartType.Wedge)
		end
		finish("ReefFish", union({
			ball(Vector3.zero, 3),
			wedgeTail(Vector3.new(0.3, 1.5, 1.5), CFrame.new(0, 0.55, 2.1) * CFrame.Angles(math.pi, math.pi, 0)),
			wedgeTail(Vector3.new(0.3, 1.5, 1.5), CFrame.new(0, -0.55, 2.1) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0)),
			wedgeTail(Vector3.new(0.3, 1, 1.8), CFrame.new(0, 1.6, 0.3)),
		}, Vector3.zero))
	end

	for _, suffix in { "", "Far" } do
		coarse = suffix == "Far"
		local arms = {}
		for i = 0, 4 do
			local a = CFrame.Angles(0, i * math.pi * 0.4, 0)
			table.insert(arms, rod(Vector3.new(0, 0.2, 0), a:VectorToWorldSpace(Vector3.new(0, 0.1, -1.5)), 0.62))
			if coarse then
				continue
			end
			table.insert(arms, ball(a:VectorToWorldSpace(Vector3.new(0, 0.1, -1.5)), 0.62))
		end
		finish("Starfish" .. suffix, union(arms))
	end
	coarse = false

	-- A rounded gem stands in for distant smooth ellipsoids.
	do
		local solid = block(Vector3.one * 4, CFrame.new())
		for _, turn in { CFrame.Angles(math.pi / 4, 0, 0), CFrame.Angles(0, math.pi / 4, 0), CFrame.Angles(0, 0, math.pi / 4) } do
			solid = solid:IntersectAsync({ block(Vector3.one * 4, turn) })
			solid.Parent = scratch
		end
		solid.SmoothingAngle = 60
		finish("OrbFar", solid)
	end
	-- A lighter smooth ball for the middle distance, where the gem's flat sides would still show.
	finish("OrbMid", block(Vector3.one * 6, CFrame.new()):IntersectAsync({ ball(Vector3.zero, 4) })).SmoothingAngle = 60

	-- Rails and braces of one 8-stud fence module, without its post.
	do
		local bars = {}
		for _, y in { 0.75, 3.05 } do
			table.insert(bars, block(Vector3.new(8, 0.32, 0.32), CFrame.new(0, y, 0)))
		end
		for _, side in { -1, 1 } do
			table.insert(bars, block(Vector3.new(7.6, 0.28, 0.2), CFrame.new(0, 1.9, side * 0.1) * CFrame.Angles(0, 0, side * 0.29)))
		end
		finish("FenceRailsFar", union(bars, Vector3.new(0, 1.9, 0)))
	end

	scratch:Destroy()
	kit.Parent = ServerStorage
	return kit
end
