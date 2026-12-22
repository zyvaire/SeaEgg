-- Edit-mode builder for ServerStorage.SeaEggCoralKit: extra pieces for the Coral Reef biome, each one a
-- single reusable solid model. BuildCoralReef also uses SeaEggKit, which this never changes.
-- Pieces ending in Far have the same outline in fewer triangles; ReefDetail shows them at a distance.
local ServerStorage = game:GetService("ServerStorage")

return function()
	local kit = Instance.new("Folder")
	kit.Name = "SeaEggCoralKit"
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
		return block(Vector3.new((b - a).Magnitude, wide, wide), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
			if coarse then Enum.PartType.Block else Enum.PartType.Cylinder)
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
		solid.RenderFidelity = Enum.RenderFidelity.Automatic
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

	-- Sand rise: the top slice of a ball. ReefAmbience knows this profile, so keep 10 and 3 in step with it.
	local dune = finish("Dune", block(Vector3.new(16, 3, 16), CFrame.new(0, 8.5, 0)):IntersectAsync({ ball(Vector3.zero, 20) }))
	dune.SmoothingAngle = 60
	dune.CollisionFidelity = Enum.CollisionFidelity.Hull

	-- Kit stones with a close-fitting solid shape, for rocks that divers and cameras can touch.
	for _, name in { "Boulder1", "Boulder2", "Boulder3", "Slab1", "Slab2", "Spire1", "Spire2" } do
		local solid = ServerStorage.SeaEggKit[name]:Clone()
		solid.CollisionFidelity = Enum.CollisionFidelity.Hull
		solid.Parent = kit
	end

	-- Brain coral: a grooved dome round a slightly smaller core.
	do
		local grooves = {}
		for i = 0, 5 do
			local turn = CFrame.Angles(0, i * math.pi / 6 + math.sin(i * 2) * 0.12, 0)
			table.insert(grooves, block(Vector3.new(0.34, 9, 9), turn * CFrame.Angles(0, 0, math.cos(i * 3) * 0.22)))
		end
		local shell = ball(Vector3.zero, 8):SubtractAsync(grooves)
		shell.Parent = scratch
		local solid = block(Vector3.new(9, 4.6, 9), CFrame.new(0, 1.9, 0)):IntersectAsync({ union({ shell, ball(Vector3.zero, 7.35) }) })
		finish("BrainCoral", solid).SmoothingAngle = 40
		local simple = block(Vector3.one * 8, CFrame.new())
		for _, turn in { CFrame.Angles(math.pi / 4, 0, 0), CFrame.Angles(0, math.pi / 4, 0), CFrame.Angles(0, 0, math.pi / 4) } do
			simple = simple:IntersectAsync({ block(Vector3.one * 8, turn) })
			simple.Parent = scratch
		end
		finish("BrainCoralFar", block(Vector3.new(9, 4.6, 9), CFrame.new(0, 1.9, 0)):IntersectAsync({ simple })).SmoothingAngle = 60
	end

	for _, suffix in { "", "Far" } do
		coarse = suffix == "Far"
		-- Pillar coral: a crowd of blunt fingers, tallest off-centre.
		local fingers = {}
		for i, s in { { 0, 0, 9, 2 }, { 1.9, 0.6, 7, 1.8 }, { -1.7, 0.9, 6.2, 1.8 }, { 0.6, -1.9, 5.2, 1.7 }, { -1.5, -1.4, 7.6, 1.6 }, { 2.7, -1.5, 3.8, 1.5 }, { -3.1, -0.2, 3.4, 1.5 }, { 0.4, 2.4, 4, 1.6 } } do
			local foot = Vector3.new(s[1] * 0.75, 0, s[2] * 0.75)
			local top = Vector3.new(s[1] * 1.2, s[3], s[2] * 1.2)
			local up = (top - foot).Unit
			table.insert(fingers, rod(foot, top, s[4]))
			table.insert(fingers, rod(top - up * 0.2, top + up * 0.55, s[4] * 0.68))
		end
		finish("PillarCoral" .. suffix, union(fingers))

		-- Tree coral: thick limbs that fork twice and spread wide.
		local limbs, random = {}, Random.new(18)
		local function grow(from, direction, length, thickness, depth)
			local to = from + direction * length
			table.insert(limbs, rod(from - direction * thickness * 0.3, to + direction * thickness * 0.3, thickness))
			if depth == 0 then
				return
			end
			local axis = CFrame.Angles(0, random:NextNumber(0, 6.28), 0).LookVector
			for _, side in { -1, 1 } do
				local turned = CFrame.fromAxisAngle(axis, side * random:NextNumber(0.4, 0.62)):VectorToWorldSpace(direction)
				grow(to, (turned + Vector3.yAxis * 0.16).Unit, length * random:NextNumber(0.72, 0.86), thickness * 0.78, depth - 1)
			end
		end
		for i = 0, 2 do
			local a = i * 2.1 + 0.4
			grow(Vector3.zero, Vector3.new(math.cos(a) * 0.6, 1, math.sin(a) * 0.6).Unit, 3.4, 1.5, 2)
		end
		finish("TreeCoral" .. suffix, union(limbs))
	end
	coarse = false

	-- Seashells, lying on the sand: a ribbed scallop and a stepped spiral.
	do
		local ribs = { block(Vector3.new(0.9, 0.3, 0.5), CFrame.new(0, 0.15, 0.1)) }
		for i = -3, 3 do
			local a = i * 0.27
			local long = 2.1 - math.abs(i) * 0.14
			table.insert(ribs, rod(Vector3.new(0, 0.12, 0), Vector3.new(math.sin(a) * long, 0.3, -math.cos(a) * long), 0.5))
		end
		finish("Scallop", union(ribs))
		local turns = {}
		for i = 0, 4 do
			local r = 1.3 * 0.72 ^ i
			local z = -i * 0.5 + i * i * 0.02
			table.insert(turns, rod(Vector3.new(0, 0.62, z), Vector3.new(0.05 * i, 0.62, z - 0.62), r))
		end
		finish("Spiral", union(turns, Vector3.new(0, 0.62, 0)))
	end

	scratch:Destroy()
	local old = ServerStorage:FindFirstChild("SeaEggCoralKit")
	if old then
		old:Destroy()
	end
	kit.Parent = ServerStorage
	return kit
end
