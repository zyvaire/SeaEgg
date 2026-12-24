-- Edit-mode builder: require(a clone of this module)(). Sculpts the Coral Reef out of Terrain: rolling sand over the
-- old flat dunes, and eroded cliffs grown over the old stacked slabs. The old solid parts stay where they were, inside
-- the terrain and no longer drawn, because guardians find their way with them. Safe to run again.
-- Nothing here is taller than the old sand by more than a few studs inside the swimmable reef.
local reef = workspace.SeaEggCoralReef
local terrain = workspace.Terrain
local V, rgb = Vector3.new, Color3.fromRGB
local noise = math.noise

local CELL = 4
local X0, X1, Z0, Z1, Y0, Y1 = -288, 288, 512, 1008, 40, 176

-- Terrain slots. Sands and rocks change around each nest, so a nest is recognised from far away.
local M = Enum.Material
local SLOTS = {
	pale = { 23, M.Sand, rgb(236, 184, 126) }, gold = { 24, M.Sand, rgb(226, 160, 88) }, damp = { 25, M.Sand, rgb(218, 168, 114) },
	emberSand = { 26, M.Sand, rgb(214, 132, 80) }, moonSand = { 27, M.Sand, rgb(88, 108, 156) },
	rockA = { 28, M.Limestone, rgb(96, 118, 136) }, rockB = { 29, M.Slate, rgb(70, 94, 122) },
	kingA = { 30, M.Limestone, rgb(182, 144, 94) }, kingB = { 31, M.Slate, rgb(152, 118, 92) },
	emberA = { 32, M.Slate, rgb(110, 62, 66) }, emberB = { 33, M.Basalt, rgb(66, 42, 58) },
	moonA = { 34, M.Slate, rgb(70, 76, 142) }, moonB = { 35, M.Limestone, rgb(92, 114, 168) },
	deepA = { 36, M.Slate, rgb(44, 82, 112) }, deepB = { 37, M.Limestone, rgb(62, 104, 130) },
	grass = { 38, M.Grass, rgb(64, 140, 92) }, moonGrass = { 39, M.Grass, rgb(48, 128, 150) }, emberGrass = { 40, M.Grass, rgb(178, 84, 58) },
	stone = { 41, M.Limestone, rgb(178, 152, 112) },
}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function flat(x: number, z: number, cx: number, cz: number): number
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
end

-- Quiet ground: eggs, sleeping guardians. { x, z, radius }
local QUIET = { { -49, 720, 13 }, { -71, 733, 19 }, { 66, 671, 18 }, { 66, 689, 17 }, { 79, 787, 17 }, { 79, 804, 17 } }
local function calm(x: number, z: number): number
	local m = 1
	for _, q in QUIET do
		m = math.min(m, smooth(q[3], q[3] + 16, flat(x, z, q[1], q[2])))
	end
	return m
end

-- How far the new sand lies above the old. Long swells, a few sharper crests, banks against the cliffs.
local function lift(x: number, z: number): number
	local swell = noise(x / 52 + 3.1, z / 74, 1.7) + 0.45 * noise(x / 23, z / 30 + 9, 4.2)
	local crest = 1 - math.abs(noise((x + z * 0.42) / 34, (z - x * 0.3) / 88, 8.8)) * 2.6
	local high = 0.95 + swell * 1.5 + math.max(0, crest) ^ 2 * 0.95
	local bank = smooth(58, 128, math.abs(x)) * (2.4 + 2.6 * noise(x / 30, z / 36, 2.3))
	-- Moon Basin lies in a shallow bowl, open toward the lane.
	local r = flat(x, z, 79, 795)
	local rim = math.exp(-((r - 37) / 7) ^ 2) * 2.6 * smooth(-10, 20, x - 58)
	return 0.42 + calm(x, z) * math.max(0, high + bank + rim) * smooth(526, 548, z)
end

return function()
	for _, s in SLOTS do
		terrain:SetMaterialSlot(s[1], s[2], "", s[3])
	end
	local I = {}
	for name, s in SLOTS do
		I[name] = s[1]
	end
	terrain:FillBlock(CFrame.new((X0 + X1) / 2, (Y0 + Y1) / 2, (Z0 + Z1) / 2), V(X1 - X0, Y1 - Y0, Z1 - Z0), M.Air)

	-- Everything measured on the old parts.
	local ground, rocks = {}, {}
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { reef.Sand, workspace.SeaEggSanctuary.Ground }
	local stones = {}
	for _, model in reef:GetChildren() do
		if string.find(model.Name, "Cliff") or string.find(model.Name, "Ledge") or model.Name == "WestNestWall" or model.Name == "KelpForestHint" then
			for _, p in model:GetChildren() do
				if p.Name == "Limestone" then
					table.insert(stones, p)
				end
			end
		end
	end
	for _, p in reef.Stones:GetChildren() do
		if p.Size.Y > 45 then
			table.insert(stones, p)
		end
	end
	local over = RaycastParams.new()
	over.FilterType = Enum.RaycastFilterType.Include
	over.FilterDescendantsInstances = stones
	local nx, nz, ny = (X1 - X0) / CELL, (Z1 - Z0) / CELL, (Y1 - Y0) / CELL
	for i = 1, nx do
		ground[i], rocks[i] = {}, {}
		for k = 1, nz do
			local x, z = X0 + (i - 0.5) * CELL, Z0 + (k - 0.5) * CELL
			local hit = workspace:Raycast(V(x, 90, z), V(0, -40, 0), ray)
			ground[i][k] = if hit then hit.Position.Y else 60
			local top = workspace:Raycast(V(x, 190, z), V(0, -150, 0), over)
			rocks[i][k] = if top then top.Position.Y else 0
		end
		if i % 24 == 0 then
			task.wait()
		end
	end
	local function rockAt(x: number, z: number): number
		local i, k = math.floor((x - X0) / CELL) + 1, math.floor((z - Z0) / CELL) + 1
		return if rocks[i] and rocks[i][k] then rocks[i][k] else 0
	end

	-- Outer cliffs, past the invisible walls: ridges with terraces that fade into the haze.
	local function ridge(x: number, z: number): number
		local side = math.abs(x)
		local start = 164 + 10 * noise(z / 40, x > 0 and 5 or 15)
		local up = smooth(start, start + 34, side)
		local tall = 46 + 34 * noise(z / 58, x > 0 and 2 or 12) + 16 * noise(x / 24, z / 24, 6)
		local far = smooth(872, 930, z) * smooth(34, 74, side + 14 * noise(z / 30, 21))
		tall = math.max(18, tall)
		return 58 + math.max(up, far * 0.92) * tall
	end

	for ci = 0, nx - 1, 16 do
		local wide = math.min(16, nx - ci)
		local region = Region3.new(V(X0 + ci * CELL, Y0, Z0), V(X0 + (ci + wide) * CELL, Y1, Z1))
		local index, fill = {}, {}
		for a = 1, wide do
			index[a], fill[a] = {}, {}
			local x = X0 + (ci + a - 0.5) * CELL
			local columns = {}
			for k = 1, nz do
				local z = Z0 + (k - 0.5) * CELL
				local base = ground[ci + a][k]
				-- Sinks under the sanctuary's own floor at the gate and past the side walls' far edge.
				local sand = if z < 530 + 3 * noise(x / 11, 3) then 59 else base + lift(x, z)
				local ridges = if math.abs(x) > 148 or z > 866 then ridge(x, z) else 0
				if math.abs(x) > 150 and z < 560 then
					ridges = 58 + (ridges - 58) * smooth(540, 566, z)
				end
				columns[k] = { z, sand, ridges, calm(x, z), flat(x, z, 74, 688), flat(x, z, 86, 804), flat(x, z, -82, 726) }
			end
			for j = 1, ny do
				local y = Y0 + (j - 1) * CELL -- the voxel's floor
				index[a][j], fill[a][j] = {}, {}
				for k = 1, nz do
					local c = columns[k]
					local z = c[1]
					local mid = y + 2
					-- Layers push in and out with height; only outward, so nothing on a ledge loses its footing.
					local push = 3.6 * noise(mid / 5.5, x / 46, z / 46) + 2.6 * noise(x / 11, mid / 9, z / 11)
					local rock = rockAt(x, z)
					if math.abs(push) > 1.2 then
						rock = math.max(rock, rockAt(x + push, z), rockAt(x, z + push), rockAt(x - push * 0.7, z - push * 0.7))
					end
					local cliff = math.max(rock, c[3])
					if c[3] > rock and c[3] > 70 then
						-- Overhangs and hollows in the outer ridges.
						local hollow = noise(x / 19, mid / 12, z / 19) + 0.5 * noise(mid / 6, z / 60, 4)
						if mid > 68 and hollow > 0.3 then
							cliff = math.max(rock, c[3] - (hollow - 0.3) * 90)
						end
					end
					local high = math.max(cliff, c[2])
					-- Terrain is drawn half a voxel above its fill.
					local occupancy = math.clamp((high - CELL / 2 - y) / CELL, 0, 1)
					fill[a][j][k] = occupancy
					local slot = 0
					if occupancy > 0 then
						if cliff > c[2] + 0.8 and high > 60 and y + CELL > c[2] - 2 then
							local band = noise(mid / 6.5, x / 70, z / 70) + 0.35 * noise(x / 13, mid / 8, z / 13)
							local light = band > 0.02
							local edge = 12 * noise(x / 15, mid / 15, z / 15)
							if z > 842 and math.abs(x) < 150 or c[3] > rock then
								slot = if light then I.deepB else I.deepA
								-- The nearest ridges still carry their nest's colour.
								if c[5] + edge < 108 then
									slot = if light then I.emberA else I.deepA
								elseif c[7] + edge < 118 then
									slot = if light then I.kingB else I.deepB
								end
							elseif c[5] + edge < 62 and x > 0 then
								slot = if light then I.emberA else I.emberB
							elseif c[6] + edge < 74 and x > 0 then
								slot = if light then I.moonB else I.moonA
							elseif c[7] + edge < 96 and x < 0 then
								slot = if light then I.kingA else I.kingB
							else
								slot = if light then I.rockA else I.rockB
							end
						else
							local wander = 9 * noise(x / 17, z / 17, 5)
							local tone = noise(x / 34, z / 48, 7) + 0.4 * noise(x / 12, z / 15, 1)
							if c[5] + wander < 40 then
								slot = I.emberSand
							elseif c[6] + wander * 0.5 < 44 then
								slot = I.moonSand
							elseif c[7] + wander < 46 then
								slot = if tone < -0.3 then I.pale else I.gold
							else
								slot = if tone > 0.2 then I.damp elseif tone < -0.24 then I.gold else I.pale
							end
							-- Seagrass in small drifts, bare rock where the sand is thin. Never on a nest or in the middle.
							local side = math.abs(x + 6 * noise(z / 40, 2))
							if c[4] > 0.8 and z > 540 and z < 862 and side > 24 then
								local tuft = noise(x / 15, z / 21, 13) + 0.3 * noise(x / 6, z / 6, 3)
								if tuft > 0.36 then
									slot = if c[5] < 62 then I.emberGrass elseif c[6] < 64 then I.moonGrass else I.grass
								elseif tuft < -0.52 then
									slot = if c[5] < 60 then I.emberA elseif c[6] < 60 then I.moonB else I.stone
								end
							end
						end
					end
					index[a][j][k] = slot
				end
			end
		end
		terrain:WriteVoxelChannels(region, CELL, { SolidMaterialIndex = index, SolidOccupancy = fill })
		task.wait()
	end
	for _, p in stones do
		p.Transparency, p.CastShadow = 1, false
	end
	for _, p in reef.Sand:GetChildren() do
		p.Transparency = 1
	end

	-- Everything loose on the sand moves up with it. Lift09B remembers by how much, for the next run.
	local on = RaycastParams.new()
	on.FilterType = Enum.RaycastFilterType.Include
	on.FilterDescendantsInstances = { terrain }
	local function rise(x: number, z: number): number
		local old = workspace:Raycast(V(x, 90, z), V(0, -40, 0), ray)
		local new = workspace:Raycast(V(x, 90, z), V(0, -40, 0), on)
		return if old and new then math.clamp(new.Position.Y - old.Position.Y, 0, 9) else 0
	end
	local moved = 0
	local function raise(p: Instance, by: number)
		local before = (p:GetAttribute("Lift09B") or 0) :: number
		if p:IsA("BasePart") then
			p.CFrame += V(0, by - before, 0)
		else
			(p :: Attachment).WorldPosition += V(0, by - before, 0)
		end
		p:SetAttribute("Lift09B", by)
		moved += 1
	end
	local function raiseModel(m: Instance)
		-- Kelp keeps its three sections together; coral follows the slope piece by piece.
		local foot = m:FindFirstChild("Section1") :: BasePart?
		local whole = foot and rise(foot.Position.X, foot.Position.Z)
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				raise(p, whole or rise(p.Position.X, p.Position.Z))
			end
		end
	end
	for _, m in reef.Gardens:GetChildren() do
		raiseModel(m)
	end
	for _, m in reef.BrokenArch:GetChildren() do
		if m:IsA("Model") then
			raiseModel(m)
		end
	end
	for _, folder in { reef.ShellsAndStars, reef.Vents } do
		for _, p in folder:GetChildren() do
			raise(p, rise(p.Position.X, p.Position.Z))
		end
	end
	for _, m in reef.KelpForestHint:GetChildren() do
		if m.Name == "Kelp" then
			raiseModel(m)
		end
	end
	for _, name in { "EmberGarden", "MoonBasin" } do
		for _, p in reef[name].Dressing:GetChildren() do
			if p.Name ~= "GuardianBed" and p.Name ~= "EggSand" then
				raise(p, rise(p.Position.X, p.Position.Z))
			end
		end
		for _, a in reef[name].Origin:GetChildren() do
			if string.match(a.Name, "^Garden%d") then
				raise(a, rise(a.WorldPosition.X, a.WorldPosition.Z))
			end
		end
	end
	return ("%d stones covered, %d pieces moved"):format(#stones, moved)
end
