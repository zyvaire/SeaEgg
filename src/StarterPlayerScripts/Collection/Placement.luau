--!strict
-- The preview for putting an egg or creature down: a see-through copy of the real thing over a green or red ring.
-- It follows the mouse, a tap on touch screens, or the middle of the view on a gamepad. The server has the last word.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local UiKit = require(shared:WaitForChild("UiKit"))
local HatchView = require(script.Parent.HatchView)
local Hotbar = require(script.Parent.Hotbar)

local player = Players.LocalPlayer
local placeRemote = shared:WaitForChild("Remotes"):WaitForChild("PlaceItem") :: RemoteFunction

local Placement = {}
Placement.onRefused = nil :: ((message: string) -> ())?
Placement.onPlaced = nil :: ((item: Items.Item, at: Vector3) -> ())?

------------------------------------------------------------------ the player's plot
local plot: Model? = nil
local ground: PlacementRules.Ground? = nil

local function ownPlot(): Model?
	if plot and plot:GetAttribute("OwnerUserId") == player.UserId then
		return plot
	end
	plot, ground = nil, nil
	local index = player:GetAttribute("BaseIndex") :: number?
	local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
	local plots = sanctuary and sanctuary:FindFirstChild("Plots")
	if index and index > 0 and plots then
		for _, candidate in plots:GetChildren() do
			if candidate:GetAttribute("OwnerUserId") == player.UserId and candidate:FindFirstChild("Origin") then
				plot = candidate :: Model
				ground = PlacementRules.survey(candidate)
			end
		end
	end
	return plot
end

local function others(home: Model): { PlacementRules.Circle }
	local list = {}
	local contents = home:FindFirstChild("Contents")
	for _, part in if contents then contents:GetChildren() else {} do
		local x, z, r = part:GetAttribute("X"), part:GetAttribute("Z"), part:GetAttribute("Radius")
		if x and z and r then
			table.insert(list, { x = x :: number, z = z :: number, r = r :: number })
		end
	end
	return list
end

-- Whether a giant would find open water. Worked out again only when the reef or the item in hand changes.
local asked, answer = "", true
local function hasWater(home: Model, item: Items.Creature): boolean
	local swimmers = {}
	local contents = home:FindFirstChild("Contents")
	local key = item.id
	for _, part in if contents then contents:GetChildren() else {} do
		local berth = part:GetAttribute("Berth") :: number?
		if berth then
			table.insert(swimmers, { species = part:GetAttribute("Species") :: string, size = part:GetAttribute("Size") :: string, berth = berth })
			key ..= part:GetAttribute("ItemId") :: string
		end
	end
	if key ~= asked then
		asked, answer = key, ExoticRoute.find(item.species, item.size, swimmers) ~= nil
	end
	return answer
end

------------------------------------------------------------------ the preview
local ghost: Model? = nil
local ghostId: string? = nil
local anchor = Instance.new("Part")
anchor.Name = "PlacementRing"
anchor.Size = Vector3.one * 0.2
anchor.Transparency = 1
anchor.Anchored = true
anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
local function ringPart(inner: number): CylinderHandleAdornment
	local ring = Instance.new("CylinderHandleAdornment")
	ring.Adornee = anchor
	ring.Height = 0.08
	ring.CFrame = CFrame.Angles(math.rad(90), 0, 0)
	ring.Transparency = inner
	ring.ZIndex = 1
	ring.Parent = anchor
	return ring
end
local rim, disc = ringPart(0.1), ringPart(0.72)

local function clearGhost()
	if ghost then
		ghost:Destroy()
	end
	ghost, ghostId = nil, nil
	anchor.Parent = nil
end

local function makeGhost(item: Items.Item)
	clearGhost()
	local model = ItemModels.build(item)
	if item.kind == "Creature" then
		ItemModels.fit(model, item.species, "ghost")
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = math.max(part.Transparency, 0.4)
			part.CastShadow = false
		end
	end
	local radius = Items.radius(item)
	rim.Radius, rim.InnerRadius = radius, radius - 0.22
	disc.Radius, disc.InnerRadius = radius - 0.22, 0
	ghost, ghostId = model, item.id
	model.Parent = workspace
	anchor.Parent = workspace
end

------------------------------------------------------------------ aiming
local yaw = 180 -- faces the gate, where visitors come from
local tapped: Vector3? = nil
local busy = false
local spot: { x: number, z: number, ok: boolean, why: string?, at: Vector3 }? = nil

local function onSand(ray: Ray, level: number): Vector3?
	if ray.Direction.Y > -0.02 then
		return nil
	end
	return ray.Origin + ray.Direction * ((level - ray.Origin.Y) / ray.Direction.Y)
end

local function aim(root: BasePart, level: number): Vector3
	local camera = workspace.CurrentCamera
	local point: Vector3? = nil
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		point = onSand(camera:ViewportPointToRay(mouse.X, mouse.Y), level)
		if not point then -- the mouse is above the horizon: as far that way as the diver can reach
			local way = camera:ViewportPointToRay(mouse.X, mouse.Y).Direction * Vector3.new(1, 0, 1)
			point = root.Position + way.Unit * ReefConfig.PlaceReach
		end
	elseif tapped then
		point = tapped
	else
		point = root.Position + (camera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit * 15
	end
	local from = Vector3.new(root.Position.X, level, root.Position.Z)
	local offset = (point :: Vector3) * Vector3.new(1, 0, 1) + Vector3.yAxis * level - from
	if offset.Magnitude > ReefConfig.PlaceReach then
		offset = offset.Unit * ReefConfig.PlaceReach
	end
	return from + offset
end

------------------------------------------------------------------ actions
local function confirm()
	local item = Hotbar.held()
	local target = spot
	if busy or not item or not target or not ghost then
		return
	elseif not target.ok then
		if Placement.onRefused and target.why then
			Placement.onRefused(PlacementRules.Reasons[target.why])
		end
		return
	end
	busy = true
	clearGhost()
	local called, ok, why = pcall(function()
		return placeRemote:InvokeServer(item.id, target.x, target.z, yaw)
	end)
	tapped = nil
	if called and ok then
		if Placement.onPlaced then
			Placement.onPlaced(item, target.at)
		end
		task.wait(0.15) -- the updated inventory arrives before the preview could flash back
	elseif Placement.onRefused and why and PlacementRules.Reasons[why] then
		Placement.onRefused(PlacementRules.Reasons[why])
	end
	busy = false
end

local function turn()
	yaw = (yaw + 45) % 360
end

UserInputService.InputBegan:Connect(function(input, taken)
	if not taken and input.UserInputType == Enum.UserInputType.MouseButton1 and ghost then
		confirm()
	end
end)
UserInputService.TouchTapInWorld:Connect(function(position, taken)
	local home = plot
	if taken or not ghost or not home then
		return
	end
	local level = (home:FindFirstChild("Origin") :: BasePart).Position.Y
	local point = onSand(workspace.CurrentCamera:ScreenPointToRay(position.X, position.Y), level)
	if point and spot and (point - spot.at).Magnitude < rim.Radius then
		confirm() -- a second tap on the preview puts it down
	else
		tapped = point
	end
end)

local context = Instance.new("InputContext")
context.Name = "PlacementContext"
context.Priority = 2050
context.Sink = true
context.Enabled = false
for name, info in {
	Turn = { keys = { Enum.KeyCode.R, Enum.KeyCode.DPadRight }, run = turn },
	Place = { keys = { Enum.KeyCode.ButtonA }, run = confirm },
} do
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in info.keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Pressed:Connect(info.run)
	action.Parent = context
end
context.Parent = ReplicatedStorage

-- Touch players get buttons, left of the swim buttons and clear of the hotbar.
local buttons = UiKit.screen("PlaceButtons", Enum.ScreenInsets.DeviceSafeInsets, 5)
buttons.Enabled = false
local placeButton = UiKit.button(buttons, "Place", "PLACE", UDim2.fromOffset(92, 48))
placeButton.AnchorPoint = Vector2.new(1, 1)
placeButton.Position = UDim2.new(1, -98, 1, -96)
UiKit.round(placeButton, UDim.new(0.5, 0), UiKit.Green, 3)
local turnButton = UiKit.button(buttons, "Turn", "TURN", UDim2.fromOffset(92, 40))
turnButton.AnchorPoint = Vector2.new(1, 1)
turnButton.Position = UDim2.new(1, -98, 1, -152)
UiKit.round(turnButton, UDim.new(0.5, 0), UiKit.Teal, 2)
placeButton.Activated:Connect(confirm)
turnButton.Activated:Connect(turn)
UiKit.keepClear(placeButton)
UiKit.keepClear(turnButton)

------------------------------------------------------------------ every frame
function Placement.update()
	local item = Hotbar.held()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local home = if item and root then ownPlot() else nil
	local origin = if home then (home:FindFirstChild("Origin") :: BasePart).CFrame else nil
	local active = false
	local filming = HatchView.filming() -- the cinematic camera points elsewhere, so a click then must only skip it
	if item and root and home and origin and ground and not busy and not filming and not Hotbar.isBagOpen() and not player:GetAttribute("CarriedEgg") then
		local x, z = PlacementRules.toLocal(origin, root.Position)
		active = math.abs(x) <= 58 and z >= -4 and z <= 148
		if active then
			local at = aim(root, origin.Y)
			local px, pz = PlacementRules.toLocal(origin, at)
			local circles = others(home)
			local free, why: string? = PlacementRules.clearance(ground, px, pz, circles)
			local ok = free >= Items.radius(item)
			if ok and item.kind == "Creature" and #circles >= Hotbar.capacity() then
				ok, why = false, "Full"
			end
			local giant = item.kind == "Creature" and ExoticConfig.Kinds[item.species] or nil
			if ok and giant and item.kind == "Creature" and not hasWater(home, item) then
				ok, why = false, "Water"
			end
			spot = { x = px, z = pz, ok = ok, why = if ok then nil else why, at = at }
			if ghostId ~= item.id then
				makeGhost(item)
			end
			local model = ghost :: Model
			local height = if item.kind == "Creature" then ItemModels.hover(item.species, model) else 0
			local bob = if item.kind == "Creature" and not GuiService.ReducedMotionEnabled then math.sin(os.clock() * 2) * 0.25 else 0
			model:PivotTo(PlacementRules.toWorld(origin, px, pz, yaw, height + bob))
			local hidden = HatchView.covers(at, Items.radius(item)) -- only the ring shows during a reveal; placing still works
			model.Parent = if hidden then nil else workspace
			disc.Visible = not hidden
			anchor.CFrame = CFrame.new(at + Vector3.yAxis * 0.12)
			local colour = if ok then UiKit.Green else UiKit.Coral
			rim.Color3, disc.Color3 = colour, colour
			local input = UserInputService.PreferredInput
			local how = if input == Enum.PreferredInput.Gamepad
				then "A to place · D-pad right to turn"
				elseif input == Enum.PreferredInput.Touch then "Tap the sand to move it"
				else "Click to place · R to turn"
			if giant then
				how ..= ` · {giant.studs[item.size]} studs, it swims round your whole reef`
			end
			Hotbar.setHint(if ok then (if item.kind == "Egg" then how .. " · It hatches at once" else how) else PlacementRules.Reasons[why :: string], if ok then nil else UiKit.Coral)
		end
	end
	if not active then
		spot = nil
		tapped = nil
		if ghost then
			clearGhost()
		end
		Hotbar.setHint(if item and not busy and not filming then (if item.kind == "Egg" then "Take it to your reef to hatch it" else "Take it to your reef to let it swim") else "")
	end
	context.Enabled = active
	buttons.Enabled = active and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	placeButton.BackgroundTransparency = if spot and spot.ok then 0.1 else 0.55
end

return Placement
