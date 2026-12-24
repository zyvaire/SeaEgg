--!strict
--!native
-- Cosmetic only: moving caustic light, kelp sway and ambient fish, all on this client.
-- It never touches the diver, the camera or input. Low graphics levels do less work, and
-- Reduce Motion holds everything still.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserSettings = UserSettings():GetService("UserGameSettings")

local NEAR_KELP = 170
local NEAR_FISH = 420

local function lowGraphics(): boolean
	local level = UserSettings.SavedQualityLevel.Value
	return level > 0 and level <= 3
end

------------------------------------------------------------------ kelp
type Blade = { parts: { BasePart }, rest: { CFrame }, joints: { CFrame }, phase: number, at: Vector3 }
local blades: { [Instance]: Blade } = {}

local function addBlade(model: Instance)
	local parts, rest, joints = {}, {}, {}
	for i = 1, 3 do
		local p = model:WaitForChild("Section" .. i, 5) :: BasePart?
		if not p then
			return
		end
		parts[i] = p
		rest[i] = p.CFrame
		joints[i] = CFrame.new(p.CFrame:PointToWorldSpace(p:GetAttribute("Joint") :: Vector3))
	end
	blades[model] = { parts = parts, rest = rest, joints = joints, phase = model:GetAttribute("Phase") :: number, at = rest[1].Position }
end
CollectionService:GetInstanceAddedSignal("SeaEggKelp"):Connect(addBlade)
CollectionService:GetInstanceRemovedSignal("SeaEggKelp"):Connect(function(model)
	blades[model] = nil
end)
for _, model in CollectionService:GetTagged("SeaEggKelp") do
	task.spawn(addBlade, model)
end

local function swayKelp(now: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	for _, blade in blades do
		if (blade.at - eye).Magnitude < NEAR_KELP then
			local moved = CFrame.identity
			for i = 1, 3 do
				local t = now * 0.75 + blade.phase - i * 0.7
				local bend = CFrame.Angles(math.sin(t) * 0.045 * i, 0, math.sin(t * 0.7 + 1) * 0.03 * i)
				local joint = blade.joints[i]
				moved = moved * joint * bend * joint:Inverse()
				table.insert(parts, blade.parts[i])
				table.insert(frames, moved * blade.rest[i])
			end
		end
	end
end

------------------------------------------------------------------ fish
local function moveFish(now: number, eye: Vector3, parts: { BasePart }, frames: { CFrame })
	for _, school in CollectionService:GetTagged("SeaEggSchool") do
		local centre = school:GetAttribute("Centre") :: Vector3
		if (centre - eye).Magnitude > NEAR_FISH then
			continue
		end
		local reach = school:GetAttribute("Reach") :: Vector2
		local pace = (school:GetAttribute("Speed") :: number) / math.max(reach.X, reach.Y)
		for i, fish in school:GetChildren() do
			if not fish:IsA("BasePart") then
				continue
			end
			-- One uneven loop for the school. Each fish keeps its own place in it, a little early or late, and leans into the turns.
			local a = now * pace - i * 1.6 / reach.X * (1 + i % 3 * 0.25) + math.sin(now * 0.23 + i * 1.9) * 0.05
			local side, up = (i * 7 % 5 - 2) * 0.9 + math.sin(now * 0.41 + i) * 0.5, (i * 5 % 4 - 1.5) * 1.3 + math.sin(now * 0.4 + i) * 0.7
			local function point(t: number): Vector3
				local wide = 1 + 0.12 * math.sin(2 * t + centre.X) - 0.08
				return centre + Vector3.new(math.cos(t) * reach.X * wide, math.sin(t * 2 + centre.Z) * 1.6, math.sin(t) * reach.Y * wide)
			end
			local back, here, next = point(a - 0.09), point(a), point(a + 0.09)
			local ahead = (next - back).Unit
			local right = ahead:Cross(Vector3.yAxis).Unit
			local turn = ((next - here).Unit - (here - back).Unit):Dot(right)
			table.insert(parts, fish)
			table.insert(frames, CFrame.lookAlong(here + right * side + Vector3.new(0, up, 0), ahead) * CFrame.Angles(0, math.sin(now * 5 + i * 1.7) * 0.13, -math.clamp(turn * 4, -0.6, 0.6)))
		end
	end
end

------------------------------------------------------------------ caustics
-- A drifting net of curved light strands, kept around the camera and fixed to the world.
-- Nodes sit on a loose honeycomb, wander slowly, and pull the strands between them.
type Strand = { a: Attachment, b: Attachment, beams: { Beam }, home: Vector3 }
type Node = { home: Vector2, seed: number, at: Vector3, points: { Attachment } }
type Net = {
	y: number, pitch: number, reach: number, wander: number, speed: number, layers: { { width: number, alpha: number } },
	color: Color3, anchor: BasePart, cells: { [string]: { nodes: { Node }, strands: { Strand } } }, down: boolean,
}
local LANE_X, HOME_Z, FAR_Z = 0, 0, 0 -- read from CausticSheet

local function hash(x: number, y: number): number
	return (math.sin(x * 127.1 + y * 311.7) * 43758.5453) % 1
end

-- Honeycomb corner (column, row) in studs, pushed off the grid so no two cells match.
local function corner(net: Net, column: number, row: number): Vector2
	local lift = if (column + row) % 2 == 0 then 0.25 else -0.25
	local push = Vector2.new(hash(column, row) - 0.5, hash(row + 31, column - 7) - 0.5) * 1.15
	return Vector2.new(column * 0.87 + push.X, row * 1.5 + lift + push.Y) * net.pitch
end

local function inside(net: Net, p: Vector2): boolean
	return net.down or (math.abs(p.X) < LANE_X and p.Y > HOME_Z and p.Y < FAR_Z)
end

-- The seabed is terrain past the shell arch. Its height is read once for each square of a grid, when light first gets there.
local GRID, LEVEL = 3, 60
local seabed = RaycastParams.new()
seabed.FilterType = Enum.RaycastFilterType.Include
seabed.FilterDescendantsInstances = { workspace.Terrain }
local heights: { [number]: number } = {}
local function heightAt(column: number, row: number): number
	local id = column * 4096 + row
	local known = heights[id]
	if known then
		return known
	end
	local hit = workspace:Raycast(Vector3.new(column * GRID, 84, row * GRID), Vector3.new(0, -26, 0), seabed)
	if not hit then
		return 0 -- not streamed in yet, or the flat floor at home
	end
	local high = math.max(0, hit.Position.Y - LEVEL)
	heights[id] = high
	return high
end
local function riseAt(x: number, z: number): number
	if z < 524 then
		return 0
	end
	local c, r = x / GRID, z / GRID
	local c0, r0 = math.floor(c), math.floor(r)
	local u, v = c - c0, r - r0
	local a = heightAt(c0, r0) * (1 - u) + heightAt(c0 + 1, r0) * u
	local b = heightAt(c0, r0 + 1) * (1 - u) + heightAt(c0 + 1, r0 + 1) * u
	return a * (1 - v) + b * v + 0.12
end

local function place(net: Net, p: Vector2, now: number): Vector3
	local w = net.wander
	local x = p.X + math.sin(now * net.speed + p.Y * 0.21) * w + math.sin(now * net.speed * 0.63 + p.X * 0.33) * w * 0.7
	local z = p.Y + math.cos(now * net.speed * 0.87 + p.X * 0.19) * w + math.cos(now * net.speed * 0.55 + p.Y * 0.29) * w * 0.7
	return Vector3.new(x, if net.down then net.y else net.y + riseAt(x, z), z)
end

local function addStrand(net: Net, from: Vector2, to: Vector2, seed: number): Strand
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = net.anchor, net.anchor
	local strand = { a = a, b = b, beams = {}, home = Vector3.new(from.X, to.X, seed), from = from, to = to }
	for _, look in net.layers do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Width0, beam.Width1 = look.width * (0.5 + seed * 1.1), look.width * (1.6 - seed)
		beam.Segments = 7
		beam.LightInfluence = 0
		-- Additive light through the middle of a soft mask: bright centre, no hard edge.
		beam.LightEmission = 1
		beam.Texture = "rbxasset://textures/shadowblurmask.png"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 0.02
		beam.TextureSpeed = 0
		beam:SetTextureOffset(0.5)
		beam.Color = ColorSequence.new(net.color)
		beam.Parent = net.anchor
		table.insert(strand.beams, beam)
	end
	return (strand :: any) :: Strand
end

local function updateNet(net: Net, eye: Vector3, now: number, reach: number)
	local cw, rh = net.pitch * 0.87, net.pitch * 1.5
	local c0, c1 = math.floor((eye.X - reach) / cw), math.ceil((eye.X + reach) / cw)
	local r0, r1 = math.floor((eye.Z - reach) / rh), math.ceil((eye.Z + reach) / rh)
	local seen = {}
	for column = c0, c1 do
		for row = r0, r1 do
			local from = corner(net, column, row)
			local away = (from - Vector2.new(eye.X, eye.Z)).Magnitude
			if away > reach or not inside(net, from) then
				continue
			end
			local links = if (column + row) % 2 == 0 then { { 1, 0 }, { 0, 1 } } else { { 1, 0 } }
			for k, link in links do
				local id = column .. ":" .. row .. ":" .. k
				local seed = hash(column + k * 3, row)
				local cell = net.cells[id] :: any
				if not cell then
					cell = addStrand(net, from, corner(net, column + link[1], row + link[2]), seed)
					net.cells[id] = cell
				end
				seen[id] = true
				local p, q = place(net, cell.from, now), place(net, cell.to, now)
				local along = q - p
				local length = along.Magnitude
				local bow = (seed - 0.5) * 1.1 + math.sin(now * net.speed + seed * 9) * 0.22
				local dir = along.Unit
				local side = dir:Cross(Vector3.yAxis)
				local a: Attachment, b: Attachment = cell.a, cell.b
				local out, back = (dir + side * bow).Unit, (dir - side * bow).Unit
				-- Beams leave along local X and spread along local Y, so Y must lie level.
				a.WorldCFrame = CFrame.fromMatrix(p, out, out:Cross(Vector3.yAxis))
				b.WorldCFrame = CFrame.fromMatrix(q, back, back:Cross(Vector3.yAxis))
				local fade = math.clamp((away / reach - 0.45) / 0.55, 0, 1)
				local pulse = 0.12 * math.sin(now * net.speed * 1.7 + seed * 40)
				for l, beam in cell.beams do
					beam.CurveSize0, beam.CurveSize1 = length * 0.4, length * 0.4
					local alpha = net.layers[l].alpha * (1 - fade) * (0.85 + pulse)
					beam.Transparency = NumberSequence.new({
						-- Quiet where strands meet, so the corners do not add up to stars.
						NumberSequenceKeypoint.new(0, 1 - alpha * 0.4),
						NumberSequenceKeypoint.new(0.3, 1 - alpha * (0.7 + seed * 0.4)),
						NumberSequenceKeypoint.new(0.7, 1 - alpha * (1.1 - seed * 0.4)),
						NumberSequenceKeypoint.new(1, 1 - alpha * 0.4),
					})
				end
			end
		end
	end
	for id, cell in net.cells :: any do
		if not seen[id] then
			cell.a:Destroy()
			cell.b:Destroy()
			for _, beam in cell.beams do
				beam:Destroy()
			end
			net.cells[id] = nil
		end
	end
end

local nets: { Net } = {}
task.spawn(function()
	local water = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water")
	local sheet = water:WaitForChild("CausticSheet") :: BasePart
	local surface = water:WaitForChild("Surface") :: BasePart
	LANE_X = sheet.Size.X / 2 - 2
	HOME_Z = sheet.Position.Z - sheet.Size.Z / 2 + 2
	FAR_Z = sheet.Position.Z + sheet.Size.Z / 2 - 2
	table.insert(nets, {
		y = sheet.Position.Y + 0.02, pitch = 6.6, reach = 74, wander = 1.1, speed = 0.8, down = false,
		layers = { { width = 2.6, alpha = 0.12 }, { width = 0.7, alpha = 0.24 } },
		color = Color3.fromRGB(255, 226, 160), anchor = sheet, cells = {},
	})
	table.insert(nets, {
		y = surface.Position.Y - 1.2, pitch = 44, reach = 400, wander = 6, speed = 0.6, down = true,
		layers = { { width = 24, alpha = 0.22 }, { width = 6, alpha = 0.3 } },
		color = Color3.fromRGB(150, 238, 255), anchor = surface, cells = {},
	})
end)

------------------------------------------------------------------ loop
local elapsed, clock, turn = 0, 0, 0
RunService.PreRender:Connect(function(dt)
	elapsed += dt
	local low = lowGraphics()
	if elapsed < (if low then 1 / 15 else 1 / 40) then
		return
	end
	if not GuiService.ReducedMotionEnabled then
		clock += math.min(elapsed, 0.25)
	end
	elapsed = 0
	turn += 1
	local eye = workspace.CurrentCamera.CFrame.Position
	local parts, frames = {}, {}
	swayKelp(clock, eye, parts, frames)
	moveFish(clock, eye, parts, frames)
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	-- The two nets take turns, so each one moves at half the rate.
	local net = nets[turn % 2 + 1]
	if net then
		updateNet(net, eye, clock, if low then net.reach * 0.6 else net.reach)
	end
end)
