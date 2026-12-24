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
			if p.Size.Magnitude < 10 then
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
	Tool.put("Station", CFrame.new(at.X, FLOOR - 0.2, at.Z) * at.Rotation * CFrame.Angles(0, 0, 0), 5.6, old)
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
	L.Brightness, L.ShadowSoftness = 3, 0.2
	L.Ambient, L.OutdoorAmbient = rgb(112, 124, 156), rgb(140, 146, 176)
	local air = L:FindFirstChildWhichIsA("Atmosphere", true) :: Atmosphere
	air.Color, air.Decay, air.Density, air.Haze = rgb(40, 150, 205), rgb(16, 84, 160), 0.36, 1.8
	local tint = L:FindFirstChild("SeaEggTint", true) :: ColorCorrectionEffect
	tint.TintColor, tint.Contrast, tint.Saturation = rgb(255, 250, 240), 0.07, 0.02
	reef.Ground.SandFloor.Color, reef.Water.Surface.Color = rgb(250, 188, 108), rgb(22, 104, 132)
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
