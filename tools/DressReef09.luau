-- Edit-mode builder, run after InstallReef09: require(a clone of this module)(). Turns the two clearings into nests: beds, egg cups, rock pockets and
-- planting from the existing reef kits. Safe to run again: it replaces only its own Dressing folders.
-- Existing coral and kelp that stood inside a guardian's space is moved once, never removed.
local ServerStorage = game:GetService("ServerStorage")
local kit, coral = ServerStorage.SeaEggKit, ServerStorage.SeaEggCoralKit
local reef = workspace.SeaEggCoralReef
local V, rgb = Vector3.new, Color3.fromRGB
local SAND = rgb(255, 210, 150)

return function()
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { reef.Sand, workspace.SeaEggSanctuary }
local function sandAt(x: number, z: number): number
	local hit = workspace:Raycast(V(x, 90, z), V(0, -40, 0), ray)
	return if hit then hit.Position.Y else 60
end

------------------------------------------------------------------ make room
-- { group, name, near x, near z, how far to look, move x, move z }
if not reef:GetAttribute("Reef09Moved") then
	for _, m in {
		{ "Coral_trees", 68, 688, 6, -8, 34 }, -- was inside Ember Lion, now behind it
		{ "Coral_fans", 82, 808, 6, 0, 15 }, -- was inside Moon Manta, now behind it
		{ "Coral_pillars", 61, 763, 6, -7, -20 }, -- hid the west eggs and the way out
		{ "Kelp", 81, 771, 9, 14, -4 }, -- stood in front of the Moon Basin eggs
		{ "Kelp", 63, 799, 7, -6, 0 },
	} do
		for _, model in reef.Gardens:GetChildren() do
			local at = model:GetBoundingBox().Position
			if model.Name == m[1] and (V(at.X, 0, at.Z) - V(m[2], 0, m[3])).Magnitude < m[4] then
				local kelp = model.Name == "Kelp"
				local drop = sandAt(at.X + m[5], at.Z + m[6]) - sandAt(at.X, at.Z)
				for _, p in model:GetChildren() do
					local y = if kelp then drop else sandAt(p.Position.X + m[5], p.Position.Z + m[6]) - sandAt(p.Position.X, p.Position.Z)
					p.CFrame += V(m[5], y, m[6])
				end
			end
		end
	end
	reef:SetAttribute("Reef09Moved", true)
end

------------------------------------------------------------------ dressing
local function dress(name: string, look)
	local nest = reef[name]
	local origin = nest.Origin
	local old = nest:FindFirstChild("Dressing")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Dressing"

	local function stone(kind: string, x: number, z: number, size: Vector3, color: Color3, yaw: number, solid: boolean): BasePart
		local p = coral[kind]:Clone()
		p.Name = if solid then "Limestone" else "NestRim"
		p.Size, p.Color, p.Material = size, color, Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(x, sandAt(x, z) + size.Y * 0.34, z) * CFrame.Angles(0, yaw, 0)
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid, true
		p.CastShadow = size.Magnitude > 14
		p.Parent = folder
		return p
	end
	local function mound(label: string, x: number, z: number, size: Vector3, lift: number, color: Color3): number
		local p = coral.Dune:Clone()
		p.Name, p.Color, p.Material = label, color, Enum.Material.Sand
		p.Size = size
		p.CFrame = CFrame.new(x, sandAt(x, z) + lift, z)
		p.Anchored, p.CastShadow = true, false
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.Parent = folder
		return p.Position.Y + size.Y / 2
	end
	local function plant(kind: string, at: CFrame, scale: number, color: Color3)
		local source = kit:FindFirstChild(kind) or coral[kind]
		local far = kit:FindFirstChild(kind .. "Far") or coral:FindFirstChild(kind .. "Far")
		local limit = math.clamp(95 * math.max(1, scale * 0.85), 95, 260)
		for _, from in { source, far or false } do
			if from then
				local p = from:Clone()
				p.Name = from.Name
				p.Size, p.Color = source.Size * scale, color
				p.CFrame = at * CFrame.new(0, source.Size.Y * scale * 0.45, 0)
				p.Anchored = true
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				p.CastShadow = from == source and scale > 1.2
				p:SetAttribute("FarAt", limit)
				p:AddTag(if from == source then "SeaEggNear" else "SeaEggFar")
				if from == far then
					p.Transparency = 1
				end
				p.Parent = folder
			end
		end
	end

	-- A swept bed under the guardian.
	local g = origin.GuardianAnchor.WorldPosition
	mound("GuardianBed", g.X, g.Z, V(32, 2.2, 30), 0.35, SAND:Lerp(look.tint, 0.1))

	-- One cup per egg: a sand cushion inside a low rim of worn stone and short coral, open toward the lane.
	for i = 1, 3 do
		local socket = origin["EggAnchor" .. i]
		local x, z = socket.WorldPosition.X, socket.WorldPosition.Z
		local top = mound("EggSand", x, z, V(10.5, 2.4, 10.5), 0.3, SAND:Lerp(Color3.new(1, 1, 1), 0.2))
		socket.WorldPosition = V(x, top + 0.12, z)
		for k = 1, 11 do
			local a = k / 11 * math.pi * 2
			local front = math.max(0, math.cos(a - math.rad(225)))
			local px, pz = x + math.cos(a) * 5, z + math.sin(a) * 5
			local tall = (2.1 + k % 3 * 0.45) * (1 - front * 0.45)
			stone("Boulder" .. (k % 3 + 1), px, pz, V(2.5, tall, 3.3), look.rim[k % #look.rim + 1], -a, false)
			if k % 2 == 0 and front < 0.6 then
				local ox, oz = x + math.cos(a + 0.2) * 5.9, z + math.sin(a + 0.2) * 5.9
				plant("Staghorn", CFrame.new(ox, sandAt(ox, oz) - 0.2, oz) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.4), 0.62 + k % 3 * 0.08, look.coral[k // 2 % #look.coral + 1])
			end
		end
	end

	for i, s in look.stones do
		stone("Boulder" .. (i % 3 + 1), s[1], s[2], V(s[3], s[4], s[5]), look.rocks[i % #look.rocks + 1], i * 1.3, true)
	end
	for i, s in look.plants do
		plant(s[1], CFrame.new(s[2], sandAt(s[2], s[3]), s[3]) * CFrame.Angles(0, i * 1.9, 0), s[4], s[5])
	end
	-- Shells and pebbles that lead the eye in from the open lane.
	for i, s in look.trail do
		local kind = if i % 3 == 0 then "Starfish" else "Scallop"
		local p = (kit:FindFirstChild(kind) or coral[kind]):Clone()
		p.Name = kind
		p.Size *= 0.9
		p.Color = look.trailColours[i % #look.trailColours + 1]
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(s[1], sandAt(s[1], s[2]) + 0.15, s[2]) * CFrame.Angles(0, i * 2.1, 0)
		p.Anchored, p.CastShadow = true, false
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p:SetAttribute("FarAt", 120)
		p:AddTag("SeaEggNear")
		p.Parent = folder
	end
	-- The middle of the lane side stays open, so nothing hides the prompts and there is a second way out.
	for _, i in { 3, 4 } do
		local marker = origin:FindFirstChild("Garden" .. i)
		if marker then
			marker:Destroy()
		end
	end
	folder.Parent = nest
end

dress("EmberGarden", {
	tint = rgb(232, 120, 84),
	rim = { rgb(176, 98, 96), rgb(128, 76, 100), rgb(214, 142, 112) },
	coral = { rgb(255, 110, 72), rgb(255, 176, 84), rgb(214, 48, 96) },
	rocks = { rgb(150, 104, 130), rgb(112, 84, 124), rgb(176, 124, 132) },
	stones = { { 76, 713, 15, 14, 14 }, { 65, 713, 13, 9.5, 12 }, { 47, 701, 10, 5, 9 }, { 86, 696, 9, 6, 10 } },
	plants = {
		{ "FanCoral1", 71, 706, 1.25, rgb(255, 92, 72) }, { "TubeSponge", 82, 703, 1.2, rgb(255, 164, 70) }, { "PlateCoral", 50, 696, 0.9, rgb(255, 150, 112) },
		{ "BrainCoral", 88, 684, 0.9, rgb(226, 74, 104) }, { "SeaGrass", 56, 700, 0.8, rgb(214, 120, 60) }, { "SeaGrass", 86, 679, 0.7, rgb(232, 146, 70) },
	},
	trail = { { 40, 668 }, { 44, 673 }, { 47.5, 670 }, { 51, 675 }, { 54, 679 }, { 60, 664 } },
	trailColours = { rgb(255, 212, 180), rgb(255, 128, 66), rgb(255, 176, 120) },
})
dress("MoonBasin", {
	tint = rgb(120, 150, 220),
	rim = { rgb(86, 116, 176), rgb(60, 86, 148), rgb(134, 170, 214) },
	coral = { rgb(96, 214, 240), rgb(126, 112, 246), rgb(176, 160, 255) },
	rocks = { rgb(72, 96, 152), rgb(92, 124, 176), rgb(60, 78, 134) },
	stones = { { 92, 822, 16, 13, 14 }, { 66, 821, 12, 7.5, 11 }, { 100, 813, 12, 8, 11 }, { 52, 790, 8, 3.8, 8 } },
	plants = {
		{ "PillarCoral", 95, 808, 0.95, rgb(120, 132, 244) }, { "FanCoral2", 70, 815, 1.2, rgb(96, 206, 240) }, { "PlateCoral", 97, 797, 0.85, rgb(110, 220, 236) },
		{ "BrainCoral", 62, 812, 0.9, rgb(150, 140, 250) }, { "SeaGrass", 92, 780, 0.8, rgb(60, 190, 200) }, { "SeaGrass", 65, 779, 0.7, rgb(72, 170, 220) },
	},
	trail = { { 45, 780 }, { 49, 785 }, { 53, 782 }, { 57, 787 }, { 61, 784 }, { 70, 777 } },
	trailColours = { rgb(214, 236, 255), rgb(140, 160, 255), rgb(170, 240, 250) },
})
end
