--!strict
-- The official habitat set, Art/Habitats-03: bluffs, small blossoms, volcano, gold, ice, and the pieces for the home reefs.
-- Studio only, Edit mode. Tool.install(raw) turns the import (ServerStorage.SeaEggHabitats03, never changed) into
-- ServerStorage.SeaEggHabitats: one Model for each asset, its origin where the artist put it and its front toward −Z.
-- BuildReefArt sets the pieces down. Tool.homes() puts the new fence, clam and gate onto the live plots; what a player uses stays.
local ServerStorage = game:GetService("ServerStorage")
local Shape = require(script.Parent.HabitatShape) :: any
local V, rgb = Vector3.new, Color3.fromRGB
local Tool = {}
local FLOOR = 60

function Tool.install(raw: Instance): string
	local old = ServerStorage:FindFirstChild("SeaEggHabitats")
	if old then
		old:Destroy()
	end
	local art = Instance.new("Folder")
	art.Name = "SeaEggHabitats"
	local n, off = 0, 0
	for name, parts in Shape.Assets do
		local model = Instance.new("Model")
		model.Name, model.WorldPivot = name, CFrame.identity
		for child, m in parts do
			local found = raw:FindFirstChild(name .. "__" .. child, true)
			assert(found and found:IsA("MeshPart"), "Missing " .. name .. " " .. child)
			local p = found:Clone()
			p:ClearAllChildren()
			local c, s = m[1], m[2]
			off = math.max(off, (p.Size - V(s.X, s.Z, s.Y)).Magnitude)
			p.Name, p.CFrame = child, CFrame.new(-c.X, c.Z, c.Y)
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
			p.Material = if child == "Lava" then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Color, p.CastShadow = Color3.new(1, 1, 1), child ~= "Lava"
			p.CollisionFidelity, p.RenderFidelity = Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic
			p.Parent = model
			n += 1
		end
		model.Parent = art
	end
	art.Parent = ServerStorage
	return `{n} meshes, largest size difference {off}`
end

-- One piece, whole. at: its origin. far: no longer drawn past this many studs.
function Tool.put(name: string, at: CFrame, size: number, parent: Instance, far: number?): Model
	local template = ServerStorage.SeaEggHabitats:FindFirstChild(name)
	assert(template, "No habitat piece named " .. name)
	local model = (template :: Model):Clone()
	model.WorldPivot = at
	for _, p in model:GetChildren() do
		if p:IsA("MeshPart") then
			local rest = p.Position
			p.Size *= size
			p.CFrame = at * CFrame.new(rest * size)
			if far then
				p:SetAttribute("FarAt", far)
				p:AddTag("SeaEggNear")
			end
			if p.Size.Magnitude < 6 then -- the rest gets a real shadow, so that it sits on the sand
				p.CastShadow = false
			end
		end
	end
	model:SetAttribute("Size", size)
	model.Parent = parent
	return model
end

-------------------------------------------------------------------- the home reefs
-- New fence on the old line. The simple rails for the distance, the gaps, the signs and the lights are untouched.
local function fence(plot: Instance): number
	local n = 0
	for _, piece in plot:FindFirstChild("Fence"):GetChildren() do
		local old = piece:FindFirstChild("ReefFence")
		if not (old and old:IsA("MeshPart")) then
			continue
		end
		local rails = piece:FindFirstChild("FenceRailsFar") :: BasePart
		local post = piece:FindFirstChild("PostFar") :: BasePart
		-- The rails run along the longer side of the old mesh, the post stands where the simple one does.
		local side = rails.CFrame.XVector * (if rails.Size.X > rails.Size.Z then 1 else 0) + rails.CFrame.ZVector * (if rails.Size.X > rails.Size.Z then 0 else 1)
		side = V(side.X, 0, side.Z).Unit
		local middle, foot = V(rails.Position.X, FLOOR, rails.Position.Z), V(post.Position.X, FLOOR, post.Position.Z)
		local span = Tool.put("Rail", CFrame.lookAlong(middle, side:Cross(Vector3.yAxis)), 8 / 3, piece)
		local pole = Tool.put("Post", CFrame.lookAlong(foot, side:Cross(Vector3.yAxis)), 2.45, piece)
		for part, name in { [span:FindFirstChild("Body") :: BasePart] = "FenceRails", [pole:FindFirstChild("Body") :: BasePart] = "FencePost" } do
			part.Name, part.CastShadow = name, true
			part:SetAttribute("FarAt", 115)
			part:AddTag("SeaEggNear")
			part.Parent = piece
		end
		;(piece :: Model).PrimaryPart = piece:FindFirstChild("FenceRails") :: BasePart
		span:Destroy()
		pole:Destroy()
		old:Destroy()
		n += 1
	end
	return n
end
-- The round station with its shell and pearl stands where the old clam did, on the same anchor.
local function clam(plot: Instance, keep: Instance)
	local old = plot:FindFirstChild("ClamIncubator") :: Model
	local anchor = plot:FindFirstChild("Origin"):FindFirstChild("IncubatorAnchor") :: Attachment
	if old:FindFirstChild("Station") then
		return
	end
	local store = keep:FindFirstChild("ClamIncubator")
	if not store then
		old:Clone().Parent = keep
	end
	for _, d in old:GetChildren() do
		if d:IsA("BasePart") and d.Transparency < 1 or d:HasTag("SeaEggFar") or d:HasTag("SeaEggNear") then
			d:Destroy()
		end
	end
	local at = anchor.WorldCFrame
	Tool.put("Station", CFrame.new(at.X, FLOOR - 0.2, at.Z) * at.Rotation * CFrame.Angles(0, 0, 0), 5.6, old, 470)
end
-- The shell gate. Its opening keeps the old width, and the old walls to swim against stay.
local GATE = 9.1
local function gate(keep: Instance)
	local arch = workspace.SeaEggSanctuary.ExitArch
	if arch:FindFirstChild("ShellGate") then
		return
	end
	local store = Instance.new("Model")
	store.Name = "ExitArch"
	for _, d in arch:GetChildren() do
		if d.Name == "PillarCollision" then
			continue
		elseif d.Name == "HomePearl" then
			d.Transparency = 1 -- the new gate has its own pearl. This one still marks the place and carries the light
			d.Position = V(0, FLOOR + 7.2 * GATE, 524)
			continue
		end
		d.Parent = store
	end
	store.Parent = keep
	local new = Tool.put("ShellGate", CFrame.new(0, FLOOR - 0.4, 524), GATE, arch)
	local body = new:FindFirstChild("Body") :: BasePart
	body.Name = "ShellGate" -- ReefDetail keeps what starts with Shell visible from the far end of home
	body.Parent = arch
	new:Destroy()
end
function Tool.homes(): string
	assert(not game:GetService("RunService"):IsRunning(), "Edit mode only")
	local keep = ServerStorage:FindFirstChild("SeaEggOldHome") or Instance.new("Folder")
	keep.Name, keep.Parent = "SeaEggOldHome", ServerStorage
	local n = 0
	for _, plot in workspace.SeaEggSanctuary.Plots:GetChildren() do
		n += fence(plot)
		clam(plot, keep)
		task.wait()
	end
	gate(keep)
	return `{n} fence pieces changed`
end
-- The place's own light and sand, and small old border pieces that need not be drawn from afar. ReefLife moves the water colours
-- from place to place while playing.
function Tool.look(): string
	local L, reef = game:GetService("Lighting"), workspace.SeaEggSanctuary
	L.Brightness, L.ShadowSoftness, L.ExposureCompensation = 2.45, 0.24, -0.08
	L.Ambient, L.OutdoorAmbient = rgb(83, 96, 132), rgb(111, 122, 153)
	local air = L:FindFirstChildWhichIsA("Atmosphere", true) :: Atmosphere
	air.Color, air.Decay, air.Density, air.Haze, air.Glare = rgb(22, 113, 167), rgb(7, 53, 119), 0.335, 1.65, 0.12
	local tint = L:FindFirstChild("SeaEggTint", true) :: ColorCorrectionEffect
	tint.TintColor, tint.Brightness, tint.Contrast, tint.Saturation = rgb(244, 249, 255), -0.015, 0.11, 0.055
	local bloom = L:FindFirstChildWhichIsA("BloomEffect") :: BloomEffect
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.18, 24, 1.15
	reef.Ground.SandFloor.Color, reef.Water.Surface.Color = rgb(244, 176, 100), rgb(10, 73, 104)
	-- The surface is higher than before, so that the Heartbloom fits under it. How high anyone can swim has not changed.
	local water = reef.Water
	local top = water.Surface :: BasePart
	top.Position = V(top.Position.X, 290, top.Position.Z)
	for _, name in { "SunGlow", "Horizon" } do
		local glow = water[name] :: BasePart
		glow.Position = V(glow.Position.X, 288, glow.Position.Z)
	end
	-- A second, smaller bright place over the far reef.
	local second = water:FindFirstChild("SunGlow2")
	if second then
		second:Destroy()
	end
	second = water.SunGlow:Clone()
	second.Name, second.Position, second.Parent = "SunGlow2", V(24, 288, 760), water
	for _, beam in second:GetChildren() do
		if beam:IsA("Beam") then
			beam.Transparency = NumberSequence.new(0.72)
		end
	end
	-- Soft hills of light and shade in the wide sand, so that it is not one flat colour.
	local sand = reef.Ground.SandFloor :: BasePart
	local dunes = sand:FindFirstChild("Dunes") :: Texture? or Instance.new("Texture")
	dunes.Name, dunes.Texture, dunes.Face = "Dunes", "rbxasset://textures/water/normal_08.dds", Enum.NormalId.Top
	dunes.StudsPerTileU, dunes.StudsPerTileV, dunes.Transparency, dunes.Color3 = 230, 180, 0.72, Color3.new(1.5, 0.5, 0.35)
	dunes.Parent = sand
	for _, old in top:GetChildren() do
		if old:IsA("Texture") then
			old:Destroy()
		end
	end
	-- Roblox's own water ripples. Where a device does not have them, the plain surface and the light on it are left.
	for i, r in { { "01", 190, 150, 0.1, Color3.new(0.28, 0.62, 1.05), Vector2.new(3.2, 1.7) }, { "08", 410, 330, 0.55, Color3.new(0.7, 0.95, 1.1), Vector2.new(-2.1, 3.4) } } do
		local sheet = Instance.new("Texture")
		sheet.Name, sheet.Texture, sheet.Face = "Ripple" .. i, "rbxasset://textures/water/normal_" .. r[1] .. ".dds", Enum.NormalId.Bottom
		sheet.StudsPerTileU, sheet.StudsPerTileV, sheet.Transparency, sheet.Color3 = r[2] :: any, r[3] :: any, r[4] :: any, r[5] :: any
		sheet:SetAttribute("Flow", r[6])
		sheet.Parent = top
	end
	-- The far walls of water lean outward: the surface bends down behind the cliffs, so that its edge is never seen.
	for i, s in { { V(-840, 175, 408), V(-1, 0, 0) }, { V(0, 175, 1490), V(0, 0, 1) }, { V(840, 175, 408), V(1, 0, 0) }, { V(0, 175, -720), V(0, 0, -1) } } do
		local wall = water["FarWater" .. i] :: BasePart
		wall:ClearAllChildren()
		wall.Size, wall.CFrame = V(2048, 2, 464), CFrame.lookAlong(s[1], (s[2] * 400 - V(0, 230, 0)).Unit)
		for _, sheet in top:GetChildren() do
			if sheet:IsA("Texture") then
				sheet:Clone().Parent = wall
			end
		end
	end
	for _, rim in water.Horizon:GetChildren() do
		rim:Destroy() -- they used to hide that edge
	end
	-- Midnight blue ground round the Moon Manta. The colours are part of ReefTerrain09B too.
	for slot, c in { [27] = { Enum.Material.Sand, rgb(52, 66, 118) }, [34] = { Enum.Material.Slate, rgb(48, 52, 112) }, [35] = { Enum.Material.Limestone, rgb(62, 78, 134) } } :: { [number]: any } do
		workspace.Terrain:SetMaterialSlot(slot, c[1], "", c[2])
	end
	local n = 0
	for _, b in reef.Plots:GetDescendants() do
		if b:IsA("MeshPart") and b.Parent and b.Parent.Name == "ReefPolishBorder" and (#b:GetTags() == 0 or b:HasTag("SeaEggNear")) then
			b.RenderFidelity = Enum.RenderFidelity.Performance
			b:SetAttribute("FarAt", 200)
			b:AddTag("SeaEggNear")
			n += 1
		end
	end
	return `{n} border pieces`
end
return Tool
